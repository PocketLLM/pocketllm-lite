import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Displays an anchored frosted-glass focus menu over a tapped user chat bubble.
///
/// The background blurs smoothly while keeping the user's bubble crisp at its
/// original screen rectangle, revealing the formatted timestamp above and a
/// glass action pill (`Edit`, `Star` / `Unstar`, `Copy`) below.
class UserMessageFocusOverlay {
  UserMessageFocusOverlay._();

  static Future<void> show({
    required BuildContext context,
    required Offset bubblePosition,
    required Size bubbleSize,
    required String content,
    required String formattedTimestamp,
    required Color bubbleColor,
    required Color textColor,
    required bool isStarred,
    required VoidCallback onToggleStar,
    required VoidCallback onCopy,
    ValueChanged<String>? onEditSubmitted,
  }) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (routeContext, animation, secondaryAnimation) {
          return _UserMessageFocusPage(
            animation: animation,
            bubblePosition: bubblePosition,
            bubbleSize: bubbleSize,
            content: content,
            formattedTimestamp: formattedTimestamp,
            bubbleColor: bubbleColor,
            textColor: textColor,
            isStarred: isStarred,
            onToggleStar: onToggleStar,
            onCopy: onCopy,
            onEditSubmitted: onEditSubmitted,
          );
        },
      ),
    );
  }
}

class _UserMessageFocusPage extends StatefulWidget {
  const _UserMessageFocusPage({
    required this.animation,
    required this.bubblePosition,
    required this.bubbleSize,
    required this.content,
    required this.formattedTimestamp,
    required this.bubbleColor,
    required this.textColor,
    required this.isStarred,
    required this.onToggleStar,
    required this.onCopy,
    this.onEditSubmitted,
  });

  final Animation<double> animation;
  final Offset bubblePosition;
  final Size bubbleSize;
  final String content;
  final String formattedTimestamp;
  final Color bubbleColor;
  final Color textColor;
  final bool isStarred;
  final VoidCallback onToggleStar;
  final VoidCallback onCopy;
  final ValueChanged<String>? onEditSubmitted;

  @override
  State<_UserMessageFocusPage> createState() => _UserMessageFocusPageState();
}

class _UserMessageFocusPageState extends State<_UserMessageFocusPage> {
  bool _isEditing = false;
  late bool _starred;
  late final TextEditingController _editController;
  final FocusNode _editFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _starred = widget.isStarred;
    _editController = TextEditingController(text: widget.content);
  }

  @override
  void dispose() {
    _editController.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  void _startEditing() {
    HapticFeedback.selectionClick();
    setState(() => _isEditing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _editFocus.requestFocus();
    });
  }

  void _submitEdit() {
    final trimmed = _editController.text.trim();
    Navigator.of(context).pop();
    if (trimmed.isNotEmpty && trimmed != widget.content.trim()) {
      widget.onEditSubmitted?.call(trimmed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mq = MediaQuery.of(context);
    final screenWidth = mq.size.width;
    final screenHeight = mq.size.height;
    final bottomInset = mq.viewInsets.bottom;

    final maxBubbleWidth = (screenWidth - 40).clamp(200.0, 560.0);
    final rightInset =
        (screenWidth - (widget.bubblePosition.dx + widget.bubbleSize.width))
            .clamp(16.0, 64.0);

    // Clamp vertical anchor so bubble + pill stay safely visible above keyboard
    final usableHeight = screenHeight - bottomInset - mq.padding.bottom;
    final estimatedBlockHeight = widget.bubbleSize.height + 116.0;
    final topAnchor = _isEditing
        ? (mq.padding.top + 88.0)
        : widget.bubblePosition.dy.clamp(
            mq.padding.top + 48.0,
            (usableHeight - estimatedBlockHeight).clamp(
              mq.padding.top + 48.0,
              screenHeight,
            ),
          );

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: AnimatedBuilder(
        animation: widget.animation,
        builder: (context, child) {
          final curve = CurvedAnimation(
            parent: widget.animation,
            curve: Curves.easeOutCubic,
          ).value;
          final sigma = 14.0 * curve;

          return Stack(
            children: [
              // Dismissible blurred scrim
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: ColoredBox(
                      color: colors.scrim.withValues(alpha: 0.34 * curve),
                    ),
                  ),
                ),
              ),

              // Focused message + timestamp + glass action pill
              Positioned(
                top: topAnchor,
                right: rightInset,
                left: 20,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Transform.scale(
                    scale: 0.96 + (0.04 * curve),
                    alignment: Alignment.centerRight,
                    child: Opacity(
                      opacity: curve.clamp(0.0, 1.0),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Timestamp badge
                            Container(
                              margin:
                                  const EdgeInsets.only(bottom: 8, right: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHigh
                                    .withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: colors.outlineVariant
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                widget.formattedTimestamp,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),

                            // Bubble (static preview OR inline edit)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: widget.bubbleColor,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.shadow.withValues(alpha: 0.2),
                                    blurRadius: 20,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: _isEditing
                                  ? TextField(
                                      controller: _editController,
                                      focusNode: _editFocus,
                                      maxLines: 6,
                                      minLines: 1,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(color: widget.textColor),
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      textInputAction: TextInputAction.send,
                                      onSubmitted: (_) => _submitEdit(),
                                    )
                                  : Text(
                                      widget.content,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(color: widget.textColor),
                                    ),
                            ),

                            const SizedBox(height: 12),

                            // Glass Action Pill
                            ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(
                                  sigmaX: 18,
                                  sigmaY: 18,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surfaceContainerHigh
                                        .withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: colors.outlineVariant
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: _isEditing
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TextButton(
                                              onPressed: () {
                                                setState(
                                                  () => _isEditing = false,
                                                );
                                              },
                                              child: const Text('Cancel'),
                                            ),
                                            const SizedBox(width: 4),
                                            FilledButton.icon(
                                              onPressed: _submitEdit,
                                              icon: const Icon(
                                                LucideIcons.check,
                                                size: 15,
                                              ),
                                              label: const Text('Save & Send'),
                                            ),
                                          ],
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.onEditSubmitted != null)
                                              _FocusActionChip(
                                                icon: LucideIcons.pencil,
                                                label: 'Edit',
                                                onTap: _startEditing,
                                              ),
                                            _FocusActionChip(
                                              icon: LucideIcons.star,
                                              label:
                                                  _starred ? 'Unstar' : 'Star',
                                              isActive: _starred,
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                setState(
                                                  () => _starred = !_starred,
                                                );
                                                widget.onToggleStar();
                                                Navigator.of(context).pop();
                                              },
                                            ),
                                            _FocusActionChip(
                                              icon: LucideIcons.copy,
                                              label: 'Copy',
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                widget.onCopy();
                                                Navigator.of(context).pop();
                                              },
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FocusActionChip extends StatelessWidget {
  const _FocusActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg = isActive ? colors.primary : colors.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
