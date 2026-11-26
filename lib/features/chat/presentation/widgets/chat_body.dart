import '../../../../core/widgets/pulso/pulso_icon.dart';
import '../../../../core/widgets/pulso/pulso_icon_data.g.dart';
import 'thermal_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_m3shapes/flutter_m3shapes.dart';
import '../../../../core/theme/app_motion.dart';
import '../../domain/models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../providers/connection_status_provider.dart';
import '../providers/draft_message_provider.dart';
import 'package:pocketllm_lite/features/profile/presentation/providers/profile_provider.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../models/local_model.dart';
import 'chat_bubble.dart';
import '../../../../services/remote_provider_registry.dart';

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
      setState(() {
        _showScrollToBottom = show;
      });
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: AppMotion.durationMD,
        curve: AppMotion.curveEnter,
      );
    }
  }

  void _throttledScrollToBottom() {
    final now = DateTime.now();
    if (_lastAutoScroll == null ||
        now.difference(_lastAutoScroll!) > const Duration(milliseconds: 100)) {
      _scrollToBottom();
      _lastAutoScroll = now;
    }
  }

  @override
  Widget build(BuildContext context) {
    final connectionStatusAsync = ref.watch(autoConnectionStatusProvider);
    final messages = ref.watch(chatProvider.select((s) => s.messages));
    final isGenerating = ref.watch(chatProvider.select((s) => s.isGenerating));
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Auto-scroll logic
    ref.listen(chatProvider.select((s) => s.messages.length), (prev, next) {
      if (next > (prev ?? 0)) {
        Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
      }
    });

    // Throttled scroll for streaming content
    ref.listen(chatProvider.select((s) => s.streamingContent.length), (
      prev,
      next,
    ) {
      if (next > (prev ?? 0)) {
        _throttledScrollToBottom();
      }
    });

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

        if (messages.isEmpty) {
          return const _EmptyState();
        }

        return Stack(
          children: [
            ListView.builder(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 16, bottom: 16),
              itemCount: messages.length + (isGenerating ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < messages.length) {
                  return ChatBubble(
                    key: ValueKey(messages[index]),
                    message: messages[index],
                  );
                } else {
                  return const _StreamingChatBubble();
                }
              },
            ),
            const Positioned(top: 0, left: 0, right: 0, child: ThermalBanner()),
            // Scroll-to-bottom FAB
            Positioned(
              right: 16,
              bottom: 16,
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
                        label: 'Scroll to bottom',
                        button: true,
                        child: FloatingActionButton.small(
                          onPressed: _scrollToBottom,
                          tooltip: 'Scroll to bottom',
                          backgroundColor: colorScheme.surfaceContainerHigh,
                          foregroundColor: colorScheme.primary,
                          elevation: 3,
                          child: const Icon(Icons.keyboard_arrow_down_rounded),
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

/// Disconnected state — M3 themed with M3 expressive shape
class _DisconnectedState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              M3Container(
                Shapes.soft_burst,
                width: 100,
                height: 100,
                color: colorScheme.errorContainer.withValues(alpha: 0.5),
                child: Center(
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 48,
                    color: colorScheme.error,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No model ready',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Download an on-device model, or connect an Ollama or '
                'OpenAI-compatible server.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => context.push('/settings/model-catalog'),
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Get a model'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/settings/privacy-network'),
                    icon: const Icon(Icons.dns_rounded),
                    label: const Text('Connect a server'),
                  ),
                  TextButton.icon(
                    onPressed: () => context.push('/settings/docs'),
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Setup guide'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state — M3 themed with Gemini-style personalized greeting and suggestions
class _EmptyState extends ConsumerWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final profile = ref.watch(profileProvider);
    final displayName = profile.name.trim();

    final selectedModel =
        ref.watch(chatProvider.select((s) => s.selectedModel));
    final localModels = ref.watch(modelManagerProvider).models;
    final onDevice = localModels.containsKey(selectedModel) &&
        localModels[selectedModel]?.status == DownloadStatus.downloaded;
    final modelName =
        RemoteProviderConfig.decodeSelection(selectedModel) != null
            ? 'Remote model'
            : selectedModel;

    final greeting = displayName.isNotEmpty
        ? 'Hi $displayName, what\'s on your mind?'
        : 'Hi, what\'s on your mind?';

    // Suggestions must be things a text model can really do on this app.
    final suggestions = [
      'Explain how a binary search works, step by step',
      'Draft a polite email asking to reschedule a meeting',
      'Summarize the key ideas of the Pomodoro technique in five bullets',
    ];

    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Entrance(
                index: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 52,
                    height: 52,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: PulsoIcon(
                      PulsoIcons.sparkles,
                      size: 26,
                      color: colorScheme.onPrimaryContainer,
                      playOnAppear: true,
                    ),
                  ),
                ),
              ),
              Semantics(
                header: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    greeting,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                      letterSpacing: -0.5,
                      fontSize: 26,
                    ),
                    textAlign: TextAlign.left,
                  ),
                ),
              ),
              _EmptyStateContext(modelName: modelName, onDevice: onDevice),
              const SizedBox(height: 24),
              // Suggestions column
              ...suggestions.asMap().entries.map((entry) {
                final suggestion = entry.value;
                return _Entrance(
                  index: entry.key + 1,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          ref.read(draftMessageProvider.notifier).state =
                              suggestion;
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 18,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHigh.withValues(
                              alpha: 0.6,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.15,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  suggestion,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurface.withValues(
                                      alpha: 0.85,
                                    ),
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.05,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: PulsoIcon(
                                  PulsoIcons.arrowUp,
                                  size: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

/// Which model will answer and where it runs, so the first screen says what
/// the app is about to do.
class _EmptyStateContext extends StatelessWidget {
  final String modelName;
  final bool onDevice;

  const _EmptyStateContext({required this.modelName, required this.onDevice});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ContextChip(
          icon: onDevice ? PulsoIcons.smartphone : PulsoIcons.globe,
          label: onDevice ? 'On this phone' : 'Your server',
          background: colors.secondaryContainer,
          foreground: colors.onSecondaryContainer,
        ),
        _ContextChip(
          icon: PulsoIcons.cpu,
          label: modelName,
          background: colors.surfaceContainerHigh,
          foreground: colors.onSurfaceVariant,
        ),
      ],
    );
  }
}

class _ContextChip extends StatelessWidget {
  final String icon;
  final String label;
  final Color background;
  final Color foreground;

  const _ContextChip({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulsoIcon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades and lifts its child in, staggered by [index]. Does nothing visible
/// when the system asks for reduced motion.
class _Entrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _Entrance({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration:
          reduce ? Duration.zero : Duration(milliseconds: 320 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 16),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _StreamingChatBubble extends ConsumerStatefulWidget {
  const _StreamingChatBubble();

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
    final isModelLoading = ref.watch(
      chatProvider.select((s) => s.isModelLoading),
    );

    if (isModelLoading) {
      return ChatBubble(
        message: ChatMessage(
          role: 'assistant',
          content: '*Loading model, please wait...*',
          timestamp: _timestamp,
        ),
      );
    }

    return ChatBubble(
      message: ChatMessage(
        role: 'assistant',
        content: content,
        timestamp: _timestamp,
        thinkingContent: thinking.isNotEmpty ? thinking : null,
      ),
    );
  }
}
