import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays a blurred backdrop focusing on a user-sent message bubble with
/// timestamp + frosted glass Star, Copy, and inline Edit actions beneath it.
class UserMessageFocusOverlay {
  UserMessageFocusOverlay._();

  static Future<void> show({
    required BuildContext context,
    required Rect sourceRect,
    required String messageText,
    required String formattedTime,
    required bool isStarred,
    bool isEdited = false,
    Color? bubbleColor,
    Gradient? bubbleGradient,
    Color? bubbleTextColor,
    required ValueChanged<bool> onToggleStar,
    required VoidCallback onCopy,
    required ValueChanged<String> onSaveEdit,
    VoidCallback? onRequestEdit,
  }) {
    HapticFeedback.selectionClick();
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 190),
        pageBuilder: (routeCtx, animation, secondaryAnimation) {
          return _UserMessageFocusPage(
            animation: animation,
            sourceRect: sourceRect,
            initialText: messageText,
            formattedTime: formattedTime,
            initialStarred: isStarred,
            isEdited: isEdited,
            bubbleColor: bubbleColor,
            bubbleGradient: bubbleGradient,
            bubbleTextColor: bubbleTextColor,
            onToggleStar: onToggleStar,
            onCopy: onCopy,
            onSaveEdit: onSaveEdit,
            onRequestEdit: onRequestEdit,
          );
        },
      ),
    );
  }
}

class _UserMessageFocusPage extends StatefulWidget {
  const _UserMessageFocusPage({
    required this.animation,
    required this.sourceRect,
    required this.initialText,
    required this.formattedTime,
    required this.initialStarred,
    required this.isEdited,
    required this.bubbleColor,
    required this.bubbleGradient,
    required this.bubbleTextColor,
    required this.onToggleStar,
    required this.onCopy,
    required this.onSaveEdit,
    this.onRequestEdit,
  });

  final Animation<double> animation;
  final Rect sourceRect;
  final String initialText;
  final String formattedTime;
  final bool initialStarred;
  final bool isEdited;
  final Color? bubbleColor;
  final Gradient? bubbleGradient;
  final Color? bubbleTextColor;
  final ValueChanged<bool> onToggleStar;
  final VoidCallback onCopy;
  final ValueChanged<String> onSaveEdit;
  final VoidCallback? onRequestEdit;

  @override
  State<_UserMessageFocusPage> createState() => _UserMessageFocusPageState();
}

