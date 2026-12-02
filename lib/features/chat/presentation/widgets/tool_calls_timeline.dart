import 'package:pocketllm_lite/design_system/design_system.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../core/avatar/pixel_orb_seed.dart';
import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../services/local_app_connector_service.dart';
import '../../domain/models/tool_call_record.dart';
import 'activity_trace.dart';
import 'thinking_trace.dart';

typedef ToolStepConfirmCallback = void Function(
  String callId,
  bool approved, {
  Map<String, dynamic>? editedArgs,
});

/// Reference-matching collapsible tool-calls & reasoning timeline embedded
/// directly inside assistant messages and live streaming turns.
class ToolCallsTimeline extends ConsumerStatefulWidget {
  const ToolCallsTimeline({
    super.key,
    required this.records,
    this.thinking = '',
    this.live = false,
    this.initiallyExpanded,
    this.onConfirmStep,
    this.onOpenUrl,
  });

  final List<ToolCallRecord> records;
  final String thinking;
  final bool live;
  final bool? initiallyExpanded;
  final ToolStepConfirmCallback? onConfirmStep;
  final ValueChanged<Uri>? onOpenUrl;

  @override
  ConsumerState<ToolCallsTimeline> createState() => _ToolCallsTimelineState();
}

class _ToolCallsTimelineState extends ConsumerState<ToolCallsTimeline> {
  bool? _manualExpanded;
  final Set<String> _expandedSteps = <String>{};

  @override
  Widget build(BuildContext context) {
    final records = widget.records;
    final hasThinking = widget.thinking.trim().isNotEmpty;
    if (records.isEmpty && !hasThinking) return const SizedBox.shrink();

    final hasPendingConfirm = records.any(
      (r) => r.status == ToolCallStatus.awaitingConfirmation,
    );
    final isAnyRunning =
        widget.live || records.any((r) => r.status == ToolCallStatus.running);
    final expanded = _manualExpanded ??
        widget.initiallyExpanded ??
        (isAnyRunning || hasPendingConfirm);

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final connectors = ref.watch(localAppConnectorServiceProvider);

    final distinctIcons = _distinctVisualRecords(records);
    final headerText = _buildHeaderLabel(
      records: records,
      hasThinking: hasThinking,
      isAnyRunning: isAnyRunning,
    );

    Widget titleWidget = Text(
      headerText,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
        fontWeight: isAnyRunning ? FontWeight.w600 : FontWeight.w500,
        height: 1.3,
      ),
    );
    if (isAnyRunning) {
      titleWidget = ShimmerText(child: titleWidget);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          label: headerText,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _manualExpanded = !expanded);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 38),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (distinctIcons.isNotEmpty) ...[
                      _OverlappingIconStack(
                        records: distinctIcons,
                        connectors: connectors,
                      ),
                      const SizedBox(width: 10),
                    ] else if (hasThinking) ...[
                      Icon(
                        LucideIcons.brain,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: titleWidget),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasThinking)
                        _TimelineThinkingStep(
                          thinking: widget.thinking,
                          live: widget.live && records.isEmpty,
                          hasNext: records.isNotEmpty,
                        ),
                      for (var i = 0; i < records.length; i++)
                        _TimelineStepRow(
                          record: records[i],
                          connectors: connectors,
                          isLast: i == records.length - 1,
                          expanded: _expandedSteps.contains(records[i].id),
                          onToggleExpand: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (!_expandedSteps.remove(records[i].id)) {
                                _expandedSteps.add(records[i].id);
                              }
                            });
                          },
                          onConfirmStep: widget.onConfirmStep,
                          onOpenUrl: widget.onOpenUrl,
                        ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  List<ToolCallRecord> _distinctVisualRecords(List<ToolCallRecord> records) {
    final seen = <String>{};
    final out = <ToolCallRecord>[];
    for (final r in records) {
      final key = r.packageName ?? r.connectorId ?? r.toolName;
      if (seen.add(key)) {
        out.add(r);
        if (out.length == 5) break;
      }
    }
    return out;
  }

  String _buildHeaderLabel({
    required List<ToolCallRecord> records,
    required bool hasThinking,
    required bool isAnyRunning,
  }) {
    if (records.isEmpty) {
      return isAnyRunning ? 'Thinking...' : 'Thought process';
    }
    final running = records.where((r) => r.status == ToolCallStatus.running);
    if (isAnyRunning && running.isNotEmpty) {
      if (running.length == 1) {
        return running.first.humanSummary;
      }
      return 'Running ${running.length} tools...';
    }
    final pending = records.where(
      (r) => r.status == ToolCallStatus.awaitingConfirmation,
    );
    if (pending.isNotEmpty) {
      return 'Waiting for confirmation';
    }
    final count = records.length;
    return count == 1 ? 'Used 1 tool' : 'Used $count tools';
  }
}

