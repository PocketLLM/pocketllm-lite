import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// A soft, slowly drifting wash of colour behind content, in the style of the
/// blurred colour fields in modern onboarding and voice screens.
///
/// Colours come from the theme and are kept faint so text on top stays
/// readable. With reduced motion it is drawn once and does not move.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({
    super.key,
    this.child,
    this.strength = 1,
    this.colors,
  });

  final Widget? child;

  /// 0 to 1.5. Scales how strong the colour is.
  final double strength;

  /// Overrides the three theme colours.
  final List<Color>? colors;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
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
    final colors =
        widget.colors ?? [scheme.primary, scheme.tertiary, scheme.secondary];
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: scheme.surface),
        RepaintBoundary(
          child: CustomPaint(
            painter: _AuroraPainter(_seconds, colors, widget.strength),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.seconds, this.colors, this.strength)
      : super(repaint: seconds);

  final ValueNotifier<double> seconds;
  final List<Color> colors;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value * 0.12;
    for (var i = 0; i < colors.length; i++) {
      final phase = i * 2.1;
      final cx = size.width * (0.5 + 0.38 * math.sin(t + phase));
      final cy = size.height * (0.5 + 0.34 * math.cos(t * 0.8 + phase * 1.3));
      final radius = size.longestSide * (0.38 + 0.06 * math.sin(t * 1.4 + i));
      final alpha = (0.26 * strength).clamp(0.0, 0.6);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            colors[i].withValues(alpha: alpha),
            colors[i].withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(cx, cy), radius: radius),
        );
      canvas.drawCircle(Offset(cx, cy), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.colors != colors || old.strength != strength;
}
