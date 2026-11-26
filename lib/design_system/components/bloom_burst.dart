import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// The "hyper bloom": a dandelion-like burst of fine filaments that opens from
/// a small seed, then turns slowly and breathes.
///
/// Used for the splash screen and the voice orb. It is drawn in code, so there
/// is no image to ship, and its colours come from the theme (pass `colors` to
/// override). When the system asks for reduced motion it is drawn once, fully
/// open, and does not move.
class BloomBurst extends StatefulWidget {
  const BloomBurst({
    super.key,
    this.size = 240,
    this.colors,
    this.intensity = 0,
    this.bloomSeconds = 2.2,
    this.filaments = 560,
  });

  /// Width and height of the square the burst is drawn in.
  final double size;

  /// Three colours the filaments are spread over. Defaults to the theme's
  /// primary, tertiary and secondary.
  final List<Color>? colors;

  /// 0 to 1. Makes the burst reach further, for example while listening.
  final double intensity;

  /// How long the opening takes, in seconds.
  final double bloomSeconds;

  /// Number of filaments. More looks denser and costs more to draw.
  final int filaments;

  @override
  State<BloomBurst> createState() => _BloomBurstState();
}

class _BloomBurstState extends State<BloomBurst>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _seconds.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _ticker.stop();
      // Fully open and still.
      _seconds.value = widget.bloomSeconds + 1;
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
    return Semantics(
      label: 'Animated bloom',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: BloomBurstPainter(
            seconds: _seconds,
            colors: colors,
            intensity: widget.intensity,
            bloomSeconds: widget.bloomSeconds,
            filaments: widget.filaments,
            frozen: _reduceMotion,
          ),
        ),
      ),
    );
  }
}

/// Paints the burst. Exposed so it can be tested without a ticker.
class BloomBurstPainter extends CustomPainter {
  BloomBurstPainter({
    required this.seconds,
    required this.colors,
    required this.bloomSeconds,
    this.intensity = 0,
    this.filaments = 560,
    this.frozen = false,
  }) : super(repaint: seconds) {
    _buildPoints(filaments);
  }

  final ValueListenable<double> seconds;
  final List<Color> colors;
  final double intensity;
  final double bloomSeconds;
  final int filaments;
  final bool frozen;

  late final Float32List _unit; // x, y, z for each filament
  late final Float32List _length; // 0.55 .. 1.0 reach for each filament

  void _buildPoints(int n) {
    _unit = Float32List(n * 3);
    _length = Float32List(n);
    const golden = 2.399963229728653; // golden angle in radians
    for (var i = 0; i < n; i++) {
      final y = 1 - 2 * (i + 0.5) / n;
      final r = math.sqrt(1 - y * y);
      final theta = golden * i;
      _unit[i * 3] = math.cos(theta) * r;
      _unit[i * 3 + 1] = y;
      _unit[i * 3 + 2] = math.sin(theta) * r;
      // A repeatable pseudo-random reach, so the burst looks organic but is
      // identical on every run (and in tests).
      final h = math.sin(i * 12.9898) * 43758.5453;
      _length[i] = 0.55 + 0.45 * (h - h.floorToDouble());
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final radius = size.shortestSide / 2;
    final center = Offset(size.width / 2, size.height / 2);

    final open =
        Curves.easeOutCubic.transform((t / bloomSeconds).clamp(0.0, 1.0));
    final breathe = frozen ? 1.0 : 1 + 0.025 * math.sin(t * 1.6);
    final reach = (0.12 + 0.88 * open) * breathe * (1 + 0.35 * intensity);
    final spin = frozen ? 0.4 : t * 0.32;
    const tilt = 0.38;

    final cosA = math.cos(spin), sinA = math.sin(spin);
    final cosB = math.cos(tilt), sinB = math.sin(tilt);

    // Soft glow under the burst.
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          colors.first.withValues(alpha: 0.30 * open),
          colors.first.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, glow);

    // 3 colours x front/back = 6 batches of lines, plus the tip dots.
    final lines = List.generate(6, (_) => <double>[]);
    final tips = List.generate(6, (_) => <double>[]);
    final inner = radius * 0.10 * open;
    for (var i = 0; i < filaments; i++) {
      final x = _unit[i * 3], y = _unit[i * 3 + 1], z = _unit[i * 3 + 2];
      final xr = x * cosA + z * sinA;
      final zr = -x * sinA + z * cosA;
      final yt = y * cosB - zr * sinB;
      final zt = y * sinB + zr * cosB;
      final outer = radius * 0.22 + radius * 0.74 * _length[i] * reach;
      final bucket = (i % 3) * 2 + (zt >= 0 ? 0 : 1);
      lines[bucket]
        ..add(center.dx + xr * inner)
        ..add(center.dy + yt * inner)
        ..add(center.dx + xr * outer)
        ..add(center.dy + yt * outer);
      tips[bucket]
        ..add(center.dx + xr * outer)
        ..add(center.dy + yt * outer);
    }

    final linePaint = Paint()
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    final tipPaint = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    for (var b = 0; b < 6; b++) {
      final color = colors[(b ~/ 2) % colors.length];
      final front = b.isEven;
      final alpha = (front ? 0.85 : 0.32) * (0.25 + 0.75 * open);
      linePaint.color = color.withValues(alpha: alpha * 0.8);
      tipPaint.color = color.withValues(alpha: alpha);
      canvas.drawRawPoints(
        PointMode.lines,
        Float32List.fromList(lines[b]),
        linePaint,
      );
      canvas.drawRawPoints(
        PointMode.points,
        Float32List.fromList(tips[b]),
        tipPaint,
      );
    }
  }

  @override
  bool shouldRepaint(BloomBurstPainter old) =>
      old.colors != colors ||
      old.intensity != intensity ||
      old.filaments != filaments ||
      old.frozen != frozen;
}
