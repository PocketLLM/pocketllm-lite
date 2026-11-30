import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum _FocusOverlayMode { actions, renaming, confirmingDelete }

/// Displays a blurred backdrop focusing on a long-pressed sidebar chat item
/// with responsive Liquid Glass actions (Pin/Unpin, Rename [manual or short
/// `AI` title regeneration], and Delete).
class ChatSessionFocusOverlay {
  ChatSessionFocusOverlay._();

  static Future<void> show({
    required BuildContext context,
    required Rect sourceRect,
    required String title,
    required bool isPinned,
    required Future<void> Function() onTogglePin,
    required Future<void> Function(String newTitle) onRename,
    required Future<String> Function() onGenerateAiTitle,
    required Future<void> Function() onDelete,
  }) {
    HapticFeedback.mediumImpact();
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.transparent,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 170),
        pageBuilder: (routeCtx, animation, secondaryAnimation) {
          return _ChatSessionFocusPage(
            animation: animation,
            sourceRect: sourceRect,
            initialTitle: title,
            initialPinned: isPinned,
            onTogglePin: onTogglePin,
            onRename: onRename,
            onGenerateAiTitle: onGenerateAiTitle,
            onDelete: onDelete,
          );
        },
      ),
    );
  }
}

class _ChatSessionFocusPage extends StatefulWidget {
  const _ChatSessionFocusPage({
    required this.animation,
    required this.sourceRect,
    required this.initialTitle,
    required this.initialPinned,
    required this.onTogglePin,
    required this.onRename,
    required this.onGenerateAiTitle,
    required this.onDelete,
  });

  final Animation<double> animation;
  final Rect sourceRect;
  final String initialTitle;
  final bool initialPinned;
  final Future<void> Function() onTogglePin;
  final Future<void> Function(String newTitle) onRename;
  final Future<String> Function() onGenerateAiTitle;
  final Future<void> Function() onDelete;

  @override
  State<_ChatSessionFocusPage> createState() => _ChatSessionFocusPageState();
}

