import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pocketllm_lite/features/profile/presentation/providers/profile_provider.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/local_model.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../services/remote_provider_registry.dart';
import '../../domain/models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../providers/connection_status_provider.dart';
import '../providers/draft_message_provider.dart';
import '../providers/models_provider.dart';
import '../providers/quick_model_download_provider.dart';
import '../providers/trace_style_provider.dart';
import 'activity_trace.dart';
import 'chat_bubble.dart';
import 'increase_context_sheet.dart';
import 'thermal_banner.dart';
import 'thinking_trace.dart';

class ChatBody extends ConsumerStatefulWidget {
  const ChatBody({super.key});

  @override
  ConsumerState<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<ChatBody>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();

  /// Follow the conversation while the reader is at (or near) the bottom.
  /// Dragging up to read turns this off; coming back near the bottom, or
  /// sending a message, turns it on again. No "jump to bottom" button.
  bool _stickToBottom = true;
  bool _followScheduled = false;
  double _lastBottomInset = 0;

  /// How close to the end counts as "at the bottom", in logical pixels.
  static const double _stickThreshold = 200;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!mounted) return;
    final view = WidgetsBinding.instance.platformDispatcher.views.firstOrNull;
    if (view == null) return;
    final bottomInset = view.viewInsets.bottom / view.devicePixelRatio;
    final keyboardOpened = bottomInset > _lastBottomInset + 20;
    _lastBottomInset = bottomInset;
    if (keyboardOpened && _stickToBottom) {
      // Shift messages smoothly upward so the latest reply never hides behind
      // the composer / keyboard.
      _follow(force: true, delayed: true);
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final metrics = notification.metrics;
    final distance = metrics.maxScrollExtent - metrics.pixels;
    final userDriven = notification is ScrollUpdateNotification &&
        notification.dragDetails != null;
    if (userDriven || notification is ScrollEndNotification) {
      _stickToBottom = distance <= _stickThreshold;
    }
    return false;
  }

  /// Keeps the newest content in view, at most once per frame.
  void _follow({bool force = false, bool delayed = false}) {
    if (force) _stickToBottom = true;
    if (!_stickToBottom || _followScheduled) return;
    _followScheduled = true;
    void scrollNow() {
      _followScheduled = false;
      if (!mounted || !_scrollController.hasClients || !_stickToBottom) return;
      final position = _scrollController.position;
      final target = position.maxScrollExtent;
      final distance = target - position.pixels;
      if (distance <= 0.5) return;
      if (force && distance > 24) {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        // Streaming grows the list a little each frame; jumping keeps the
        // text steady instead of stacking overlapping animations.
        _scrollController.jumpTo(target);
      }
    }

    if (delayed) {
      Future<void>.delayed(const Duration(milliseconds: 80), () {
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) => scrollNow());
        }
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => scrollNow());
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    if (bottomInset > _lastBottomInset + 20 && _stickToBottom) {
      _lastBottomInset = bottomInset;
      _follow(force: true);
    } else if ((bottomInset - _lastBottomInset).abs() > 2) {
      _lastBottomInset = bottomInset;
    }

    final connectionStatusAsync = ref.watch(autoConnectionStatusProvider);
    final messages = ref.watch(chatProvider.select((s) => s.messages));
    final isGenerating = ref.watch(chatProvider.select((s) => s.isGenerating));

    ref.listen(chatProvider.select((s) => s.currentSessionId), (prev, next) {
      if (prev != next) _follow(force: true);
    });

    ref.listen(chatProvider.select((s) => s.messages.length), (prev, next) {
      if (next > (prev ?? 0)) {
        // A new message (usually the person's own) always brings the
        // conversation back to the bottom.
        final last = ref.read(chatProvider).messages.lastOrNull;
        _follow(force: last?.role == 'user');
      }
    });

    ref.listen(chatProvider.select((s) => s.streamingContent.length), (
      prev,
      next,
    ) {
      if (next != (prev ?? 0)) _follow();
    });

    ref.listen(chatProvider.select((s) => s.streamingThinkingContent.length), (
      prev,
      next,
    ) {
      if (next != (prev ?? 0)) _follow();
    });

    ref.listen(chatProvider.select((s) => s.activeToolCalls.length), (
      prev,
      next,
    ) {
      if (next != (prev ?? 0)) _follow();
    });

    ref.listen(chatProvider.select((s) => s.isGenerating), (prev, next) {
      // The finished reply can re-lay out (markdown, sources); keep it in
      // view when the reader was following along.
      if (prev == true && next == false) _follow();
      if (prev == false && next == true) _follow(force: true);
    });

    final traceStyle = ref.watch(traceStyleProvider);
    final useTools = ref.watch(chatProvider.select((s) => s.useTools));
    bool detailedFor(List<ToolActivity> tools) =>
        traceStyle == TraceStyle.detailed ||
        (traceStyle == TraceStyle.auto &&
            (useTools || tools.any((t) => t.name != 'web_search')));

    final selectedModel =
        ref.watch(chatProvider.select((s) => s.selectedModel));
    final localState = ref.watch(modelManagerProvider);
    final isLocalModel = localState.models.containsKey(selectedModel) &&
        localState.models[selectedModel]?.status == DownloadStatus.downloaded;
    final isRemoteModel =
        RemoteProviderConfig.decodeSelection(selectedModel) != null;

    return connectionStatusAsync.when(
      data: (isConnected) {
        if (!isConnected && !isLocalModel && !isRemoteModel) {
          return _DisconnectedState();
        }

        if (messages.isEmpty && !isGenerating) {
          return const _EmptyState();
        }

        // Runs of tool call / result messages become one activity group.
        final items = <_ChatItem>[];
        for (var i = 0; i < messages.length;) {
          if (isToolMessage(messages[i])) {
            final start = i;
            while (i < messages.length && isToolMessage(messages[i])) {
              i++;
            }
            final run = messages.sublist(start, i);
            items.add(
              _ChatItem(
                key: run.first.timestamp.microsecondsSinceEpoch,
                tools: parseToolActivities(run),
              ),
            );
          } else {
            items.add(
              _ChatItem(
                key: messages[i].timestamp.microsecondsSinceEpoch,
                message: messages[i],
              ),
            );
            i++;
          }
        }

        return Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: EdgeFade(
                top: 28,
                bottom: 176 + MediaQuery.paddingOf(context).bottom,
                child: ListView.builder(
                  controller: _scrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  // Never smaller than the fade zones, or content at rest
                  // would look washed out.
                  padding: EdgeInsets.only(
                    top: 28,
                    bottom: 196 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: items.length + (isGenerating ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < items.length) {
                      final item = items[index];
                      final tools = item.tools;
                      if (tools != null) {
                        return _ToolGroup(
                          key: ValueKey('tools_${item.key}'),
                          tools: tools,
                          detailed: detailedFor(tools),
                          live: isGenerating && index == items.length - 1,
                        );
                      }
                      final previous =
                          index > 0 ? items[index - 1].tools : null;
                      return ChatBubble(
                        key: ValueKey(item.message),
                        message: item.message!,
                        detailedTrace: detailedFor(previous ?? const []),
                      );
                    } else {
                      final previous = items.isEmpty ? null : items.last.tools;
                      return _StreamingChatBubble(
                        key: const ValueKey('streaming_assistant_turn'),
                        detailed: detailedFor(previous ?? const []),
                      );
                    }
                  },
                ),
              ),
            ),
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ThermalBanner(),
                  _ContextStatusBanner(),
                ],
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) => const SizedBox.shrink(),
    );
  }
}