class _UserMessageFocusPageState extends State<_UserMessageFocusPage> {
  late bool _starred;
  bool _editing = false;
  late final TextEditingController _editController;
  final FocusNode _editFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _starred = widget.initialStarred;
    _editController = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _editController.dispose();
    _editFocus.dispose();
    super.dispose();
  }

  void _enterEditMode() {
    HapticFeedback.selectionClick();
    if (widget.onRequestEdit != null) {
      Navigator.of(context).pop();
      widget.onRequestEdit!();
      return;
    }
    setState(() => _editing = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _editFocus.requestFocus();
      _editController.selection = TextSelection.collapsed(
        offset: _editController.text.length,
      );
    });
  }

  void _submitEdit() {
    final trimmed = _editController.text.trim();
    if (trimmed.isEmpty) return;
    HapticFeedback.lightImpact();
    widget.onSaveEdit(trimmed);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final curve = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final safeTop = mq.padding.top + 64.0;
    final keyboardBottom = mq.viewInsets.bottom;
    final reservedBelow = _editing ? 190.0 : 124.0;
    final maxTop = (mq.size.height -
            keyboardBottom -
            widget.sourceRect.height -
            reservedBelow)
        .clamp(safeTop, mq.size.height - 180.0);
    final stageTop = widget.sourceRect.top.clamp(safeTop, maxTop);

    final scrimColor =
        isDark ? const Color(0x8A07060E) : const Color(0x8CE2E8F5);
    final barGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xD42A273A), Color(0xE0181622)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xE0FFFFFF), Color(0xD6F5F7FF)],
          );
    final barBorder =
        isDark ? const Color(0x24FFFFFF) : const Color(0x1A11101A);
    final strongText =
        isDark ? const Color(0xFFF6F5FB) : const Color(0xFF11101A);
    final timeColor =
        isDark ? const Color(0xC7EBE8F8) : const Color(0xB81E1D2C);
    final sepColor = isDark ? const Color(0x1AFFFFFF) : const Color(0x1A11101A);

    final defaultBubbleGradient = isDark
        ? const LinearGradient(colors: [Color(0xFF4E4274), Color(0xFF5C4C8A)])
        : const LinearGradient(colors: [Color(0xFF634CE0), Color(0xFF765BF0)]);

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: curve,
        builder: (context, _) {
          final t = curve.value;
          final sigma = (12.0 * t).clamp(0.001, 12.0);

          return Stack(
            children: [
              // 1. Tap-to-dismiss Blurred Backdrop
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: Container(
                      color: scrimColor.withValues(alpha: scrimColor.a * t),
                    ),
                  ),
                ),
              ),

              // 2. Elevated Bubble + Timestamp + Star/Copy/Edit Glass Pill
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                top: stageTop,
                left: 20,
                right: 20,
                child: Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: ui.lerpDouble(0.94, 1.0, t)!,
                    alignment: Alignment.topRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!_editing) ...[
                          // Crisp Elevated Bubble
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: mq.size.width * 0.82,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: widget.bubbleGradient == null
                                    ? widget.bubbleColor
                                    : null,
                                gradient: widget.bubbleColor == null
                                    ? (widget.bubbleGradient ??
                                        defaultBubbleGradient)
                                    : null,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  width: 1.0,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x66000000),
                                    blurRadius: 34,
                                    offset: Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Text(
                                widget.initialText,
                                style: TextStyle(
                                  fontSize: 15.2,
                                  height: 1.4,
                                  fontWeight: FontWeight.w400,
                                  color: widget.bubbleTextColor ?? Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),

                          // Timestamp Directly Below Message
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              'Sent · ${widget.formattedTime}${widget.isEdited ? ' · Edited' : ''}',
                              style: TextStyle(
                                fontSize: 11.8,
                                fontWeight: FontWeight.w500,
                                color: timeColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Frosted Liquid Glass Action Pill: Star | Copy | Edit
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: 24,
                                sigmaY: 24,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  gradient: barGradient,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: barBorder,
                                    width: 1.0,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x52000000),
                                      blurRadius: 30,
                                      offset: Offset(0, 12),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _FocusActionButton(
                                      icon: _starred
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      label: _starred ? 'Starred' : 'Star',
                                      color: _starred
                                          ? const Color(0xFFFBBF24)
                                          : strongText,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() => _starred = !_starred);
                                        widget.onToggleStar(_starred);
                                      },
                                    ),
                                    Container(
                                      width: 1,
                                      height: 18,
                                      color: sepColor,
                                    ),
                                    _FocusActionButton(
                                      icon: Icons.copy_rounded,
                                      label: 'Copy',
                                      color: strongText,
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        widget.onCopy();
                                        Navigator.of(context).pop();
                                      },
                                    ),
                                    Container(
                                      width: 1,
                                      height: 18,
                                      color: sepColor,
                                    ),
                                    _FocusActionButton(
                                      icon: Icons.edit_outlined,
                                      label: 'Edit',
                                      color: strongText,
                                      onTap: _enterEditMode,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          // Inline Liquid Glass Editor
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: mq.size.width * 0.88,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(
                                  sigmaX: 26,
                                  sigmaY: 26,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    15,
                                    13,
                                    14,
                                    11,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: barGradient,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(
                                      color: barBorder,
                                      width: 1.0,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x66000000),
                                        blurRadius: 36,
                                        offset: Offset(0, 14),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      TextField(
                                        controller: _editController,
                                        focusNode: _editFocus,
                                        minLines: 1,
                                        maxLines: 5,
                                        style: TextStyle(
                                          fontSize: 15,
                                          height: 1.42,
                                          color: strongText,
                                        ),
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          TextButton(
                                            onPressed: () => setState(
                                                () => _editing = false),
                                            child: Text(
                                              'Cancel',
                                              style: TextStyle(
                                                color: timeColor,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          FilledButton(
                                            onPressed: _submitEdit,
                                            style: FilledButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 8,
                                              ),
                                              shape: const StadiumBorder(),
                                            ),
                                            child: const Text('Save'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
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

class _FocusActionButton extends StatelessWidget {
  const _FocusActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