class _ChatSessionFocusPageState extends State<_ChatSessionFocusPage> {
  _FocusOverlayMode _mode = _FocusOverlayMode.actions;
  late bool _isPinned;
  late final TextEditingController _renameController;
  final FocusNode _renameFocus = FocusNode();
  bool _generatingAiTitle = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _isPinned = widget.initialPinned;
    _renameController = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _renameController.dispose();
    _renameFocus.dispose();
    super.dispose();
  }

  void _enterRenameMode() {
    HapticFeedback.selectionClick();
    setState(() => _mode = _FocusOverlayMode.renaming);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _renameFocus.requestFocus();
      _renameController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _renameController.text.length,
      );
    });
  }

  Future<void> _runAiTitle() async {
    if (_generatingAiTitle || _busy) return;
    HapticFeedback.selectionClick();
    setState(() => _generatingAiTitle = true);
    try {
      final generated = await widget.onGenerateAiTitle();
      if (!mounted) return;
      final trimmed = generated.trim();
      if (trimmed.isNotEmpty) {
        _renameController.text = trimmed;
        _renameController.selection = TextSelection.collapsed(
          offset: _renameController.text.length,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _generatingAiTitle = false);
      }
    }
  }

  Future<void> _submitRename() async {
    final trimmed = _renameController.text.trim();
    if (trimmed.isEmpty || _busy) return;
    HapticFeedback.lightImpact();
    setState(() => _busy = true);
    await widget.onRename(trimmed);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDelete() async {
    if (_busy) return;
    HapticFeedback.heavyImpact();
    setState(() => _busy = true);
    await widget.onDelete();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final mq = MediaQuery.of(context);
    final reduceMotion = mq.disableAnimations;

    final curve = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final safeTop = mq.padding.top + 16.0;
    final kbBottom = mq.viewInsets.bottom;
    final reservedHeight = switch (_mode) {
      _FocusOverlayMode.actions => 130.0,
      _FocusOverlayMode.confirmingDelete => 145.0,
      _FocusOverlayMode.renaming => 228.0,
    };
    final openAbove = _mode == _FocusOverlayMode.actions &&
        widget.sourceRect.bottom + 84.0 >
            mq.size.height - kbBottom - mq.padding.bottom - 16.0;

    final availableLeft =
        widget.sourceRect.left.clamp(12.0, mq.size.width - 280.0);
    final maxStageWidth = (mq.size.width - availableLeft - 16.0).clamp(
      260.0,
      360.0,
    );

    final double stageTop;
    if (_mode == _FocusOverlayMode.renaming) {
      final maxTop = (mq.size.height - kbBottom - reservedHeight - 16.0)
          .clamp(safeTop, mq.size.height - safeTop);
      stageTop = widget.sourceRect.top.clamp(safeTop, maxTop);
    } else if (openAbove) {
      stageTop = (widget.sourceRect.top - 72.0).clamp(
        safeTop,
        mq.size.height - 150.0,
      );
    } else {
      final maxTop = (mq.size.height - kbBottom - reservedHeight - 16.0)
          .clamp(safeTop, mq.size.height - safeTop);
      stageTop = widget.sourceRect.top.clamp(safeTop, maxTop);
    }

    final scrimColor = colors.scrim.withValues(alpha: isDark ? 0.56 : 0.28);

    final pillGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? [
              colors.surfaceContainerHigh.withValues(alpha: 0.90),
              colors.surfaceContainer.withValues(alpha: 0.94),
            ]
          : [
              colors.surfaceContainerLowest.withValues(alpha: 0.94),
              colors.surfaceContainerLowest.withValues(alpha: 0.84),
            ],
    );

    final pillBorder = isDark
        ? colors.onSurface.withValues(alpha: 0.20)
        : colors.outlineVariant.withValues(alpha: 0.36);

    final focusedChatCard = Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        gradient: pillGrad,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: pillBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.45 : 0.14),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.initialTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 15.2,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            size: 17,
            color: _isPinned ? colors.primary : colors.onSurfaceVariant,
          ),
        ],
      ),
    );

    final Widget interactiveBody = switch (_mode) {
      _FocusOverlayMode.actions => _buildActionsBar(
          colors: colors,
          theme: theme,
          isDark: isDark,
          gradient: pillGrad,
          borderColor: pillBorder,
        ),
      _FocusOverlayMode.confirmingDelete => _buildDeleteConfirmCard(
          colors: colors,
          theme: theme,
          isDark: isDark,
          gradient: pillGrad,
          borderColor: pillBorder,
        ),
      _FocusOverlayMode.renaming => _buildRenameCard(
          colors: colors,
          theme: theme,
          isDark: isDark,
          gradient: pillGrad,
          borderColor: pillBorder,
        ),
    };

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: curve,
        builder: (context, _) {
          final t = reduceMotion ? 1.0 : curve.value;
          final sigma = (12.0 * t).clamp(0.001, 12.0);

          return Stack(
            children: [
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
              AnimatedPositioned(
                duration: Duration(milliseconds: reduceMotion ? 0 : 190),
                curve: Curves.easeOutCubic,
                top: stageTop,
                left: availableLeft,
                width: maxStageWidth,
                child: Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: ui.lerpDouble(0.94, 1.0, t)!,
                    alignment:
                        openAbove ? Alignment.bottomLeft : Alignment.topLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: openAbove
                          ? [
                              interactiveBody,
                              const SizedBox(height: 10),
                              focusedChatCard,
                            ]
                          : [
                              focusedChatCard,
                              const SizedBox(height: 10),
                              interactiveBody,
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

  Widget _buildActionsBar({
    required ColorScheme colors,
    required ThemeData theme,
    required bool isDark,
    required LinearGradient gradient,
    required Color borderColor,
  }) {
    final sepColor = colors.outlineVariant.withValues(alpha: 0.35);

    return Align(
      alignment: Alignment.centerLeft,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: isDark ? 0.42 : 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _OverlayActionPill(
                    icon: _isPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    label: _isPinned ? 'Unpin' : 'Pin',
                    color: _isPinned ? colors.primary : colors.onSurface,
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      await widget.onTogglePin();
                      if (mounted) {
                        setState(() => _isPinned = !_isPinned);
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  Container(width: 1, height: 18, color: sepColor),
                  _OverlayActionPill(
                    icon: LucideIcons.pencil,
                    label: 'Rename',
                    color: colors.onSurface,
                    onTap: _enterRenameMode,
                  ),
                  Container(width: 1, height: 18, color: sepColor),
                  _OverlayActionPill(
                    icon: LucideIcons.trash2,
                    label: 'Delete',
                    color: colors.error,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(
                        () => _mode = _FocusOverlayMode.confirmingDelete,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteConfirmCard({
    required ColorScheme colors,
    required ThemeData theme,
    required bool isDark,
    required LinearGradient gradient,
    required Color borderColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: isDark ? 0.48 : 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Delete chat?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() => _mode = _FocusOverlayMode.actions),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: 4),
              FilledButton(
                onPressed: _busy ? null : _confirmDelete,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRenameCard({
    required ColorScheme colors,
    required ThemeData theme,
    required bool isDark,
    required LinearGradient gradient,
    required Color borderColor,
  }) {
    final transparent = colors.surface.withValues(alpha: 0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: isDark ? 0.50 : 0.15),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Rename chat',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? colors.onSurface.withValues(alpha: 0.09)
                      : colors.surfaceContainerLowest.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(
                      alpha: isDark ? 0.28 : 0.36,
                    ),
                  ),
                ),
                child: TextField(
                  controller: _renameController,
                  focusNode: _renameFocus,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitRename(),
                  cursorColor: colors.onSurface,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Chat name',
                    filled: false,
                    fillColor: transparent,
                    hoverColor: transparent,
                    focusColor: transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Tooltip(
                    message: 'Generate title with AI',
                    child: Material(
                      color: colors.primary
                          .withValues(alpha: isDark ? 0.20 : 0.12),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: colors.primary.withValues(
                            alpha: isDark ? 0.34 : 0.24,
                          ),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _generatingAiTitle ? null : _runAiTitle,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 40),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_generatingAiTitle)
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colors.primary,
                                    ),
                                  )
                                else
                                  Icon(
                                    LucideIcons.sparkles,
                                    size: 15,
                                    color: colors.primary,
                                  ),
                                const SizedBox(width: 6),
                                Text(
                                  'AI',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(
                              () => _mode = _FocusOverlayMode.actions,
                            ),
                    child: Text(
                      'Cancel',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: _busy ? null : _submitRename,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.onSurface,
                      foregroundColor: colors.surface,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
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
    );
  }
}

class _OverlayActionPill extends StatelessWidget {
  const _OverlayActionPill({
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
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: color,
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
