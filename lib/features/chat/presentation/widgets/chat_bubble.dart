import '../../../../core/avatar/avatar_identity_service.dart';
import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../core/avatar/pixel_orb_seed.dart';
import '../../../../core/widgets/liquid_glass_chat/user_message_focus_overlay.dart';
import 'citation_chips.dart';
import '../../../../design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/utils/image_decoder.dart';
import '../../../../core/utils/markdown_handlers.dart';
import '../../../../core/utils/url_validator.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/tool_call_record.dart';
import '../../../settings/presentation/providers/appearance_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/editing_message_provider.dart';
import '../../../../core/providers.dart';
import '../dialogs/report_response_dialog.dart';
import 'activity_trace.dart';
import 'thinking_trace.dart';
import 'tool_calls_timeline.dart';
import '../providers/audio_provider.dart';

// Helper class for formatting timestamps
class TimestampFormatter {
  static String format(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays < 1) {
      final hour = timestamp.hour;
      final minute = timestamp.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';
      final formattedHour = hour % 12 == 0 ? 12 : hour % 12;
      return '$formattedHour:$minute $period';
    } else if (difference.inDays < 2) {
      return 'Yesterday';
    } else {
      return '${timestamp.month}/${timestamp.day}/${timestamp.year}';
    }
  }
}

class ChatBubble extends ConsumerStatefulWidget {
  final ChatMessage message;
  final bool isStreaming;

  /// Show reasoning as an activity-rail row instead of the calm headline.
  final bool detailedTrace;

  /// Live tool calls during streaming (committed calls live in `message.toolCalls`).
  final List<ToolCallRecord> streamingToolCalls;

  /// Handler for inline confirmation cards while a tool step awaits approval.
  final ToolStepConfirmCallback? onConfirmToolStep;

  /// Optional session ID used for starring/saving messages outside main Chat
  /// (for example, in Code Mode). Defaults to `chatProvider.currentSessionId`.
  final String? starSessionId;

  /// Optional edit handler for user messages outside main Chat.
  final void Function(ChatMessage message, String newContent)? onSaveEdit;

  /// Optional callback when the user taps Edit to open the composer edit bar.
  final void Function(ChatMessage message)? onRequestEdit;

  /// Optional model name override for the Report dialog.
  final String? reportModelName;

  /// Optional override for showing "Loading model…" next to the waiting orb.
  /// Defaults to `chatProvider.isModelLoading`.
  final bool? isModelLoading;

  const ChatBubble({
    super.key,
    required this.message,
    this.isStreaming = false,
    this.detailedTrace = false,
    this.streamingToolCalls = const [],
    this.onConfirmToolStep,
    this.starSessionId,
    this.onSaveEdit,
    this.onRequestEdit,
    this.reportModelName,
    this.isModelLoading,
  });

  @override
  ConsumerState<ChatBubble> createState() => _ChatBubbleState();
}

class _ChatBubbleState extends ConsumerState<ChatBubble> {
  final GlobalKey _bubbleKey = GlobalKey();
  List<Uint8List>? _decodedImages;

  // Cache for MarkdownStyleSheet to prevent expensive reconstruction on every frame during streaming
  MarkdownStyleSheet? _cachedStyleSheet;
  ThemeData? _cachedTheme;
  double? _cachedFontSize;
  Color? _cachedTextColor;

  @override
  void initState() {
    super.initState();
    _decodeImages();
  }

