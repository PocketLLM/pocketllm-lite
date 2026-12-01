import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'glass.dart';

/// Clip-path reveal geometry for [ThemeTransitionScope] and
/// [AnimatedThemeToggler], ported from MagicUI's View Transitions theme toggler.
enum ThemeTransitionVariant {
  circle,
  square,
  triangle,
  diamond,
  hexagon,
  rectangle,
  star,
}

/// Hosts the whole-viewport clip-path reveal animation when switching themes.
///
/// Wrap [MaterialApp] (or [MaterialApp.router]) with this widget so any
/// descendant—such as [AnimatedThemeToggler] or the theme cards in Settings—can
/// trigger a View-Transitions-style reveal expanding from its tap origin.
class ThemeTransitionScope extends StatefulWidget {
  const ThemeTransitionScope({
    super.key,
    required this.child,
  });

  final Widget child;

  static ThemeTransitionController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ThemeTransitionInherited>()
        ?.controller;
  }

  static ThemeTransitionController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No ThemeTransitionScope found in context.');
    return controller!;
  }

  @override
  State<ThemeTransitionScope> createState() => ThemeTransitionScopeState();
}

abstract class ThemeTransitionController {
  bool get isTransitioning;

  void runTransition({
    required VoidCallback onApply,
    Offset? globalOrigin,
    ThemeTransitionVariant variant = ThemeTransitionVariant.circle,
    Duration duration = const Duration(milliseconds: 420),
    bool fromCenter = false,
  });
}

