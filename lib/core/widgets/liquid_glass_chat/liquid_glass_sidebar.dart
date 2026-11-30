import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Imperative controller for [LiquidGlassSidebarScaffold].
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

  void toggle() => _isOpen ? close() : open();
}

/// Docked-left Liquid Glass navigation drawer wrapper with smooth backdrop blur,
/// subtle chat parallax scale, and swipe-left drag-to-close physics.
class LiquidGlassSidebarScaffold extends StatefulWidget {
  const LiquidGlassSidebarScaffold({
    super.key,
    required this.controller,
    required this.body,
    required this.sidebarHeader,
    required this.sidebarBody,
    this.sidebarFooter,
    this.drawerWidth = 316.0,
    this.blurSigma = 30.0,
  });

  final LiquidGlassSidebarController controller;

  /// The main chat screen content.
  final Widget body;

  /// Top row inside the sidebar (app brand, search toggle, close button).
  final Widget sidebarHeader;

  /// Scrollable sidebar navigation & real chat history list.
  final Widget sidebarBody;

  /// Optional sticky bottom footer (runtime/offline status + profile/settings).
  final Widget? sidebarFooter;

  final double drawerWidth;
  final double blurSigma;

  @override
  State<LiquidGlassSidebarScaffold> createState() =>
      _LiquidGlassSidebarScaffoldState();
}

