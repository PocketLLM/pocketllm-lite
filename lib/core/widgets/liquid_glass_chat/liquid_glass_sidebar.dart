import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Programmatic controller for [LiquidGlassSidebarScaffold].
class LiquidGlassSidebarController extends ChangeNotifier {
  bool _isOpen = false;

  bool get isOpen => _isOpen;

  void open() {
    if (_isOpen) return;
    _isOpen = true;
    notifyListeners();
  }

  void close() {
    if (!_isOpen) return;
    _isOpen = false;
    notifyListeners();
  }

  void toggle() {
    _isOpen = !_isOpen;
    notifyListeners();
  }
}

/// Docked frosted-glass left drawer scaffold with edge-swipe open/close and
/// gentle scale-back of the underlying screen.
///
/// The panel docks flush against the left, top, and bottom viewport edges with
/// rounded right corners (`BorderRadius.horizontal(right: Radius.circular(24))`).
class LiquidGlassSidebarScaffold extends StatefulWidget {
  const LiquidGlassSidebarScaffold({
    super.key,
    required this.controller,
    required this.sidebarBuilder,
    required this.child,
    this.sidebarWidthFraction = 0.80,
    this.maxSidebarWidth = 328.0,
    this.enableEdgeDrag = true,
  });

  final LiquidGlassSidebarController controller;
  final WidgetBuilder sidebarBuilder;
  final Widget child;
  final double sidebarWidthFraction;
  final double maxSidebarWidth;
  final bool enableEdgeDrag;

  @override
  State<LiquidGlassSidebarScaffold> createState() =>
      _LiquidGlassSidebarScaffoldState();
}

class _LiquidGlassSidebarScaffoldState extends State<LiquidGlassSidebarScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  double? _dragStartX;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.controller.isOpen ? 1.0 : 0.0,
    );
    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (widget.controller.isOpen) {
      _anim.animateTo(1.0, curve: Curves.easeOutCubic);
    } else {
      _anim.animateTo(0.0, curve: Curves.easeInCubic);
    }
  }

  @override
  void didUpdateWidget(covariant LiquidGlassSidebarScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _anim.dispose();
    super.dispose();
  }

  double _panelWidth(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    return (screenW * widget.sidebarWidthFraction)
        .clamp(260.0, widget.maxSidebarWidth);
  }

  void _onHorizontalDragStart(DragStartDetails details, double width) {
    if (!widget.enableEdgeDrag) return;
    final fromLeftEdge = details.globalPosition.dx <= 28.0;
    if (widget.controller.isOpen || fromLeftEdge) {
      _dragStartX = details.globalPosition.dx;
    } else {
      _dragStartX = null;
    }
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, double width) {
    if (_dragStartX == null) return;
    final delta = details.delta.dx / width;
    _anim.value = (_anim.value + delta).clamp(0.0, 1.0);
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_dragStartX == null) return;
    _dragStartX = null;
    final vx = details.primaryVelocity ?? 0.0;
    final shouldOpen = vx > 240 || (vx > -240 && _anim.value >= 0.45);
    if (shouldOpen) {
      if (!widget.controller.isOpen) HapticFeedback.selectionClick();
      widget.controller.open();
      _anim.animateTo(1.0, curve: Curves.easeOutCubic);
    } else {
      if (widget.controller.isOpen) HapticFeedback.selectionClick();
      widget.controller.close();
      _anim.animateTo(0.0, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final panelWidth = _panelWidth(context);

    final panelFill = isDark
        ? colors.surfaceContainerLow.withValues(alpha: 0.88)
        : colors.surface.withValues(alpha: 0.90);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (d) => _onHorizontalDragStart(d, panelWidth),
      onHorizontalDragUpdate: (d) => _onHorizontalDragUpdate(d, panelWidth),
      onHorizontalDragEnd: _onHorizontalDragEnd,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) {
          final t = _anim.value;
          final mainScale = 1.0 - (0.04 * t);
          final mainShiftX = panelWidth * 0.14 * t;

          return Stack(
            children: [
              // Underlying workspace subtly shifts and dims
              Transform.translate(
                offset: Offset(mainShiftX, 0),
                child: Transform.scale(
                  scale: mainScale,
                  alignment: Alignment.centerRight,
                  child: AbsorbPointer(
                    absorbing: t > 0.25,
                    child: widget.child,
                  ),
                ),
              ),

              // Scrim tap target when open
              if (t > 0.01)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.controller.close();
                    },
                    child: ColoredBox(
                      color: colors.scrim.withValues(alpha: 0.28 * t),
                    ),
                  ),
                ),

              // Docked left panel (flush left, top, bottom)
              if (t > 0.01)
                Positioned(
                  left: -panelWidth * (1.0 - t),
                  top: 0,
                  bottom: 0,
                  width: panelWidth,
                  child: Semantics(
                    scopesRoute: true,
                    namesRoute: true,
                    explicitChildNodes: true,
                    label: 'Workspace navigation drawer',
                    child: ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(24),
                      ),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                        child: Material(
                          color: panelFill,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(
                                  color: colors.outlineVariant.withValues(
                                    alpha: isDark ? 0.45 : 0.65,
                                  ),
                                ),
                              ),
                            ),
                            child: SafeArea(
                              right: false,
                              child: widget.sidebarBuilder(context),
                            ),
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

/// Standardized navigation/action tile inside the docked glass sidebar.
class LiquidGlassSidebarTile extends StatelessWidget {
  const LiquidGlassSidebarTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.badgeText,
    this.isSelected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? badgeText;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: isSelected
            ? colors.primaryContainer.withValues(alpha: 0.75)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 19,
                    color: isSelected
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? colors.onPrimaryContainer
                            : colors.onSurface,
                      ),
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest
                            .withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  if (trailing != null) ...[
                    const SizedBox(width: 6),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