class ThemeTransitionScopeState extends State<ThemeTransitionScope>
    with SingleTickerProviderStateMixin
    implements ThemeTransitionController {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller;

  ui.Image? _oldSnapshot;
  ThemeTransitionVariant _variant = ThemeTransitionVariant.circle;
  Offset _origin = Offset.zero;
  double _maxRadius = 0;
  bool _pendingPostFrame = false;

  @override
  bool get isTransitioning => _oldSnapshot != null;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _clearSnapshot();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    _oldSnapshot?.dispose();
    _oldSnapshot = null;
    super.dispose();
  }

  void _clearSnapshot() {
    final snapshot = _oldSnapshot;
    if (snapshot == null) return;
    setState(() {
      _oldSnapshot = null;
    });
    snapshot.dispose();
  }

  @override
  void runTransition({
    required VoidCallback onApply,
    Offset? globalOrigin,
    ThemeTransitionVariant variant = ThemeTransitionVariant.circle,
    Duration duration = const Duration(milliseconds: 420),
    bool fromCenter = false,
  }) {
    if (_oldSnapshot != null || _pendingPostFrame) {
      onApply();
      return;
    }

    final boundary = _boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;

    if (boundary == null ||
        !boundary.hasSize ||
        kIsWeb ||
        WidgetsBinding.instance is! WidgetsFlutterBinding ||
        _isTestBinding()) {
      onApply();
      return;
    }

    if (boundary.debugNeedsPaint) {
      _pendingPostFrame = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pendingPostFrame = false;
        if (!mounted) {
          onApply();
          return;
        }
        _startSnapshotTransition(
          boundary: boundary,
          onApply: onApply,
          globalOrigin: globalOrigin,
          variant: variant,
          duration: duration,
          fromCenter: fromCenter,
        );
      });
      return;
    }

    _startSnapshotTransition(
      boundary: boundary,
      onApply: onApply,
      globalOrigin: globalOrigin,
      variant: variant,
      duration: duration,
      fromCenter: fromCenter,
    );
  }

  bool _isTestBinding() =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  void _startSnapshotTransition({
    required RenderRepaintBoundary boundary,
    required VoidCallback onApply,
    Offset? globalOrigin,
    required ThemeTransitionVariant variant,
    required Duration duration,
    required bool fromCenter,
  }) {
    if (!boundary.hasSize || boundary.debugNeedsPaint) {
      onApply();
      return;
    }

    final size = boundary.size;
    final Offset localOrigin = (fromCenter || globalOrigin == null)
        ? size.center(Offset.zero)
        : boundary.globalToLocal(globalOrigin);

    final double maxRadius = math.sqrt(
      math.pow(math.max(localOrigin.dx, size.width - localOrigin.dx), 2) +
          math.pow(math.max(localOrigin.dy, size.height - localOrigin.dy), 2),
    );

    ui.Image? snapshot;
    try {
      final dpr = View.maybeOf(context)?.devicePixelRatio ?? 1.0;
      snapshot = boundary.toImageSync(pixelRatio: dpr);
    } catch (_) {
      snapshot = null;
    }

    if (snapshot == null) {
      onApply();
      return;
    }

    setState(() {
      _oldSnapshot = snapshot;
      _variant = variant;
      _origin = localOrigin;
      _maxRadius = maxRadius;
    });

    // Apply the new theme inside the same state transition so the clipped
    // live tree builds in the new theme from progress = 0.0.
    onApply();

    _controller.duration = duration;
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final bool active = _oldSnapshot != null;
    final curve = _variant == ThemeTransitionVariant.star
        ? Curves.linear
        : Curves.easeInOut;

    return _ThemeTransitionInherited(
      controller: this,
      isTransitioning: active,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_oldSnapshot != null)
              RawImage(
                image: _oldSnapshot,
                fit: BoxFit.fill,
              )
            else
              const SizedBox.shrink(),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                if (_oldSnapshot == null) return child!;
                final t = curve.transform(_controller.value.clamp(0.0, 1.0));
                return ClipPath(
                  clipper: ThemeTransitionClipper(
                    variant: _variant,
                    origin: _origin,
                    maxRadius: _maxRadius,
                    progress: t,
                  ),
                  child: child,
                );
              },
              child: RepaintBoundary(
                key: _boundaryKey,
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeTransitionInherited extends InheritedWidget {
  const _ThemeTransitionInherited({
    required this.controller,
    required this.isTransitioning,
    required super.child,
  });

  final ThemeTransitionController controller;
  final bool isTransitioning;

  @override
  bool updateShouldNotify(_ThemeTransitionInherited oldWidget) =>
      isTransitioning != oldWidget.isTransitioning;
}

/// Computes the expanding clip-path polygon or oval for a [ThemeTransitionVariant].
class ThemeTransitionClipper extends CustomClipper<Path> {
  const ThemeTransitionClipper({
    required this.variant,
    required this.origin,
    required this.maxRadius,
    required this.progress,
  });

  final ThemeTransitionVariant variant;
  final Offset origin;
  final double maxRadius;
  final double progress;

  @override
  Path getClip(Size size) {
    final cx = origin.dx;
    final cy = origin.dy;
    final t = progress.clamp(0.0, 1.0);
    if (t <= 0) {
      return Path()..addRect(Rect.fromLTWH(cx, cy, 0, 0));
    }

    switch (variant) {
      case ThemeTransitionVariant.circle:
        return Path()
          ..addOval(Rect.fromCircle(center: origin, radius: maxRadius * t));

      case ThemeTransitionVariant.square:
        final halfW = math.max(cx, size.width - cx);
        final halfH = math.max(cy, size.height - cy);
        final halfSide = math.max(halfW, halfH) * 1.05 * t;
        return Path()
          ..addRect(
            Rect.fromCenter(
              center: origin,
              width: halfSide * 2,
              height: halfSide * 2,
            ),
          );

      case ThemeTransitionVariant.triangle:
        final scale = maxRadius * 2.2 * t;
        final dx = (math.sqrt(3) / 2) * scale;
        return Path()
          ..addPolygon([
            Offset(cx, cy - scale),
            Offset(cx + dx, cy + 0.5 * scale),
            Offset(cx - dx, cy + 0.5 * scale),
          ], true);

      case ThemeTransitionVariant.diamond:
        final r = maxRadius * math.sqrt2 * t;
        return Path()
          ..addPolygon([
            Offset(cx, cy - r),
            Offset(cx + r, cy),
            Offset(cx, cy + r),
            Offset(cx - r, cy),
          ], true);

      case ThemeTransitionVariant.hexagon:
        final r = maxRadius * math.sqrt2 * t;
        final verts = List<Offset>.generate(6, (i) {
          final a = -math.pi / 2 + (i * math.pi) / 3;
          return Offset(cx + r * math.cos(a), cy + r * math.sin(a));
        });
        return Path()..addPolygon(verts, true);

      case ThemeTransitionVariant.rectangle:
        final halfW = math.max(cx, size.width - cx) * t;
        final halfH = math.max(cy, size.height - cy) * t;
        return Path()
          ..addRect(
            Rect.fromLTRB(cx - halfW, cy - halfH, cx + halfW, cy + halfH),
          );

      case ThemeTransitionVariant.star:
        const innerRatio = 0.42;
        final maxR = (maxRadius / innerRatio) * 1.04;
        final startR = math.max(2.0, maxR * 0.025);
        final r = ui.lerpDouble(startR, maxR, t)!;
        final verts = <Offset>[];
        for (var i = 0; i < 5; i++) {
          final outerA = -math.pi / 2 + (i * 2 * math.pi) / 5;
          verts.add(
            Offset(cx + r * math.cos(outerA), cy + r * math.sin(outerA)),
          );
          final innerA = outerA + math.pi / 5;
          verts.add(
            Offset(
              cx + r * innerRatio * math.cos(innerA),
              cy + r * innerRatio * math.sin(innerA),
            ),
          );
        }
        return Path()..addPolygon(verts, true);
    }
  }

  @override
  bool shouldReclip(covariant ThemeTransitionClipper oldClipper) =>
      variant != oldClipper.variant ||
      origin != oldClipper.origin ||
      maxRadius != oldClipper.maxRadius ||
      progress != oldClipper.progress;
}

/// Reusable Liquid Glass theme toggle button that triggers a [ThemeTransitionScope]
/// clip-path reveal from the button center (or viewport center when [fromCenter]
/// is `true`).
class AnimatedThemeToggler extends StatelessWidget {
  const AnimatedThemeToggler({
    super.key,
    this.duration = const Duration(milliseconds: 400),
    this.variant = ThemeTransitionVariant.circle,
    this.fromCenter = false,
    this.isDark,
    this.onThemeChanged,
    this.size = 42,
    this.radius = 14,
    this.density = GlassDensity.thin,
    this.lightIcon = LucideIcons.sun,
    this.darkIcon = LucideIcons.moon,
    this.tooltip,
  });

  final Duration duration;
  final ThemeTransitionVariant variant;
  final bool fromCenter;
  final bool? isDark;
  final ValueChanged<bool>? onThemeChanged;
  final double size;
  final double radius;
  final GlassDensity density;
  final IconData lightIcon;
  final IconData darkIcon;
  final String? tooltip;

  void _handleTap(BuildContext context, bool currentDark) {
    HapticFeedback.selectionClick();
    final box = context.findRenderObject() as RenderBox?;
    final origin = (!fromCenter && box != null && box.hasSize)
        ? box.localToGlobal(box.size.center(Offset.zero))
        : null;

    void apply() => onThemeChanged?.call(!currentDark);

    final scope = ThemeTransitionScope.maybeOf(context);
    if (scope != null) {
      scope.runTransition(
        onApply: apply,
        globalOrigin: origin,
        variant: variant,
        duration: duration,
        fromCenter: fromCenter,
      );
    } else {
      apply();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = isDark ?? (theme.brightness == Brightness.dark);

    return Tooltip(
      message: tooltip ?? 'Toggle theme',
      child: SizedBox(
        width: size,
        height: size,
        child: GlassPanel(
          radius: radius,
          density: density,
          shadow: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: () => _handleTap(context, dark),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) => RotationTransition(
                    turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    dark ? lightIcon : darkIcon,
                    key: ValueKey(dark),
                    size: 19,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
