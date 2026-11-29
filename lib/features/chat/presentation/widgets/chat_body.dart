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
import 'thermal_banner.dart';
import 'thinking_trace.dart';

class ChatBody extends ConsumerStatefulWidget {
  const ChatBody({super.key});

  @override
  ConsumerState<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<ChatBody> {
  final ScrollController _scrollController = ScrollController();
  bool _showScrollToBottom = false;
  DateTime? _lastAutoScroll;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    final show = (maxScroll - currentScroll) > 300;

    if (show != _showScrollToBottom) {
      setState(() => _showScrollToBottom = show);
    }
  }

  void _scrollToBottom({bool jump = false}) {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (jump) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _throttledScrollToBottom() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    // Only auto-follow while user is near the bottom so manual reading works.
    if ((pos.maxScrollExtent - pos.pixels) > 260) return;

    final now = DateTime.now();
    if (_lastAutoScroll == null ||
        now.difference(_lastAutoScroll!) > const Duration(milliseconds: 60)) {
      _lastAutoScroll = now;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToBottom();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectionStatusAsync = ref.watch(autoConnectionStatusProvider);
    final messages = ref.watch(chatProvider.select((s) => s.messages));
    final isGenerating = ref.watch(chatProvider.select((s) => s.isGenerating));
    final colorScheme = Theme.of(context).colorScheme;

    ref.listen(chatProvider.select((s) => s.messages.length), (prev, next) {
      if (next > (prev ?? 0)) {
        Future.delayed(const Duration(milliseconds: 60), _scrollToBottom);
      }
    });

    ref.listen(chatProvider.select((s) => s.streamingContent.length), (
      prev,
      next,
    ) {
      if (next > (prev ?? 0)) {
        _throttledScrollToBottom();
      }
    });

    ref.listen(chatProvider.select((s) => s.streamingThinkingContent.length), (
      prev,
      next,
    ) {
      if (next > (prev ?? 0)) {
        _throttledScrollToBottom();
      }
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
            ListView.builder(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 12, bottom: 196),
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
                  final previous = index > 0 ? items[index - 1].tools : null;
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
            const Positioned(top: 0, left: 0, right: 0, child: ThermalBanner()),
            Positioned(
              right: 16,
              bottom: 184,
              child: AnimatedSwitcher(
                duration: AppMotion.durationSM,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: CurvedAnimation(
                    parent: animation,
                    curve: AppMotion.curveOvershoot,
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: _showScrollToBottom
                    ? Semantics(
                        key: const ValueKey('scroll_fab'),
                        label:
                            AppLocalizations.of(context).chatBodyScrollToBottom,
                        button: true,
                        child: FloatingActionButton.small(
                          onPressed: _scrollToBottom,
                          tooltip: AppLocalizations.of(context)
                              .chatBodyScrollToBottom,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          foregroundColor: colorScheme.onSurface,
                          elevation: 2,
                          child: const Icon(LucideIcons.arrowDown, size: 18),
                        ),
                      )
                    : const SizedBox.shrink(),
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
    final isSearchingWeb = ref.watch(
      chatProvider.select((s) => s.isSearchingWeb),
    );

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