/// Floating Liquid Glass status banner for context-full recovery (one-tap
/// "Raise context & reload") and settled compaction notices.
class _ContextStatusBanner extends ConsumerWidget {
  const _ContextStatusBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contextFull =
        ref.watch(chatProvider.select((s) => s.contextFullPrompt));
    final reason = ref.watch(chatProvider.select((s) => s.contextFullReason));
    final compactionNotice =
        ref.watch(chatProvider.select((s) => s.lastCompactionNotice));

    if (!contextFull &&
        (compactionNotice == null || compactionNotice.isEmpty)) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (contextFull) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
        child: GlassPanel(
          radius: 22,
          density: GlassDensity.regular,
          shadow: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              children: [
                const LiquidGlassIconBadge(
                  icon: LucideIcons.maximize2,
                  tone: GlassIconTone.tertiary,
                  size: 36,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Context window full',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        reason ??
                            'Partial reply kept. Raise context to continue.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.onSurface,
                    foregroundColor: colors.surface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () =>
                      showIncreaseContextSheet(context, reason: reason),
                  child: const Text('Raise'),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    LucideIcons.x,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  onPressed: () => ref
                      .read(chatProvider.notifier)
                      .dismissContextFullBanner(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
      child: Center(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          decoration: BoxDecoration(
            color: (isDark ? colors.surfaceContainerHigh : colors.surfaceBright)
                .withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.shrink, size: 14, color: colors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  compactionNotice!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () =>
                    ref.read(chatProvider.notifier).clearCompactionNotice(),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    LucideIcons.x,
                    size: 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quiet bottom-left editorial stage rendered over the live interactive
/// underwater ASCII shark when no local or remote model is active yet.
///
/// Uses [IgnorePointer] on the editorial copy so taps anywhere in open water
/// pass straight through to the swimming shark!
class _DisconnectedState extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PocketDesignTokens.of(context);
    final dlState = ref.watch(quickModelDownloadProvider);

    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: EdgeInsets.fromLTRB(26, 16, 26, 186 + bottomSafe),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IgnorePointer(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 296),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'No model\nloaded.',
                        style: TextStyle(
                          fontSize: 32.5,
                          fontWeight: FontWeight.w700,
                          height: 1.06,
                          letterSpacing: -1.15,
                          color: tokens.textStrong,
                          shadows: <Shadow>[
                            Shadow(
                              color: tokens.canvasBg.withValues(
                                alpha: tokens.isDark ? 0.74 : 0.92,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap Set up a model above to load local weights or link a server.',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        height: 1.44,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (dlState.isDownloading) ...[
              const SizedBox(height: 12),
              _CanvasDownloadStrip(state: dlState),
            ] else if (dlState.error != null) ...[
              const SizedBox(height: 12),
              _CanvasDownloadErrorStrip(error: dlState.error!),
            ],
          ],
        ),
      ),
    );
  }
}

class _CanvasDownloadStrip extends ConsumerWidget {
  const _CanvasDownloadStrip({required this.state});

  final QuickModelDownloadState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PocketDesignTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final pct = (state.progress * 100).clamp(0, 100).toStringAsFixed(0);
    final cyan = colorScheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 11, 10, 11),
          decoration: BoxDecoration(
            color:
                tokens.surface1.withValues(alpha: tokens.isDark ? 0.72 : 0.86),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.hairlineStrong),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Downloading ${state.modelName ?? 'model'}...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        color: tokens.textStrong,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: cyan,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Cancel download',
                    icon: Icon(
                      LucideIcons.x,
                      size: 15,
                      color: tokens.textSecondary,
                    ),
                    onPressed: () =>
                        ref.read(quickModelDownloadProvider.notifier).cancel(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 4.5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: tokens.hairline),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: state.progress.clamp(0.02, 1.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                colorScheme.primary,
                                tokens.accent,
                                tokens.success,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CanvasDownloadErrorStrip extends ConsumerWidget {
  const _CanvasDownloadErrorStrip({required this.error});

  final String error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PocketDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.surface1.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.danger.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.circleAlert, size: 15, color: tokens.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.8, color: tokens.textPrimary),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(LucideIcons.x, size: 15, color: tokens.textSecondary),
            onPressed: () =>
                ref.read(quickModelDownloadProvider.notifier).clearError(),
          ),
        ],
      ),
    );
  }
}