class _LiquidGlassSidebarScaffoldState extends State<LiquidGlassSidebarScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 280),
      value: widget.controller.isOpen ? 1.0 : 0.0,
    );
    widget.controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateWidget(covariant LiquidGlassSidebarScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChange);
      widget.controller.addListener(_handleControllerChange);
      _handleControllerChange();
    }
  }

  void _handleControllerChange() {
    if (_isDragging) return;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.controller.isOpen) {
      if (reduced) {
        _anim.value = 1.0;
      } else {
        _anim.animateTo(1.0, curve: Curves.easeOutCubic);
      }
    } else {
      if (reduced) {
        _anim.value = 0.0;
      } else {
        _anim.animateTo(0.0, curve: Curves.easeOutCubic);
      }
    }
  }

  void _onDragStart(DragStartDetails _) {
    _isDragging = true;
    _anim.stop();
  }

  void _onDragUpdate(DragUpdateDetails details, double effectiveWidth) {
    final delta = details.delta.dx / effectiveWidth;
    _anim.value = (_anim.value + delta).clamp(0.0, 1.0);
  }

  void _onDragEnd(DragEndDetails details) {
    _isDragging = false;
    final vx = details.velocity.pixelsPerSecond.dx;
    final shouldStayOpen =
        vx < -320 ? false : (vx > 320 ? true : _anim.value >= 0.52);

    if (shouldStayOpen) {
      widget.controller.open();
      _anim.animateTo(1.0, curve: Curves.easeOutCubic);
    } else {
      widget.controller.close();
      _anim.animateTo(0.0, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChange);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveWidth =
        widget.drawerWidth.clamp(260.0, mq.size.width * 0.84);

    final drawerGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xD61E1C28), Color(0xE014131B), Color(0xE6161320)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xDBFFFFFF), Color(0xD1F6F8FF), Color(0xDBF2F4FD)],
          );

    final borderCol =
        isDark ? const Color(0x1AFFFFFF) : const Color(0x1711101A);
    final scrimColor =
        isDark ? const Color(0x8505040A) : const Color(0x3D0F172A);
    final footerBg = isDark ? const Color(0x7A0E0D14) : const Color(0x85FFFFFF);

    return PopScope(
      canPop: !widget.controller.isOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.controller.isOpen) {
          widget.controller.close();
        }
      },
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final t = _anim.value;
          final showOverlay = t > 0.002;
          final sceneScale = ui.lerpDouble(1.0, 0.96, t)!;
          final sceneShiftX = ui.lerpDouble(0.0, 18.0, t)!;

          return Stack(
            children: [
              // 1. Main Chat Scene with subtle scale/parallax recoil
              Transform.translate(
                offset: Offset(sceneShiftX, 0.0),
                child: Transform.scale(
                  scale: sceneScale,
                  alignment: Alignment.centerRight,
                  child: AbsorbPointer(
                    absorbing: t > 0.15,
                    child: widget.body,
                  ),
                ),
              ),

              // 2. Blurred Scrim (tap anywhere to close)
              if (showOverlay)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.controller.close();
                    },
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: (7.0 * t).clamp(0.001, 7.0),
                        sigmaY: (7.0 * t).clamp(0.001, 7.0),
                      ),
                      child: Container(
                        color: scrimColor.withValues(alpha: scrimColor.a * t),
                      ),
                    ),
                  ),
                ),

              // 3. Docked Flush-Left Liquid Glass Sidebar Panel
              if (showOverlay)
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 0,
                  width: effectiveWidth,
                  child: Transform.translate(
                    offset: Offset((t - 1.0) * (effectiveWidth + 8.0), 0.0),
                    child: GestureDetector(
                      onHorizontalDragStart: _onDragStart,
                      onHorizontalDragUpdate: (d) =>
                          _onDragUpdate(d, effectiveWidth),
                      onHorizontalDragEnd: _onDragEnd,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(24),
                        ),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(
                            sigmaX: widget.blurSigma,
                            sigmaY: widget.blurSigma,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: drawerGradient,
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(24),
                              ),
                              border: Border(
                                right: BorderSide(color: borderCol, width: 1.0),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? const Color(0x8A000000)
                                      : const Color(0x290F172A),
                                  blurRadius: 48,
                                  offset: const Offset(18, 0),
                                ),
                              ],
                            ),
                            // The sidebar panel is rendered beside (not inside)
                            // the chat Scaffold, so it has no Material ancestor
                            // of its own. Without this transparent Material the
                            // InkWell/IconButton/FilledButton descendants throw
                            // "No Material widget found" and fall back to an
                            // ErrorWidget (which then overflows the panel).
                            child: Material(
                              type: MaterialType.transparency,
                              child: SafeArea(
                                bottom: false,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    widget.sidebarHeader,
                                    Expanded(child: widget.sidebarBody),
                                    if (widget.sidebarFooter != null)
                                      Container(
                                        decoration: BoxDecoration(
                                          color: footerBg,
                                          border: Border(
                                            top: BorderSide(
                                              color: borderCol,
                                              width: 1.0,
                                            ),
                                          ),
                                        ),
                                        padding: EdgeInsets.only(
                                          bottom: mq.padding.bottom > 0
                                              ? mq.padding.bottom
                                              : 12,
                                        ),
                                        child: widget.sidebarFooter!,
                                      ),
                                  ],
                                ),
                              ),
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

/// Reusable frosted glass item pill for the docked sidebar.
class LiquidGlassSidebarTile extends StatelessWidget {
  const LiquidGlassSidebarTile({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.isActive = false,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isActive
        ? (isDark ? const Color(0xFFF6F5FB) : const Color(0xFF11101A))
        : (isDark ? const Color(0xFFE5E3EE) : const Color(0xFF252432));

    final activeBg = isDark ? const Color(0x1CFFFFFF) : const Color(0xE0FFFFFF);
    final activeBorder =
        isDark ? const Color(0x1FFFFFFF) : const Color(0x1411101A);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isActive ? activeBorder : Colors.transparent,
                width: 1.0,
              ),
            ),
            child: Row(
              children: [
                if (leading != null) ...[
                  IconTheme(
                    data: IconThemeData(
                      size: 19,
                      color: isActive
                          ? fg
                          : (isDark
                              ? const Color(0xFF9A96AA)
                              : const Color(0xFF646277)),
                    ),
                    child: leading!,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
