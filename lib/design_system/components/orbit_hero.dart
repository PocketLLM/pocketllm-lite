import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../icons/app_icons.dart';

/// A bright core with rings of small icons circling it, for welcome screens
/// (the "everything revolves around one thing" hero).
///
/// With reduced motion the icons are placed and stay still.
class OrbitHero extends StatefulWidget {
  const OrbitHero({
    super.key,
    required this.inner,
    required this.outer,
    this.size = 280,
    this.core = AppIcons.sparkles,
  });

  /// Icons on the inner ring (3 or 4 look best).
  final List<AppIconSpec> inner;

  /// Icons on the outer ring (4 to 6 look best).
  final List<AppIconSpec> outer;
  final double size;
  final AppIconSpec core;

  @override
  State<OrbitHero> createState() => _OrbitHeroState();
}

class _OrbitHeroState extends State<OrbitHero>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(
      (e) => _seconds.value = e.inMicroseconds / Duration.microsecondsPerSecond,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = widget.size;
    return Semantics(
      label: 'Decorative illustration',
      excludeSemantics: true,
      child: SizedBox(
        width: s,
        height: s,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(s),
              painter: _RingsPainter(scheme.outlineVariant),
            ),
            // Core.
            Container(
              width: s * 0.26,
              height: s * 0.26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [scheme.primary, scheme.tertiary],
                ),
              ),
              alignment: Alignment.center,
              child: AppIcon(
                widget.core,
                size: s * 0.12,
                color: scheme.onPrimary,
              ),
            ),
            ValueListenableBuilder<double>(
              valueListenable: _seconds,
              builder: (context, t, _) => Stack(
                alignment: Alignment.center,
                children: [
                  ..._ring(widget.inner, s * 0.27, t * 0.35, scheme, 0),
                  ..._ring(widget.outer, s * 0.45, -t * 0.22, scheme, 1),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _ring(
    List<AppIconSpec> icons,
    double radius,
    double angle,
    ColorScheme scheme,
    int tone,
  ) {
    final chip = widget.size * 0.14;
    final background =
        tone == 0 ? scheme.primaryContainer : scheme.secondaryContainer;
    final foreground =
        tone == 0 ? scheme.onPrimaryContainer : scheme.onSecondaryContainer;
    return [
      for (var i = 0; i < icons.length; i++)
        Transform.translate(
          offset: Offset(
            radius * math.cos(angle + i * 2 * math.pi / icons.length),
            radius * math.sin(angle + i * 2 * math.pi / icons.length),
          ),
          child: Container(
            width: chip,
            height: chip,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: background,
            ),
            alignment: Alignment.center,
            child: AppIcon(icons[i], size: chip * 0.5, color: foreground),
          ),
        ),
    ];
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.7);
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(c, size.width * 0.27, paint);
    canvas.drawCircle(c, size.width * 0.45, paint);
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.color != color;
}
