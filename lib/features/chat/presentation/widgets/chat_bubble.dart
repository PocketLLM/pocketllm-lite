import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../core/widgets/liquid_glass_chat/user_message_focus_overlay.dart';
import 'citation_chips.dart';
import 'rag_citation_evidence.dart';
import '../../../../design_system/design_system.dart';
import 'dart:ui';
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
import '../providers/draft_message_provider.dart';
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

  const ChatBubble({
    super.key,
    required this.message,
    this.isStreaming = false,
    this.detailedTrace = false,
    this.streamingToolCalls = const [],
    this.onConfirmToolStep,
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

  String _preprocessCitationContent(
    String content,
    List<Map<String, dynamic>> citations,
  ) {
    var result = content;
    for (var index = 0; index < citations.length; index++) {
      final label = citations[index]['label'] as String?;
      if (label == null || label.isEmpty) continue;
      result = result.replaceAll(
        label,
        '[Source ${index + 1}](citation://$index)',
      );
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
    showDialog(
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: AppIcon(
          AppIcons.descriptionOutlined,
          color: theme.colorScheme.primary,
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
          aiMsgColor: state.aiMsgColor,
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
              : const SizedBox(
                  height: 30,
                  child: Center(
                    child: AgentOrb(
                      state: AgentOrbState.waiting,
                      size: ThinkingHeadline.orbSize,
                    ),
                  ),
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
                    hint:
                        'Tap for quick actions, double tap and hold for options',
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      _showFocusedMenu(context, true, isStarred);
                    },
                    child: GestureDetector(
                      onTap: () => _showUserFocusOverlay(
                        context,
                        isStarred,
                        userBubbleColor,
                        textColor,
                      ),
                      onLongPress: () {
                        HapticFeedback.mediumImpact();
                        _showFocusedMenu(context, true, isStarred);
                      },
                      child: Container(
                        key: _bubbleKey,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: userBubbleColor,
                          borderRadius: BorderRadius.circular(22),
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
            hint: 'Double tap and hold for options',
            onLongPress: () {
              HapticFeedback.mediumImpact();
              _showFocusedMenu(context, false, isStarred);
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onLongPress: () {
                HapticFeedback.mediumImpact();
                _showFocusedMenu(context, false, isStarred);
              },
              child: Container(
                key: _bubbleKey,
                width: double.infinity,
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Optional author orb (Settings › Customization). It
                    // reflects what the model is doing while it writes.
                    if (appearance.showAvatars)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PixelOrbAvatar(
                          seed: message.avatarSeed,
                          fallbackKey: 'assistant',
                          size: 24,
                          ringWidth: 0,
                          pulseOnTap: false,
                          motion: !widget.isStreaming
                              ? PixelOrbMotion.staticFrame
                              : (message.content.isEmpty
                                  ? PixelOrbMotion.thinking
                                  : PixelOrbMotion.streaming),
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
                                live: widget.isStreaming &&
                                    message.content.isEmpty,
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
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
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
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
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
                          final ragCitations =
                              message.ragCitations ?? const [];
                          final processed = _preprocessCitationContent(
                            _preprocessContent(rawBody, skillIds),
                            ragCitations,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              MarkdownBody(
                                data: processed,
                                // ignore: deprecated_member_use
                                imageBuilder: MarkdownHandlers.imageBuilder,
                                onTapLink: (text, href, title) async {
                                  if (href != null) {
                                    if (href.startsWith('citation://')) {
                                      final index = int.tryParse(
                                        href.replaceFirst('citation://', ''),
                                      );
                                      if (index != null &&
                                          index >= 0 &&
                                          index < ragCitations.length) {
                                        RagCitationPreview.show(
                                          context,
                                          ragCitations[index],
                                        );
                                      }
                                      return;
                                    }
                                    if (href.startsWith('skill://')) {
                                      final skillId = href.replaceFirst(
                                        'skill://',
                                        '',
                                      );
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
                                            .read(
                                              externalNavigationServiceProvider,
                                            )
                                            .openHttpUrl(
                                              uri,
                                              trigger: 'chat_message_link',
                                            );
                                      } catch (error) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(error.toString()),
                                          ),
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
                              ),
                              RagCitationEvidence(
                                citations: ragCitations,
                                hasRetrievedSources:
                                    message.hasRetrievedSources,
                              ),
                            ],
                          );
                        },
                      ),
                    if (citations.isNotEmpty &&
                        message.hasRetrievedSources == null)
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
                                  modelName:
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
                                final chatId =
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
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color:
                                            textColor.withValues(alpha: 0.58),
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
    if (renderObj is! RenderBox || !renderObj.hasSize) {
      _showFocusedMenu(context, true, isStarred);
      return;
    }
    final size = renderObj.size;
    final offset = renderObj.localToGlobal(Offset.zero);
    final storage = ref.read(storageServiceProvider);
    final chatId = ref.read(chatProvider).currentSessionId;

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
        ref.read(chatProvider.notifier).editMessage(widget.message, newContent);
      },
    );
  }

  void _showFocusedMenu(BuildContext context, bool isUser, bool isStarred) {
    final RenderBox renderBox =
        _bubbleKey.currentContext!.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.2),
        pageBuilder: (context, _, __) => _FocusedMenuOverlay(
          message: widget.message,
          bubbleSize: size,
          bubbleOffset: offset,
          isUser: isUser,
          isStarred: isStarred,
          onToggleStar: () async {
            final storage = ref.read(storageServiceProvider);
            final chatId = ref.read(chatProvider).currentSessionId;
            if (chatId != null) {
              await storage.toggleStarMessage(chatId, widget.message);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isStarred ? 'Message unstarred' : 'Message starred',
                    ),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          },
          onDelete: () {
            ref.read(chatProvider.notifier).deleteMessage(widget.message);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Message deleted'),
                duration: Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          child: widget,
        ),
        transitionsBuilder: (context, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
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

class _FocusedMenuOverlay extends ConsumerWidget {
  final Widget child;
  final ChatMessage message;
  final Size bubbleSize;
  final Offset bubbleOffset;
  final bool isUser;
  final bool isStarred;
  final VoidCallback onToggleStar;
  final VoidCallback onDelete;

  const _FocusedMenuOverlay({
    required this.child,
    required this.message,
    required this.bubbleSize,
    required this.bubbleOffset,
    required this.isUser,
    required this.isStarred,
    required this.onToggleStar,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appearance = ref.read(appearanceProvider);

    final bubbleColor = (isUser
            ? resolveBubbleColor(
                appearance.userMsgColor,
                colorScheme.primaryContainer,
              )
            : resolveBubbleColor(
                appearance.aiMsgColor,
                colorScheme.surfaceContainerHigh,
              ))
        .withValues(alpha: appearance.msgOpacity);
    final radius = appearance.bubbleRadius;
    final fontSize = appearance.fontSize;
    final padding = appearance.chatPadding;
    final textColor = readableOn(bubbleColor, colorScheme);

    final screenHeight = MediaQuery.of(context).size.height;
    final showAbove = bubbleOffset.dy > screenHeight * 0.6;
    final speakingId = ref.watch(ttsProvider);
    final isSpeaking = speakingId == message.timestamp.toIso8601String();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 1. Blur Backdrop
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                color: colorScheme.scrim.withValues(alpha: 0.35),
              ),
            ),
          ),

          // 2. Dismiss logic
          Positioned.fill(
            child: Semantics(
              label: 'Dismiss menu',
              button: true,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(color: Colors.transparent),
              ),
            ),
          ),

          // 3. Highlighted Bubble
          Positioned(
            top: bubbleOffset.dy,
            left: bubbleOffset.dx,
            width: bubbleSize.width,
            child: Material(
              color: Colors.transparent,
              elevation: 12,
              shadowColor: colorScheme.shadow.withValues(alpha: 0.5),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(radius),
                topRight: Radius.circular(radius),
                bottomLeft: Radius.circular(isUser ? radius : 4),
                bottomRight: Radius.circular(isUser ? 4 : radius),
              ),
              child: Container(
                padding: EdgeInsets.all(padding),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(radius),
                    topRight: Radius.circular(radius),
                    bottomLeft: Radius.circular(isUser ? radius : 4),
                    bottomRight: Radius.circular(isUser ? 4 : radius),
                  ),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (message.images != null)
                      ...message.images!.map(
                        (str) => const SizedBox(
                          height: 100,
                          child: Center(
                            child: AppIcon(AppIcons.image, color: Colors.white),
                          ),
                        ),
                      ),

                    if (message.thinkingContent != null &&
                        message.thinkingContent!.isNotEmpty) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12.0),
                        padding: const EdgeInsets.all(12.0),
                        decoration: BoxDecoration(
                          color: textColor.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: textColor.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AppIcon(
                                  AppIcons.psychologyOutlined,
                                  size: 18,
                                  color: textColor.withValues(alpha: 0.7),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Thinking Process',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: textColor.withValues(alpha: 0.7),
                                    fontWeight: FontWeight.bold,
                                    fontSize: fontSize * 0.9,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              message.thinkingContent!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: textColor.withValues(alpha: 0.6),
                                fontSize: fontSize * 0.85,
                                fontStyle: FontStyle.italic,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (isUser)
                      Text(
                        message.content,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: textColor,
                          fontSize: fontSize,
                        ),
                      )
                    else
                      MarkdownBody(
                        data: message.content,
                        // ignore: deprecated_member_use
                        imageBuilder: MarkdownHandlers.imageBuilder,
                        onTapLink: (text, href, title) async {
                          if (href != null) {
                            final uri = Uri.tryParse(href);
                            if (uri != null && UrlValidator.isSecureUrl(uri)) {
                              try {
                                await ref
                                    .read(externalNavigationServiceProvider)
                                    .openHttpUrl(
                                      uri,
                                      trigger: 'focused_chat_message_link',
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
                        styleSheet:
                            MarkdownStyleSheet.fromTheme(theme).copyWith(
                          p: theme.textTheme.bodyMedium?.copyWith(
                            color: textColor,
                            fontSize: fontSize,
                          ),
                          code: theme.textTheme.bodyMedium?.copyWith(
                            backgroundColor: textColor.withValues(
                              alpha: 0.08,
                            ),
                            fontSize: fontSize * 0.9,
                          ),
                        ),
                      ),
                    // Timestamp display in overlay
                    Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        TimestampFormatter.format(message.timestamp),
                        style: TextStyle(
                          color: textColor.withValues(alpha: 0.6),
                          fontSize: fontSize * 0.7,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. M3 Action Bar
          Positioned(
            top: showAbove
                ? bubbleOffset.dy - 70
                : bubbleOffset.dy + bubbleSize.height + 12,
            left: isUser ? null : bubbleOffset.dx,
            right: isUser
                ? MediaQuery.of(context).size.width -
                    (bubbleOffset.dx + bubbleSize.width)
                : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildActionChip(
                    context,
                    isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
                    isStarred ? 'Unstar' : 'Star',
                    () {
                      onToggleStar();
                      Navigator.pop(context);
                    },
                    iconColor: isStarred
                        ? Theme.of(context).colorScheme.tertiary
                        : colorScheme.onSurface,
                  ),
                  _buildActionChip(
                    context,
                    isSpeaking
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    isSpeaking ? 'Stop' : 'Speak',
                    () {
                      ref.read(ttsProvider.notifier).speak(
                            message.content,
                            message.timestamp.toIso8601String(),
                          );
                      Navigator.pop(context);
                    },
                    iconColor:
                        isSpeaking ? colorScheme.error : colorScheme.onSurface,
                  ),
                  _buildActionChip(context, Icons.copy_rounded, 'Copy', () {
                    Clipboard.setData(ClipboardData(text: message.content));
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Message copied to clipboard'),
                        duration: Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }),
                  _buildActionChip(context, Icons.share_rounded, 'Share', () {
                    SharePlus.instance.share(
                      ShareParams(text: message.content),
                    );
                    Navigator.pop(context);
                  }),
                  if (isUser)
                    _buildActionChip(context, Icons.edit_rounded, 'Edit', () {
                      ref
                          .read(draftMessageProvider.notifier)
                          .update((state) => message.content);
                      ref
                          .read(editingMessageProvider.notifier)
                          .setEditingMessage(message);
                      Navigator.pop(context);
                    })
                  else
                    _buildActionChip(
                      context,
                      Icons.refresh_rounded,
                      'Redo',
                      () {
                        ref
                            .read(chatProvider.notifier)
                            .regenerateMessage(message);
                        Navigator.pop(context);
                      },
                    ),
                  if (!isUser)
                    _buildActionChip(
                      context,
                      Icons.flag_outlined,
                      'Report response',
                      () {
                        final chat = ref.read(chatProvider);
                        final index = chat.messages.indexOf(message);
                        String? prompt;
                        for (var i = index - 1; i >= 0; i--) {
                          if (chat.messages[i].role == 'user') {
                            prompt = chat.messages[i].content;
                            break;
                          }
                        }
                        final navigator = Navigator.of(context);
                        navigator.pop();
                        showReportResponseDialog(
                          navigator.context,
                          ref,
                          response: message.content,
                          modelName: chat.selectedModel,
                          prompt: prompt,
                        );
                      },
                    ),
                  _buildActionChip(
                    context,
                    Icons.delete_outline_rounded,
                    'Delete',
                    () {
                      _confirmDelete(context);
                    },
                    iconColor: colorScheme.error,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionChip(
    BuildContext context,
    IconData icon,
    String tooltip,
    VoidCallback onTap, {
    Color? iconColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = iconColor ?? colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        label: tooltip,
        button: true,
        child: Tooltip(
          message: tooltip,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onTap();
              },
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(icon, color: color, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: AppIcon(
          AppIcons.deleteOutlineRounded,
          color: Theme.of(context).colorScheme.error,
        ),
        title: const Text('Delete Message?'),
        content: const Text(
          'This message will be permanently removed from the chat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              onDelete();
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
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