class _OverlappingIconStack extends StatelessWidget {
  const _OverlappingIconStack({
    required this.records,
    required this.connectors,
  });

  final List<ToolCallRecord> records;
  final LocalAppConnectorService connectors;

  static const double _size = 24;
  static const double _step = 18;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final width = _size + (records.length - 1) * _step;
    return SizedBox(
      width: width,
      height: _size,
      child: Stack(
        children: [
          for (var i = 0; i < records.length; i++)
            Positioned(
              left: i * _step,
              top: 0,
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(
                    color: colors.surface,
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: _ToolStepIcon(
                  record: records[i],
                  connectors: connectors,
                  size: _size - 3,
                  borderRadius: 5.5,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimelineThinkingStep extends StatefulWidget {
  const _TimelineThinkingStep({
    required this.thinking,
    required this.live,
    required this.hasNext,
  });

  final String thinking;
  final bool live;
  final bool hasNext;

  @override
  State<_TimelineThinkingStep> createState() => _TimelineThinkingStepState();
}

class _TimelineThinkingStepState extends State<_TimelineThinkingStep> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final steps = parseThinkingSteps(widget.thinking);
    final title = widget.live
        ? (steps.isNotEmpty ? steps.last.title : 'Thinking...')
        : 'Thought process (${steps.length} ${steps.length == 1 ? 'step' : 'steps'})';

    return Stack(
      children: [
        if (widget.hasNext)
          Positioned(
            left: 14,
            top: 32,
            bottom: 4,
            child: Container(
              width: 1,
              color: colors.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 30,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.brain,
                  size: 15,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _open = !_open);
                      },
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _open
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Reasoning',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topLeft,
                      child: _open
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: colors.outlineVariant.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                ),
                                child: SelectableText(
                                  widget.thinking.trim(),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.record,
    required this.connectors,
    required this.isLast,
    required this.expanded,
    required this.onToggleExpand,
    this.onConfirmStep,
    this.onOpenUrl,
  });

  final ToolCallRecord record;
  final LocalAppConnectorService connectors;
  final bool isLast;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final ToolStepConfirmCallback? onConfirmStep;
  final ValueChanged<Uri>? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasDetails = record.arguments.isNotEmpty ||
        record.rawOutput != null ||
        record.error != null;

    Widget primary = Text(
      record.humanSummary,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w500,
        color: record.isError ? colors.error : colors.onSurface,
        height: 1.3,
      ),
    );
    if (record.status == ToolCallStatus.running) {
      primary = ShimmerText(child: primary);
    }

    final sources = const {'web_search', 'wikipedia_search', 'arxiv_search'}
            .contains(record.toolName)
        ? sourcesIn(record.rawOutput)
        : const <Uri>[];

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 14,
            top: 32,
            bottom: 4,
            child: Container(
              width: 1,
              color: colors.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 30,
              child: _ToolStepIcon(
                record: record,
                connectors: connectors,
                size: 28,
                borderRadius: 8,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 2 : 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: hasDetails ? onToggleExpand : null,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(child: primary),
                          if (hasDetails) ...[
                            const SizedBox(width: 4),
                            Icon(
                              expanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            record.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (record.durationMs != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '· ${record.durationMs} ms',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant.withValues(
                                alpha: 0.72,
                              ),
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (record.status == ToolCallStatus.awaitingConfirmation &&
                        onConfirmStep != null)
                      _InlineConfirmationCard(
                        key: ValueKey('confirm_${record.id}'),
                        record: record,
                        onConfirmStep: onConfirmStep!,
                      ),
                    if (record.isError && record.error != null)
                      _ErrorQuickFixRow(record: record),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topLeft,
                      child: expanded && hasDetails
                          ? _StepPayloadDrawer(
                              record: record,
                              sources: sources,
                              onOpenUrl: onOpenUrl,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ToolStepIcon extends StatefulWidget {
  const _ToolStepIcon({
    required this.record,
    required this.connectors,
    required this.size,
    required this.borderRadius,
  });

  final ToolCallRecord record;
  final LocalAppConnectorService connectors;
  final double size;
  final double borderRadius;

  @override
  State<_ToolStepIcon> createState() => _ToolStepIconState();
}

class _ToolStepIconState extends State<_ToolStepIcon> {
  Uint8List? _loadedIcon;

  @override
  void initState() {
    super.initState();
    _resolveAsyncIfNeeded();
  }

  @override
  void didUpdateWidget(_ToolStepIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.packageName != widget.record.packageName) {
      _loadedIcon = null;
      _resolveAsyncIfNeeded();
    }
  }

  Future<void> _resolveAsyncIfNeeded() async {
    final pkg = widget.record.packageName;
    if (pkg == null || pkg.isEmpty) return;
    final cached = widget.connectors.getCachedIconForPackage(pkg);
    if (cached != null) {
      _loadedIcon = cached;
      return;
    }
    final bytes = await widget.connectors.loadIconForPackage(pkg);
    if (mounted && bytes != null) {
      setState(() => _loadedIcon = bytes);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final colors = Theme.of(context).colorScheme;

    // 1. Subagent / Persona handoff -> PixelOrbAvatar
    if (record.toolName == 'handoff_persona') {
      final seed = record.targetAvatarSeed != null &&
              PixelOrbSeedGenerator.isValidSeed(record.targetAvatarSeed)
          ? record.targetAvatarSeed
          : null;
      return RepaintBoundary(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: PixelOrbAvatar(
            seed: seed,
            fallbackKey: record.targetPersonaId ?? 'handoff',
            size: widget.size,
            ringWidth: 0,
            pulseOnTap: false,
            motion: PixelOrbMotion.staticFrame,
          ),
        ),
      );
    }

    // 2. Real phone app PNG cached by packageName or connectorId
    final cachedByPkg = widget.connectors.getCachedIconForPackage(
      record.packageName,
    );
    final cachedByConnector = record.connectorId != null
        ? widget.connectors.getCachedApp(record.connectorId!)?.iconPng
        : null;
    final iconBytes = _loadedIcon ?? cachedByPkg ?? cachedByConnector;

    if (iconBytes != null && iconBytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Image.memory(
          iconBytes,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }

    // 3. Internal tool tinted vector container (or fallback when uninstalled)
    final (iconData, tint, bg) = _vectorStyleFor(record, colors);
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: tint.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        iconData,
        size: widget.size * 0.56,
        color: tint,
      ),
    );
  }

  (IconData, Color, Color) _vectorStyleFor(
    ToolCallRecord record,
    ColorScheme colors,
  ) {
    if (record.isError) {
      return (
        LucideIcons.triangleAlert,
        colors.error,
        colors.errorContainer.withValues(alpha: 0.45),
      );
    }
    switch (record.toolName) {
      case 'device_telemetry':
      case 'system_info':
        return (
          LucideIcons.cpu,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'calculator':
        return (
          LucideIcons.calculator,
          colors.tertiary,
          colors.tertiaryContainer.withValues(alpha: 0.45),
        );
      case 'notes':
        return (
          LucideIcons.notebookPen,
          colors.secondary,
          colors.secondaryContainer.withValues(alpha: 0.55),
        );
      case 'reminders':
        return (
          LucideIcons.bellRing,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'clipboard':
      case 'read_clipboard':
        return (
          LucideIcons.clipboard,
          colors.secondary,
          colors.secondaryContainer.withValues(alpha: 0.5),
        );
      case 'local_rag_search':
        return (
          LucideIcons.bookOpen,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'list_calendar_events':
      case 'create_calendar_event':
        return (
          LucideIcons.calendar,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'draft_sms':
      case 'read_sms':
      case 'send_sms':
        return (
          LucideIcons.messageSquare,
          colors.secondary,
          colors.secondaryContainer.withValues(alpha: 0.5),
        );
      case 'set_alarm':
      case 'set_timer':
        return (
          LucideIcons.alarmClock,
          colors.tertiary,
          colors.tertiaryContainer.withValues(alpha: 0.45),
        );
      case 'search_contacts':
        return (
          LucideIcons.users,
          colors.secondary,
          colors.secondaryContainer.withValues(alpha: 0.5),
        );
      case 'draft_email':
        return (
          LucideIcons.mail,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'search_maps':
        return (
          LucideIcons.mapPin,
          colors.tertiary,
          colors.tertiaryContainer.withValues(alpha: 0.45),
        );
      case 'dial_number':
        return (
          LucideIcons.phone,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'web_search':
      case 'wikipedia_search':
      case 'arxiv_search':
      case 'fetch_url':
      case 'open_url':
        return (
          LucideIcons.globe,
          colors.primary,
          colors.primaryContainer.withValues(alpha: 0.45),
        );
      case 'shell_exec':
        return (
          LucideIcons.terminal,
          colors.onSurface,
          colors.surfaceContainerHighest.withValues(alpha: 0.7),
        );
      case 'workspace_write':
        return (
          LucideIcons.filePenLine,
          colors.onSurface,
          colors.surfaceContainerHighest.withValues(alpha: 0.7),
        );
      case 'workspace_read':
        return (
          LucideIcons.fileCode,
          colors.onSurfaceVariant,
          colors.surfaceContainerHighest.withValues(alpha: 0.6),
        );
      case 'surface_artifact':
        return (
          LucideIcons.paperclip,
          colors.tertiary,
          colors.tertiaryContainer.withValues(alpha: 0.45),
        );
      default:
        return (
          LucideIcons.wrench,
          colors.onSurfaceVariant,
          colors.surfaceContainerHighest.withValues(alpha: 0.6),
        );
    }
  }
}

class _InlineConfirmationCard extends StatefulWidget {
  const _InlineConfirmationCard({
    super.key,
    required this.record,
    required this.onConfirmStep,
  });

  final ToolCallRecord record;
  final ToolStepConfirmCallback onConfirmStep;

  @override
  State<_InlineConfirmationCard> createState() =>
      _InlineConfirmationCardState();
}

class _InlineConfirmationCardState extends State<_InlineConfirmationCard> {
  double? _timerMinutes;
  DateTime? _selectedDate;
  bool _editingShell = false;
  TextEditingController? _shellCmdController;

  @override
  void dispose() {
    _shellCmdController?.dispose();
    super.dispose();
  }

  PocketToolJacketTone _toneForTool(String name) {
    switch (name) {
      case 'search_contacts':
      case 'dial_number':
        return PocketToolJacketTone.contactsSky;
      case 'create_calendar_event':
      case 'list_calendar_events':
        return PocketToolJacketTone.calendarCobalt;
      case 'set_timer':
      case 'set_alarm':
        return PocketToolJacketTone.clockOrange;
      case 'draft_sms':
      case 'send_sms':
      case 'read_sms':
      case 'draft_email':
        return PocketToolJacketTone.ragEmerald;
      default:
        return PocketToolJacketTone.tasksYellow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final tokens = PocketDesignTokens.of(context);

    // Interactive Shell Approval Card (Approve / Edit / Deny)
    if (record.toolName == 'shell_exec') {
      final rawCmd = record.arguments['command']?.toString() ?? '';
      _shellCmdController ??= TextEditingController(text: rawCmd);
      final colors = Theme.of(context).colorScheme;
      final warning = record.error;

      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: GlassPanel(
            radius: 22,
            density: GlassDensity.regular,
            shadow: false,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.terminal,
                        size: 16,
                        color:
                            warning != null ? colors.error : colors.onSurface,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          warning != null
                              ? 'Security check'
                              : 'Approve command',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: warning != null
                                        ? colors.error
                                        : colors.onSurface,
                                  ),
                        ),
                      ),
                      Text(
                        record.arguments['background'] == true
                            ? 'Background'
                            : 'Shell',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                  if (warning != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.errorContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        warning,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.error,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (_editingShell)
                    TextField(
                      controller: _shellCmdController,
                      maxLines: 3,
                      minLines: 1,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: colors.surfaceContainerHighest
                            .withValues(alpha: 0.55),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colors.outlineVariant),
                        ),
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest
                            .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(
                        '\$ ${_shellCmdController!.text}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.2,
                          color: colors.onSurface,
                          height: 1.4,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            final edited =
                                Map<String, dynamic>.from(record.arguments);
                            edited['command'] =
                                _shellCmdController!.text.trim();
                            widget.onConfirmStep(
                              record.id,
                              true,
                              editedArgs: edited,
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: warning != null
                                ? colors.error
                                : colors.onSurface,
                            foregroundColor: warning != null
                                ? colors.onError
                                : colors.surface,
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 42),
                          ),
                          child: const Text('Allow'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _editingShell = !_editingShell);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.onSurface,
                          side: BorderSide(color: colors.outlineVariant),
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 42),
                        ),
                        child: Text(_editingShell ? 'Done' : 'Edit'),
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          widget.onConfirmStep(record.id, false);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: colors.error,
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 42),
                        ),
                        child: const Text('Deny'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Interactive Clock / Timer odometer scrubber card
    if (record.toolName == 'set_timer') {
      final rawSeconds = (record.arguments['seconds'] as num?)?.toDouble() ??
          ((record.arguments['minutes'] as num?)?.toDouble() ?? 10.0) * 60.0;
      final minutes = _timerMinutes ?? (rawSeconds / 60.0).clamp(1.0, 120.0);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: PocketClockScrubberCard(
            title: record.arguments['label']?.toString() ?? 'Set Timer',
            minutes: minutes,
            maxMinutes: 120,
            endLabel: '+2h',
            onMinutesChanged: (v) => setState(() => _timerMinutes = v),
            onCancel: () {
              HapticFeedback.lightImpact();
              widget.onConfirmStep(record.id, false);
            },
            onConfirm: () {
              HapticFeedback.mediumImpact();
              final updated = Map<String, dynamic>.from(record.arguments);
              if (updated.containsKey('seconds')) {
                updated['seconds'] = (minutes * 60).round();
              } else {
                updated['minutes'] = minutes.round();
              }
              widget.onConfirmStep(record.id, true, editedArgs: updated);
            },
          ),
        ),
      );
    }

    // Interactive Calendar picker card
    if (record.toolName == 'create_calendar_event') {
      final parsedStart = DateTime.tryParse(
        record.arguments['start']?.toString() ??
            record.arguments['start_iso']?.toString() ??
            record.arguments['date']?.toString() ??
            '',
      );
      final currentDate = _selectedDate ?? parsedStart ?? DateTime.now();
      final hour = parsedStart?.hour ?? 9;
      final minute = (parsedStart?.minute ?? 0).toString().padLeft(2, '0');
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: PocketCalendarPickerCard(
            eventTitle:
                record.arguments['title']?.toString() ?? 'Calendar Event',
            selectedDate: currentDate,
            timeLabel: '$hour:$minute',
            onDateChanged: (d) => setState(() => _selectedDate = d),
            onCancel: () {
              HapticFeedback.lightImpact();
              widget.onConfirmStep(record.id, false);
            },
            onConfirm: () {
              HapticFeedback.mediumImpact();
              final updated = Map<String, dynamic>.from(record.arguments);
              if (_selectedDate != null) {
                final merged = DateTime(
                  _selectedDate!.year,
                  _selectedDate!.month,
                  _selectedDate!.day,
                  hour,
                  parsedStart?.minute ?? 0,
                );
                updated['start'] = merged.toIso8601String();
                updated.remove('start_iso');
              }
              widget.onConfirmStep(record.id, true, editedArgs: updated);
            },
          ),
        ),
      );
    }

    final prettyArgs = const JsonEncoder.withIndent('  ').convert(
      record.arguments,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: PocketToolJacketCard(
          tone: _toneForTool(record.toolName),
          title: 'Confirm · ${record.appName ?? record.toolName}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (record.arguments.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.surface2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.hairline),
                  ),
                  child: Text(
                    prettyArgs,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: tokens.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PocketActionButton(
                    label: 'Confirm',
                    variant: PocketButtonVariant.primary,
                    height: 38,
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      widget.onConfirmStep(record.id, true);
                    },
                  ),
                  PocketActionButton(
                    label: 'Edit',
                    variant: PocketButtonVariant.secondary,
                    height: 38,
                    onPressed: () async {
                      final edited = await _showEditArgsDialog(
                        context,
                        record.arguments,
                      );
                      if (edited != null) {
                        widget.onConfirmStep(
                          record.id,
                          true,
                          editedArgs: edited,
                        );
                      }
                    },
                  ),
                  PocketActionButton(
                    label: 'Cancel',
                    variant: PocketButtonVariant.secondary,
                    height: 38,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      widget.onConfirmStep(record.id, false);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _showEditArgsDialog(
    BuildContext context,
    Map<String, dynamic> args,
  ) async {
    final controllers = {
      for (final entry in args.entries)
        entry.key: TextEditingController(text: entry.value?.toString() ?? ''),
    };
    final result = await showGlassDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => GlassDialog.alert(
        title: const Text('Edit parameters'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in controllers.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: entry.value,
                    decoration: InputDecoration(
                      labelText: entry.key,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final updated = <String, dynamic>{};
              for (final entry in args.entries) {
                final text = controllers[entry.key]!.text;
                if (entry.value is int) {
                  updated[entry.key] = int.tryParse(text) ?? entry.value;
                } else if (entry.value is double) {
                  updated[entry.key] = double.tryParse(text) ?? entry.value;
                } else if (entry.value is bool) {
                  updated[entry.key] = text.toLowerCase() == 'true';
                } else {
                  updated[entry.key] = text;
                }
              }
              Navigator.pop(dialogContext, updated);
            },
            child: const Text('Confirm & Run'),
          ),
        ],
      ),
    );
    for (final c in controllers.values) {
      c.dispose();
    }
    return result;
  }
}

class _ErrorQuickFixRow extends StatelessWidget {
  const _ErrorQuickFixRow({required this.record});

  final ToolCallRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final err = record.error ?? '';
    final isOfflineBlock = err.toLowerCase().contains('strict offline');
    final isPermission = err.toLowerCase().contains('permission');

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            err,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
          ),
          if (isOfflineBlock || isPermission)
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
              onPressed: () => context.push(
                isOfflineBlock
                    ? '/settings/privacy-network'
                    : '/settings/tool-permissions',
              ),
              icon: Icon(
                isOfflineBlock ? LucideIcons.shieldOff : LucideIcons.settings2,
                size: 14,
              ),
              label: Text(
                isOfflineBlock ? 'Network settings' : 'Fix permission',
              ),
            ),
        ],
      ),
    );
  }
}

class _StepPayloadDrawer extends StatelessWidget {
  const _StepPayloadDrawer({
    required this.record,
    required this.sources,
    this.onOpenUrl,
  });

  final ToolCallRecord record;
  final List<Uri> sources;
  final ValueChanged<Uri>? onOpenUrl;

  String _prettyJson(Object? data) {
    if (data is String) {
      try {
        return const JsonEncoder.withIndent('  ').convert(jsonDecode(data));
      } catch (_) {
        return data;
      }
    }
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (record.arguments.isNotEmpty)
            _PayloadCodeBox(
              title: 'Parameters',
              text: _prettyJson(record.arguments),
              borderColor: colors.tertiary,
            ),
          if (record.rawOutput != null || record.error != null) ...[
            if (record.arguments.isNotEmpty) const SizedBox(height: 8),
            _PayloadCodeBox(
              title: record.isError ? 'Error' : 'Result',
              text: _prettyJson(record.error ?? record.rawOutput),
              borderColor: record.isError ? colors.error : colors.primary,
            ),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final uri in sources)
                  ActionChip(
                    avatar: Icon(
                      LucideIcons.globe,
                      size: 14,
                      color: colors.onSurfaceVariant,
                    ),
                    label: Text(
                      uri.host.replaceFirst('www.', ''),
                      style: theme.textTheme.labelSmall,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.6),
                    ),
                    onPressed: onOpenUrl == null ? null : () => onOpenUrl!(uri),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PayloadCodeBox extends StatelessWidget {
  const _PayloadCodeBox({
    required this.title,
    required this.text,
    required this.borderColor,
  });

  final String title;
  final String text;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lines = text.trimRight().split('\n');
    const maxLines = 18;
    final shown = lines.length > maxLines
        ? '${lines.take(maxLines).join('\n')}\n…'
        : text;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.75),
            width: 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: borderColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    visualDensity: VisualDensity.compact,
                    iconSize: 15,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(ClipboardData(text: text));
                    },
                    icon: Icon(
                      LucideIcons.copy,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: SelectableText(
                shown,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.45,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