  MarkdownStyleSheet _getStyleSheet(
    ThemeData theme,
    double fontSize,
    Color textColor,
  ) {
    if (_cachedStyleSheet != null &&
        identical(_cachedTheme, theme) &&
        _cachedFontSize == fontSize &&
        _cachedTextColor == textColor) {
      return _cachedStyleSheet!;
    }

    _cachedTheme = theme;
    _cachedFontSize = fontSize;
    _cachedTextColor = textColor;
    _cachedStyleSheet = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyMedium?.copyWith(
        color: textColor,
        fontSize: fontSize,
        height: 1.5,
      ),
      code: theme.textTheme.bodyMedium?.copyWith(
        backgroundColor: textColor.withValues(alpha: 0.08),
        color: textColor,
        fontSize: fontSize * 0.9,
      ),
      codeblockDecoration: BoxDecoration(
        color: textColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      h1: theme.textTheme.titleLarge?.copyWith(color: textColor),
      h2: theme.textTheme.titleMedium?.copyWith(color: textColor),
      h3: theme.textTheme.titleSmall?.copyWith(color: textColor),
      listBullet: theme.textTheme.bodyMedium?.copyWith(
        color: textColor,
        fontSize: fontSize,
      ),
      blockquoteDecoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: textColor.withValues(alpha: 0.4), width: 3),
        ),
      ),
      blockquote: theme.textTheme.bodyMedium?.copyWith(
        color: textColor.withValues(alpha: 0.8),
        fontSize: fontSize,
        fontStyle: FontStyle.italic,
      ),
    );
    return _cachedStyleSheet!;
  }

  @override
  void didUpdateWidget(ChatBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldImages = oldWidget.message.images;
    final newImages = widget.message.images;
    if (oldImages != newImages && !listEquals(oldImages, newImages)) {
      _decodeImages();
    }
  }

  String _preprocessContent(String content, List<String> skillIds) {
    if (skillIds.isEmpty) return content;
    var result = content;
    final sortedIds = List<String>.from(skillIds)
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final id in sortedIds) {
      final pattern = RegExp(r'\/' + RegExp.escape(id) + r'\b');
      result = result.replaceAll(pattern, '[/$id](skill://$id)');
    }
    return result;
  }

  Future<void> _decodeImages() async {
    if (widget.message.images != null && widget.message.images!.isNotEmpty) {
      final images = await IsolateImageDecoder.decodeImages(
        widget.message.images!,
      );
      if (mounted) {
        setState(() {
          _decodedImages = images;
        });
      }
    } else {
      if (_decodedImages != null) {
        setState(() {
          _decodedImages = null;
        });
      }
    }
  }

  void _showImageViewer(Uint8List bytes) {
    showGlassDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: InteractiveViewer(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  void _showAttachmentViewer(String title, String content) {
    final theme = Theme.of(context);
    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        icon: AppIcon(
          AppIcons.descriptionOutlined,
          color: theme.colorScheme.onSurface,
        ),
        title: Text(title),
        content: SingleChildScrollView(
          child: SelectableText(
            content,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton.tonal(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: content));
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('File content copied'),
                  duration: Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Copy'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (message.content.startsWith('🔧 [TOOL_CALL]')) {
      return _buildToolCard(context, true, message.content, theme, colorScheme);
    }
    if (message.content.startsWith('🔧 [TOOL_RESPONSE]')) {
      return _buildToolCard(
        context,
        false,
        message.content,
        theme,
        colorScheme,
      );
    }

    final isUser = message.role == 'user';

    final appearance = ref.watch(
      appearanceProvider.select(
        (state) => (
          userMsgColor: state.userMsgColor,
          msgOpacity: state.msgOpacity,
          bubbleRadius: state.bubbleRadius,
          fontSize: state.fontSize,
          chatPadding: state.chatPadding,
          bubbleElevation: state.bubbleElevation,
          showAvatars: state.showAvatars,
        ),
      ),
    );

    final scheme = Theme.of(context).colorScheme;
    final userBubbleColor =
        resolveBubbleColor(appearance.userMsgColor, scheme.primaryContainer)
            .withValues(alpha: appearance.msgOpacity);
    final fontSize = appearance.fontSize;
    final bubblePad = EdgeInsets.symmetric(
      horizontal: appearance.chatPadding,
      vertical: appearance.chatPadding * 0.72,
    );
    final bubbleRadius = BorderRadius.circular(appearance.bubbleRadius);
    final textColor =
        isUser ? readableOn(userBubbleColor, scheme) : scheme.onSurface;

    final storage = ref.watch(storageServiceProvider);
    final hasThinking =
        message.thinkingContent != null && message.thinkingContent!.isNotEmpty;
    final toolCalls = widget.streamingToolCalls.isNotEmpty
        ? widget.streamingToolCalls
        : message.decodedToolCalls;
    final hasToolCalls = toolCalls.isNotEmpty;

    // Show loading indicator only when content, thinking, and tool calls are all empty.
    if (!isUser && message.content.isEmpty && !hasThinking && !hasToolCalls) {
      final isSearchingWeb =
          ref.watch(chatProvider.select((s) => s.isSearchingWeb));
      final bool loadingModel = widget.isModelLoading ??
          ref.watch(chatProvider.select((s) => s.isModelLoading));

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: Align(
          alignment: Alignment.centerLeft,
          child: isSearchingWeb
              ? ThinkingHeadline(
                  title: 'Searching the web',
                  orbState: AgentOrbState.searching,
                  fontSize: fontSize,
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AgentOrb(
                      state: AgentOrbState.waiting,
                      size: ThinkingHeadline.orbSize,
                    ),
                    if (loadingModel) ...[
                      const SizedBox(width: 10),
                      Text(
                        'Loading model…',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: fontSize * 0.92,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      );
    }

    return ValueListenableBuilder(
      valueListenable: storage.starredMessagesListenable,
      builder: (context, _, __) {
        final isStarred = storage.isMessageStarred(message);

        // ── USER MESSAGE: Clean right-aligned tonal pill ──
        if (isUser) {
          final isEdited = message.isEdited == true;
          return Padding(
            padding: const EdgeInsets.fromLTRB(48, 6, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Semantics(
                    container: true,
                    hint: 'Tap for quick actions',
                    child: GestureDetector(
                      onTap: () => _showUserFocusOverlay(
                        context,
                        isStarred,
                        userBubbleColor,
                        textColor,
                      ),
                      child: Container(
                        key: _bubbleKey,
                        padding: bubblePad,
                        decoration: BoxDecoration(
                          color: userBubbleColor,
                          borderRadius: bubbleRadius,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_decodedImages != null &&
                                _decodedImages!.isNotEmpty)
                              ..._decodedImages!.map(
                                (bytes) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      onTap: () => _showImageViewer(bytes),
                                      child: Image.memory(
                                        bytes,
                                        height: 150,
                                        fit: BoxFit.cover,
                                        cacheHeight: 450,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Builder(
                              builder: (context) {
                                final skillIds = storage
                                    .getSkills()
                                    .map((s) => s.id)
                                    .toList();
                                final processed = _preprocessContent(
                                    message.content, skillIds);
                                if (processed != message.content) {
                                  return MarkdownBody(
                                    data: processed,
                                    onTapLink: (text, href, title) {
                                      if (href != null &&
                                          href.startsWith('skill://')) {
                                        final skillId =
                                            href.replaceFirst('skill://', '');
                                        context.push(
                                          '/settings/skills/details/$skillId',
                                        );
                                      }
                                    },
                                    styleSheet: _getStyleSheet(
                                      theme,
                                      fontSize,
                                      textColor,
                                    ),
                                  );
                                }
                                return Text(
                                  message.content,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: textColor,
                                    fontSize: fontSize,
                                    height: 1.45,
                                  ),
                                );
                              },
                            ),
                            if (message.attachments != null &&
                                message.attachments!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children:
                                      message.attachments!.map((attachment) {
                                    return ActionChip(
                                      avatar: Icon(
                                        LucideIcons.fileText,
                                        size: 14,
                                        color: textColor.withValues(alpha: 0.8),
                                      ),
                                      label: Text(
                                        attachment.name,
                                        style: TextStyle(
                                          color: textColor,
                                          fontSize: fontSize * 0.82,
                                        ),
                                      ),
                                      onPressed: () => _showAttachmentViewer(
                                        attachment.name,
                                        attachment.content,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (isStarred || isEdited)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, right: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isStarred) ...[
                          Icon(
                            Icons.star_rounded,
                            size: 12,
                            color: scheme.tertiary,
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (isEdited)
                          Text(
                            'Edited',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant.withValues(
                                alpha: 0.72,
                              ),
                              fontSize: 10.5,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }

        // ── ASSISTANT MESSAGE: Open, bubble-less editorial layout ──
        final citations = message.decodedCitations;
        final rawBody = message.content;

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Semantics(
            container: true,
            child: Container(
              key: _bubbleKey,
              width: double.infinity,
              color: Colors.transparent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Optional author orb (Settings › Appearance & Themes).
                  // Off by default; when enabled, always matches the active
                  // persona's orb shown in the chat app bar.
                  if (appearance.showAvatars)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Builder(
                        builder: (context) {
                          final personaId = ref.watch(
                                chatProvider.select((s) => s.activePersonaId),
                              ) ??
                              'general_assistant';

                          Widget buildOrb() {
                            String? resolvedSeed;
                            final persona = storage
                                .getPersonas()
                                .where((p) => p.id == personaId)
                                .firstOrNull;
                            if (persona != null) {
                              resolvedSeed = const AvatarIdentityService()
                                  .ensureSeed(persona)
                                  .avatarSeed;
                            } else if (PixelOrbSeedGenerator.isValidSeed(
                              message.avatarSeed,
                            )) {
                              resolvedSeed = message.avatarSeed;
                            }
                            return PixelOrbAvatar(
                              seed: resolvedSeed,
                              fallbackKey: personaId,
                              size: 24,
                              ringWidth: 0,
                              pulseOnTap: false,
                              motion: !widget.isStreaming
                                  ? PixelOrbMotion.staticFrame
                                  : (message.content.isEmpty
                                      ? PixelOrbMotion.thinking
                                      : PixelOrbMotion.streaming),
                            );
                          }

                          try {
                            return ValueListenableBuilder(
                              valueListenable: storage.personaBoxListenable,
                              builder: (_, __, ___) => buildOrb(),
                            );
                          } catch (_) {
                            return buildOrb();
                          }
                        },
                      ),
                    ),
                  if (hasToolCalls)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ToolCallsTimeline(
                              records: toolCalls,
                              thinking: message.thinkingContent ?? '',
                              live:
                                  widget.isStreaming && message.content.isEmpty,
                              onConfirmStep: widget.onConfirmToolStep,
                              onOpenUrl: (uri) async {
                                try {
                                  await ref
                                      .read(externalNavigationServiceProvider)
                                      .openHttpUrl(
                                        uri,
                                        trigger: 'tool_source',
                                      );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(error.toString())),
                                  );
                                }
                              },
                            ),
                          ),
                          if (citations.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.bookOpen,
                                    size: 13,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${citations.length} ${citations.length == 1 ? 'source' : 'sources'}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else if (hasThinking || citations.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasThinking)
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: AnimatedSwitcher(
                                  duration: const Duration(
                                    milliseconds: 260,
                                  ),
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.topLeft,
                                    children: [
                                      ...previous,
                                      if (current != null) current,
                                    ],
                                  ),
                                  child: widget.detailedTrace
                                      ? ActivityTrace(
                                          key: const ValueKey('rail'),
                                          nodes: [
                                            ThoughtNode(
                                              message.thinkingContent!,
                                            ),
                                          ],
                                          live: widget.isStreaming &&
                                              message.content.isEmpty,
                                        )
                                      : widget.isStreaming &&
                                              message.content.isEmpty
                                          ? LiveThinking(
                                              key: const ValueKey('live'),
                                              thinking:
                                                  message.thinkingContent!,
                                              fontSize: fontSize,
                                            )
                                          : ShowThinkingButton(
                                              key: const ValueKey('settled'),
                                              thinking:
                                                  message.thinkingContent!,
                                              fontSize: fontSize,
                                            ),
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          if (citations.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.bookOpen,
                                    size: 13,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${citations.length} ${citations.length == 1 ? 'source' : 'sources'}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (!widget.isStreaming &&
                      hasThinking &&
                      message.content.trim().isEmpty)
                    _NoAnswerNote(color: textColor, fontSize: fontSize),
                  if (rawBody.isNotEmpty)
                    Builder(
                      builder: (context) {
                        final skillIds =
                            storage.getSkills().map((s) => s.id).toList();
                        final processed = _preprocessContent(rawBody, skillIds);
                        return MarkdownBody(
                          data: processed,
                          // ignore: deprecated_member_use
                          imageBuilder: MarkdownHandlers.imageBuilder,
                          onTapLink: (text, href, title) async {
                            if (href != null) {
                              if (href.startsWith('skill://')) {
                                final skillId =
                                    href.replaceFirst('skill://', '');
                                context.push(
                                  '/settings/skills/details/$skillId',
                                );
                                return;
                              }
                              final uri = Uri.tryParse(href);
                              if (uri != null &&
                                  UrlValidator.isSecureUrl(uri)) {
                                try {
                                  await ref
                                      .read(externalNavigationServiceProvider)
                                      .openHttpUrl(
                                        uri,
                                        trigger: 'chat_message_link',
                                      );
                                } catch (error) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(error.toString())),
                                  );
                                }
                              }
                            }
                          },
                          styleSheet: _getStyleSheet(
                            theme,
                            fontSize,
                            textColor,
                          ),
                        );
                      },
                    ),
                  if (citations.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: CitationChips(
                        citations: citations,
                        textColor: textColor,
                        fontSize: fontSize,
                      ),
                    ),
                  if (!widget.isStreaming && message.content.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        children: [
                          _AssistantInlineAction(
                            icon: LucideIcons.copy,
                            tooltip: 'Copy',
                            color: textColor,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Clipboard.setData(
                                ClipboardData(text: message.content),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Copied to clipboard'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                          _AssistantInlineAction(
                            icon: LucideIcons.volume2,
                            tooltip: 'Read aloud',
                            color: textColor,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              ref.read(ttsProvider.notifier).speak(
                                    message.content,
                                    '${message.timestamp.millisecondsSinceEpoch}',
                                  );
                            },
                          ),
                          const SizedBox(width: 4),
                          _AssistantInlineAction(
                            icon: LucideIcons.share2,
                            tooltip: 'Share',
                            color: textColor,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              SharePlus.instance.share(
                                ShareParams(text: message.content),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                          _AssistantInlineAction(
                            icon: LucideIcons.flag,
                            tooltip: 'Report response',
                            color: textColor,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              showReportResponseDialog(
                                context,
                                ref,
                                response: message.content,
                                modelName: widget.reportModelName ??
                                    ref.read(chatProvider).selectedModel,
                              );
                            },
                          ),
                          Container(
                            width: 1,
                            height: 14,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            color: textColor.withValues(alpha: 0.16),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () async {
                              HapticFeedback.selectionClick();
                              final chatId = widget.starSessionId ??
                                  ref.read(chatProvider).currentSessionId;
                              if (chatId != null) {
                                await storage.toggleStarMessage(
                                  chatId,
                                  message,
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isStarred
                                        ? Icons.star_rounded
                                        : LucideIcons.star,
                                    size: 15,
                                    color: isStarred
                                        ? scheme.tertiary
                                        : textColor.withValues(alpha: 0.55),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    isStarred ? 'Saved' : 'Save',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: textColor.withValues(alpha: 0.58),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (message.tokensPerSecond != null &&
                              message.tokensPerSecond! > 0) ...[
                            const Spacer(),
                            Text(
                              '${message.tokensPerSecond!.toStringAsFixed(1)} tok/s',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: textColor.withValues(alpha: 0.52),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showUserFocusOverlay(
    BuildContext context,
    bool isStarred,
    Color bubbleColor,
    Color textColor,
  ) {
    final renderObj = _bubbleKey.currentContext?.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) return;
    final size = renderObj.size;
    final offset = renderObj.localToGlobal(Offset.zero);
    final storage = ref.read(storageServiceProvider);
    final chatId =
        widget.starSessionId ?? ref.read(chatProvider).currentSessionId;

    HapticFeedback.selectionClick();
    UserMessageFocusOverlay.show(
      context: context,
      sourceRect: offset & size,
      messageText: widget.message.content,
      formattedTime: TimestampFormatter.format(widget.message.timestamp),
      bubbleColor: bubbleColor,
      bubbleTextColor: textColor,
      isStarred: isStarred,
      isEdited: widget.message.isEdited == true,
      onToggleStar: (_) async {
        if (chatId != null) {
          await storage.toggleStarMessage(chatId, widget.message);
        }
      },
      onCopy: () {
        Clipboard.setData(ClipboardData(text: widget.message.content));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Copied to clipboard'),
              duration: Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      onSaveEdit: (newContent) {
        if (widget.onSaveEdit != null) {
          widget.onSaveEdit!(widget.message, newContent);
        } else {
          ref.read(chatProvider.notifier).editMessage(
                widget.message,
                newContent,
              );
        }
      },
      onRequestEdit: () {
        if (widget.onRequestEdit != null) {
          widget.onRequestEdit!(widget.message);
        } else {
          ref
              .read(editingMessageProvider.notifier)
              .setEditingMessage(widget.message);
        }
      },
    );
  }

  Widget _buildToolCard(
    BuildContext context,
    bool isCall,
    String content,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final title = isCall ? 'NATIVE TOOL INVOCATION' : 'TOOL RESPONSE RETURN';
    final icon = isCall
        ? Icons.construction_rounded
        : Icons.check_circle_outline_rounded;
    final accentColor = isCall ? colorScheme.tertiary : colorScheme.primary;
    final containerColor = isCall
        ? colorScheme.tertiaryContainer.withValues(alpha: 0.15)
        : colorScheme.primaryContainer.withValues(alpha: 0.15);

    // Parse the details
    final detail = content.replaceFirst(
      isCall ? '🔧 [TOOL_CALL] ' : '🔧 [TOOL_RESPONSE] ',
      '',
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          decoration: BoxDecoration(
            color: containerColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.3),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  color: accentColor.withValues(alpha: 0.08),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: accentColor),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                          letterSpacing: 0.8,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AssistantInlineAction extends StatelessWidget {
  const _AssistantInlineAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: 16,
            color: color.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}

/// Shown when a reply ended while the model was still thinking, so the person
/// knows why there is no answer instead of seeing nothing.
class _NoAnswerNote extends StatelessWidget {
  const _NoAnswerNote({required this.color, required this.fontSize});

  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'The model used its whole reply on thinking, so it did not get '
              'to an answer. Try asking again, or ask a shorter question.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: fontSize * 0.9,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