/// Quiet editorial ready-state over the swimming interactive ASCII shark when
/// a model is ready and the chat session has no messages yet.
class _EmptyState extends ConsumerWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PocketDesignTokens.of(context);
    final profile = ref.watch(profileProvider);
    final displayName = profile.name.trim();
    final selectedId = ref.watch(chatProvider.select((s) => s.selectedModel));
    final models = ref.watch(unifiedModelsProvider).asData?.value ?? const [];

    String activeLabel = selectedId.split('/').last;
    for (final m in models) {
      if (m.id == selectedId) {
        activeLabel = m.name;
        break;
      }
    }
    if (activeLabel.trim().isEmpty) {
      activeLabel = 'Local model';
    }

    final title = displayName.isNotEmpty
        ? AppLocalizations.of(context).chatBodyGreetingNamed(displayName)
        : 'Ready to\nchat.';

    const suggestions = <String>[
      'Explain binary search step by step',
      'Set an 8:00 AM alarm for tomorrow',
      'Summarize the Pomodoro technique',
    ];

    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 16, 20, 182 + bottomSafe),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IgnorePointer(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 304),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 32.0,
                          fontWeight: FontWeight.w700,
                          height: 1.06,
                          letterSpacing: -1.1,
                          color: tokens.textStrong,
                          shadows: <Shadow>[
                            Shadow(
                              color: tokens.canvasBg.withValues(
                                alpha: tokens.isDark ? 0.74 : 0.92,
                              ),
                              blurRadius: 20,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$activeLabel is active. Tap open water to play with the shark.',
                      style: TextStyle(
                        fontSize: 13.4,
                        height: 1.44,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: suggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final prompt = suggestions[i];
                  return Material(
                    color: tokens.surface1.withValues(
                      alpha: tokens.isDark ? 0.68 : 0.84,
                    ),
                    shape: StadiumBorder(
                      side: BorderSide(color: tokens.hairline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ref.read(draftMessageProvider.notifier).state = prompt;
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              prompt,
                              style: TextStyle(
                                fontSize: 12.2,
                                fontWeight: FontWeight.w500,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              LucideIcons.arrowUpRight,
                              size: 14,
                              color: tokens.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreamingChatBubble extends ConsumerStatefulWidget {
  const _StreamingChatBubble({super.key, this.detailed = false});

  final bool detailed;

  @override
  ConsumerState<_StreamingChatBubble> createState() =>
      _StreamingChatBubbleState();
}

class _StreamingChatBubbleState extends ConsumerState<_StreamingChatBubble> {
  late final DateTime _timestamp;

  @override
  void initState() {
    super.initState();
    _timestamp = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(chatProvider.select((s) => s.streamingContent));
    final thinking = ref.watch(
      chatProvider.select((s) => s.streamingThinkingContent),
    );
    final activeToolCalls = ref.watch(
      chatProvider.select((s) => s.activeToolCalls),
    );
    final isModelLoading = ref.watch(
      chatProvider.select((s) => s.isModelLoading),
    );
    final isCompacting = ref.watch(
      chatProvider.select((s) => s.isCompactingContext),
    );
    final isSearchingWeb = ref.watch(
      chatProvider.select((s) => s.isSearchingWeb),
    );

    if (isCompacting && content.isEmpty && activeToolCalls.isEmpty) {
      return const _ThinkingStatus(
        title: 'Compacting context…',
        subtitle: 'Summarizing earlier turns to keep room',
      );
    }

    if (isModelLoading && activeToolCalls.isEmpty) {
      return _ThinkingStatus(
        title: AppLocalizations.of(context)
            .chatBodyLoadingModel
            .replaceAll('*', ''),
        subtitle: 'Loading weights into memory',
      );
    }

    // Before the first token: only the orb, like a breath before speaking.
    if (content.isEmpty && thinking.isEmpty && activeToolCalls.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: isSearchingWeb
                ? const ThinkingHeadline(
                    key: ValueKey('search'),
                    title: 'Searching the web',
                    orbState: AgentOrbState.searching,
                  )
                : const SizedBox(
                    key: ValueKey('wait'),
                    height: 30,
                    child: Center(
                      widthFactor: 1,
                      child: AgentOrb(
                        state: AgentOrbState.waiting,
                        size: ThinkingHeadline.orbSize,
                      ),
                    ),
                  ),
          ),
        ),
      );
    }

    return ChatBubble(
      isStreaming: true,
      detailedTrace: widget.detailed,
      streamingToolCalls: activeToolCalls,
      onConfirmToolStep: (callId, approved, {editedArgs}) {
        ref.read(chatProvider.notifier).resolveToolConfirmation(
              callId,
              approved,
              editedArgs: editedArgs,
            );
      },
      message: ChatMessage(
        role: 'assistant',
        content: content,
        timestamp: _timestamp,
        thinkingContent: thinking.isNotEmpty ? thinking : null,
        avatarSeed: ref.read(chatProvider.notifier).activeAvatarSeed,
      ),
    );
  }
}

/// A calm, editorial "working" row: an animated bloom orb, the current
/// activity, and a soft skeleton while the first tokens are on their way.
class _ThinkingStatus extends ConsumerWidget {
  const _ThinkingStatus({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final model = ref.watch(chatProvider.select((s) => s.selectedModel));
    final modelName = model.split('/').last;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AgentOrb(
                state: AgentOrbState.background,
                variant: AgentOrbVariant.spiral,
                size: 24,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, if (current != null) current],
                  ),
                  child: Text(
                    title,
                    key: ValueKey(title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(left: 35),
              child: Text(
                '$subtitle · $modelName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One row of the chat list: a message, or a run of tool activity.
class _ChatItem {
  const _ChatItem({required this.key, this.message, this.tools});

  final int key;
  final ChatMessage? message;
  final List<ToolActivity>? tools;
}

/// A turn's tool activity: the detailed rail, or one calm line that opens the
/// rail in a glass sheet.
class _ToolGroup extends ConsumerWidget {
  const _ToolGroup({
    super.key,
    required this.tools,
    required this.detailed,
    required this.live,
  });

  final List<ToolActivity> tools;
  final bool detailed;
  final bool live;

  Future<void> _openUrl(BuildContext context, WidgetRef ref, Uri uri) async {
    try {
      await ref
          .read(externalNavigationServiceProvider)
          .openHttpUrl(uri, trigger: 'tool_source');
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tools.isEmpty) return const SizedBox.shrink();
    final nodes = [for (final tool in tools) ToolNode(tool)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
      child: Align(
        alignment: Alignment.centerLeft,
        child: detailed
            ? ActivityTrace(
                nodes: nodes,
                live: live,
                onOpenUrl: (uri) => _openUrl(context, ref, uri),
              )
            : ToolStepsRow(
                tools: tools,
                live: live,
                onOpen: () => showGlassSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  density: GlassDensity.thick,
                  builder: (sheetContext) => SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    child: ActivityTrace(
                      nodes: nodes,
                      initiallyExpanded: true,
                      onOpenUrl: (uri) => _openUrl(sheetContext, ref, uri),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
