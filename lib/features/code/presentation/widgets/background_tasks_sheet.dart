import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_tokens.dart';
import '../../../../design_system/design_system.dart';
import '../../domain/code_models.dart';
import '../../providers/code_providers.dart';

/// Opens the Background Tasks Liquid Glass bottom sheet (Running & Finished
/// sections, live elapsed timers, log inspector, Stop/Kill, and jump to shell).
Future<void> showBackgroundTasksSheet(
  BuildContext context, {
  BridgeJobInfo? initialJob,
  void Function(BridgeJobInfo job)? onJumpToTerminal,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _BackgroundTasksSheet(
      initialJob: initialJob,
      onJumpToTerminal: onJumpToTerminal,
    ),
  );
}

class _BackgroundTasksSheet extends ConsumerStatefulWidget {
  const _BackgroundTasksSheet({
    this.initialJob,
    this.onJumpToTerminal,
  });

  final BridgeJobInfo? initialJob;
  final void Function(BridgeJobInfo job)? onJumpToTerminal;

  @override
  ConsumerState<_BackgroundTasksSheet> createState() =>
      _BackgroundTasksSheetState();
}

class _BackgroundTasksSheetState extends ConsumerState<_BackgroundTasksSheet> {
  Timer? _tickTimer;
  bool _runningOpen = true;
  bool _finishedOpen = true;
  String? _inspectedJobId;
  String _inspectedLogs = '';
  bool _loadingLogs = false;

  @override
  void initState() {
    super.initState();
    _inspectedJobId = widget.initialJob?.id;
    if (widget.initialJob != null) {
      unawaited(_loadLogs(widget.initialJob!));
    }
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      final inspected = _findInspected();
      if (inspected != null && inspected.isRunning) {
        unawaited(_loadLogs(inspected, silent: true));
      }
    });
    Future.microtask(() => ref.read(codeDevicesProvider.notifier).refreshAll());
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  BridgeJobInfo? _findInspected() {
    final id = _inspectedJobId;
    if (id == null) return null;
    for (final j in ref.read(codeDevicesProvider).jobs) {
      if (j.id == id) return j;
    }
    return widget.initialJob;
  }

  Future<void> _loadLogs(BridgeJobInfo job, {bool silent = false}) async {
    if (!silent && mounted) setState(() => _loadingLogs = true);
    try {
      final logs =
          await ref.read(codeDevicesProvider.notifier).fetchJobLogs(job);
      if (mounted) {
        setState(() {
          _inspectedLogs = logs;
          _loadingLogs = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingLogs = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final devicesState = ref.watch(codeDevicesProvider);
    final jobs = devicesState.jobs;
    final running = jobs.where((j) => j.isRunning).toList(growable: false);
    final finished = jobs.where((j) => !j.isRunning).toList(growable: false);
    final inspected = _findInspected();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: inspected != null
          ? _buildDetailView(context, inspected, theme, colors)
          : _buildListView(context, running, finished, theme, colors),
    );
  }

  Widget _buildListView(
    BuildContext context,
    List<BridgeJobInfo> running,
    List<BridgeJobInfo> finished,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 14, 10),
          child: Row(
            children: [
              GlassCloseCircleButton(
                tooltip: 'Close',
                size: 36,
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Background tasks',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh tasks',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ref.read(codeDevicesProvider.notifier).refreshAll();
                },
                icon: const Icon(LucideIcons.refreshCw, size: 18),
              ),
            ],
          ),
        ),
        Expanded(
          child: running.isEmpty && finished.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.terminal,
                        size: 32,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No background tasks yet',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    _SectionToggle(
                      label: 'Running',
                      count: running.length,
                      open: _runningOpen,
                      onTap: () => setState(() => _runningOpen = !_runningOpen),
                    ),
                    if (_runningOpen) ...[
                      if (running.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 4,
                          ),
                          child: Text(
                            'None running',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (final job in running) ...[
                          _JobCard(
                            job: job,
                            onTap: () {
                              setState(() {
                                _inspectedJobId = job.id;
                                _inspectedLogs = '';
                              });
                              unawaited(_loadLogs(job));
                            },
                            onStop: () {
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(codeDevicesProvider.notifier)
                                  .stopJob(job);
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                    const SizedBox(height: 14),
                    _SectionToggle(
                      label: 'Finished',
                      count: finished.length,
                      open: _finishedOpen,
                      onTap: () =>
                          setState(() => _finishedOpen = !_finishedOpen),
                    ),
                    if (_finishedOpen)
                      for (final job in finished) ...[
                        _JobCard(
                          job: job,
                          onTap: () {
                            setState(() {
                              _inspectedJobId = job.id;
                              _inspectedLogs = '';
                            });
                            unawaited(_loadLogs(job));
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildDetailView(
    BuildContext context,
    BridgeJobInfo job,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final tokens = PocketDesignTokens.of(context);
    final statusLabel = switch (job.status) {
      'running' => 'In progress',
      'stopped' => 'Stopped',
      'failed' => 'Failed${job.exitCode != null ? ' (${job.exitCode})' : ''}',
      _ => 'Completed',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Row(
            children: [
              LiquidGlassBackCircle(
                onTap: () => setState(() => _inspectedJobId = null),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.backend.shortLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$statusLabel · ${job.elapsedLabel}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: job.isRunning
                            ? tokens.accent
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (job.isRunning)
                OutlinedButton(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    ref.read(codeDevicesProvider.notifier).stopJob(job);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                    side:
                        BorderSide(color: colors.error.withValues(alpha: 0.5)),
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, 36),
                  ),
                  child: const Text('Stop'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              Text(
                'Description',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  job.title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Command',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copy command',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: job.command));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Command copied'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.copy, size: 16),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SelectableText(
                  job.command,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.2,
                    color: colors.onSurface,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Output',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                constraints: const BoxConstraints(minHeight: 160),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _loadingLogs
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : SelectableText(
                        _inspectedLogs.trim().isEmpty
                            ? 'No output yet.'
                            : _inspectedLogs,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.8,
                          color: colors.onSurface,
                          height: 1.45,
                        ),
                      ),
              ),
            ],
          ),
        ),
        if (widget.onJumpToTerminal != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                widget.onJumpToTerminal!(job);
              },
              icon: const Icon(LucideIcons.terminal, size: 18),
              label: const Text('Open in Terminal'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.onSurface,
                foregroundColor: colors.surface,
                minimumSize: const Size(0, 48),
                shape: const StadiumBorder(),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionToggle extends StatelessWidget {
  const _SectionToggle({
    required this.label,
    required this.count,
    required this.open,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count > 0 ? '$label $count' : label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              open ? Icons.expand_more_rounded : Icons.chevron_right_rounded,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.onTap,
    this.onStop,
  });

  final BridgeJobInfo job;
  final VoidCallback onTap;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final statusWord = switch (job.status) {
      'running' => job.elapsedLabel,
      'stopped' => 'Stopped',
      'failed' => 'Failed',
      _ => 'Completed',
    };

    return Material(
      color: colors.surfaceBright.withValues(alpha: isDark ? 0.08 : 0.62),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Icon(
                LucideIcons.terminal,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          job.backend.shortLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          statusWord,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontFamily: job.isRunning ? 'monospace' : null,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onStop != null)
                IconButton(
                  tooltip: 'Stop task',
                  onPressed: onStop,
                  icon: Icon(
                    Icons.stop_circle_outlined,
                    size: 24,
                    color: colors.onSurfaceVariant,
                  ),
                )
              else
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
