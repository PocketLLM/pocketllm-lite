import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Theme-adaptive palette for the botanical dot-matrix splash screen.
///
/// - **Dark mode**: Luminescent phosphor cobalt & ice-white flora over deep
///   midnight obsidian with electric cobalt and soft lavender aurora beams.
/// - **Light mode**: Fine-art cyanotype / Klein-cobalt botanical print over
///   warm pearl-alabaster paper with soft periwinkle and iris-lilac washes.
class _SplashThemePalette {
  const _SplashThemePalette({
    required this.isDark,
    required this.background,
    required this.beamPrimary,
    required this.beamSecondary,
    required this.beamAccent,
    required this.beamAlphaScale,
    required this.grainColor,
    required this.flowerGlowInner,
    required this.flowerGlowOuter,
    required this.hollowBase,
    required this.hollowShimmer,
    required this.fillBuckets,
    required this.sparkleCore,
    required this.sparkleHalo,
    required this.wordmarkTop,
    required this.wordmarkBottom,
    required this.wordmarkGlow,
  });

  final bool isDark;
  final Color background;
  final Color beamPrimary;
  final Color beamSecondary;
  final Color beamAccent;
  final double beamAlphaScale;
  final Color grainColor;
  final Color flowerGlowInner;
  final Color flowerGlowOuter;
  final Color hollowBase;
  final Color hollowShimmer;
  final List<Color> fillBuckets;
  final Color sparkleCore;
  final Color sparkleHalo;
  final Color wordmarkTop;
  final Color wordmarkBottom;
  final Color wordmarkGlow;

  static const _SplashThemePalette dark = _SplashThemePalette(
    isDark: true,
    background: Color(0xFF02030D),
    beamPrimary: Color(0xFF2842FF),
    beamSecondary: Color(0xFF1422C8),
    beamAccent: Color(0xFFD6B8FF),
    beamAlphaScale: 1.0,
    grainColor: Color(0xFFD6B8FF),
    flowerGlowInner: Color(0x387B98FF),
    flowerGlowOuter: Color(0x142842FF),
    hollowBase: Color(0xAA3A5CFF),
    hollowShimmer: Color(0xCC9CB2FF),
    fillBuckets: <Color>[
      Color(0x881422C8),
      Color(0xBB1E36EE),
      Color(0xEE2B4BFF),
      Color(0xFF4468FF),
      Color(0xFF6B8BFF),
      Color(0xFF9EB4FF),
      Color(0xFFD5E1FF),
      Color(0xFFF4F7FF),
    ],
    sparkleCore: Color(0xFFF3F6FF),
    sparkleHalo: Color(0x527B98FF),
    wordmarkTop: Color(0xFFFFFFFF),
    wordmarkBottom: Color(0xFFCFD9FF),
    wordmarkGlow: Color(0x665B7CFF),
  );

  static const _SplashThemePalette light = _SplashThemePalette(
    isDark: false,
    background: Color(0xFFF6F7FD),
    beamPrimary: Color(0xFF3A58FF),
    beamSecondary: Color(0xFF2E4CF0),
    beamAccent: Color(0xFFA880FF),
    beamAlphaScale: 0.25,
    grainColor: Color(0xFF4C66E8),
    flowerGlowInner: Color(0x224A68FF),
    flowerGlowOuter: Color(0x0D7C5CFF),
    hollowBase: Color(0x965C76FF),
    hollowShimmer: Color(0xCC3352FF),
    fillBuckets: <Color>[
      Color(0x9996AAFF),
      Color(0xCC708AFF),
      Color(0xEB4C6AFF),
      Color(0xFA2E4EFF),
      Color(0xFF1E3CEB),
      Color(0xFF162FD0),
      Color(0xFF1124AC),
      Color(0xFF0C1A82),
    ],
    sparkleCore: Color(0xFF233EFF),
    sparkleHalo: Color(0x335A74FF),
    wordmarkTop: Color(0xFF0A1348),
    wordmarkBottom: Color(0xFF1D34B4),
    wordmarkGlow: Color(0x293B58FF),
  );

  static _SplashThemePalette of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

/// Animated dot-matrix botanical splash artwork supporting both dark and light
/// themes, with an unhurried stem-to-blossom bloom, gentle wind sway, petal
/// shimmer waves, and a large bold geometric `BLORPLE` display wordmark.
///
/// Respects [MediaQueryData.disableAnimations] by rendering the settled,
/// fully bloomed artwork without starting a ticker.
class BotanicalMatrixSplash extends StatefulWidget {
  const BotanicalMatrixSplash({
    super.key,
    this.bloomSeconds = 3.1,
    this.brightness,
    this.showWordmark = true,
    this.subtleAmbient = false,
    this.transparentBackground = false,
  });

  /// Duration of the opening stem-and-blossom bloom animation in seconds.
  final double bloomSeconds;

  /// Optional brightness override; defaults to `Theme.of(context).brightness`.
  final Brightness? brightness;

  /// Whether to paint the bold `BLORPLE` display wordmark at the bottom.
  final bool showWordmark;

  /// When true, starts already bloomed with softer ambient sway (for chat backdrop).
  final bool subtleAmbient;

  /// When true, paints only the botanical artwork with no page background or
  /// washes, so it can sit over another surface (for example behind the
  /// empty-chat greeting).
  final bool transparentBackground;

  @override
  State<BotanicalMatrixSplash> createState() => _BotanicalMatrixSplashState();
}

class _BotanicalMatrixSplashState extends State<BotanicalMatrixSplash>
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
      _seconds.value = widget.bloomSeconds + 2.0;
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
    final effectiveBrightness =
        widget.brightness ?? Theme.of(context).brightness;

    return Semantics(
      label: widget.showWordmark ? 'Blorple' : null,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: BotanicalMatrixPainter(
            seconds: _seconds,
            bloomSeconds: widget.bloomSeconds,
            brightness: effectiveBrightness,
            showWordmark: widget.showWordmark,
            subtleAmbient: widget.subtleAmbient,
            transparentBackground: widget.transparentBackground,
            frozen: _reduceMotion,
          ),
        ),
      ),
    );
  }
}

class _SparkleSpec {
  const _SparkleSpec(
    this.nx,
    this.ny,
    this.size,
    this.phase, {
    this.isCross = false,
  });

  final double nx;
  final double ny;
  final double size;
  final double phase;
  final bool isCross;
}

/// One lit cell of the 100x176 flower matrix with its static animation phases.
class _MatrixDot {
  const _MatrixDot({
    required this.baseXNorm,
    required this.branchPhase,
    required this.blossomPhase,
    required this.shimmerPhase,
    required this.baseIntensity,
  });

  final double baseXNorm;
  final double branchPhase;
  final double blossomPhase;
  final double shimmerPhase;
  final double baseIntensity;
}

/// A non-empty matrix row with the per-row sway values precomputed.
class _MatrixRow {
  const _MatrixRow({
    required this.heightFrac,
    required this.swayEnvelope,
    required this.baseYNorm,
    required this.dots,
  });

  final double heightFrac;
  final double swayEnvelope;
  final double baseYNorm;
  final List<_MatrixDot> dots;
}

/// CustomPainter for [BotanicalMatrixSplash], exposed for unit testing.
class BotanicalMatrixPainter extends CustomPainter {
  BotanicalMatrixPainter({
    required this.seconds,
    this.bloomSeconds = 3.1,
    this.brightness = Brightness.dark,
    this.showWordmark = true,
    this.subtleAmbient = false,
    this.transparentBackground = false,
    this.frozen = false,
  })  : _grainScratch = [
          for (final points in _grainBucketPoints) Float32List(points.length),
        ],
        super(repaint: seconds);

  final ValueListenable<double> seconds;
  final double bloomSeconds;
  final Brightness brightness;
  final bool showWordmark;
  final bool subtleAmbient;
  final bool transparentBackground;
  final bool frozen;
  final List<Float32List> _grainScratch;
  final Map<String, Path> _glyphCache = <String, Path>{};

  static const double _refW = 576.0;
  static const double _refH = 1024.0;
  static const int _cols = 100;
  static const int _rows = 176;
  static const double _x0Norm = 0.15736458;
  // Shifted slightly upward from 0.152 to give the bold display wordmark
  // generous editorial breathing room at the bottom.
  static const double _y0Norm = 0.116;
  static const double _dxNorm = 0.00729861;
  static const double _dyNorm = 0.00395996;

  /// Pre-decoded 100x176 luminance matrix (0..15) extracted from the reference.
  static final Uint8List _grid = _decodeRle(_flowerRle, _rows * _cols);

  /// Static per-row/per-cell geometry, built once. The bloom only needs to
  /// move these points; recomputing distance and phase for every dot on every
  /// frame was the splash's other large per-frame cost.
  static final List<_MatrixRow> _matrixRows = _buildMatrixRows();

  /// Quantized `pow(x, 0.72)` used to size the filled dots.
  static final Float32List _sizeLut = _buildSizeLut();

  /// Deterministic background grain offsets (normalized 0..1).
  static final Float32List _grainCoords = _buildGrain(1200);

  static const int _grainBuckets = 16;
  static const double _grainMaxAlpha = 0.145;

  /// Grain coordinates grouped by alpha bucket, built once. Drawing ~1,200
  /// individual rects every frame was the splash's biggest per-frame cost.
  static final List<Float32List> _grainBucketPoints = _buildGrainBuckets();

  /// Floating pixel sparkles and mini-stars around the botanical cluster.
  static const List<_SparkleSpec> _sparkles = <_SparkleSpec>[
    _SparkleSpec(0.118, 0.322, 3.0, 0.4),
    _SparkleSpec(0.088, 0.362, 4.2, 1.3),
    _SparkleSpec(0.185, 0.476, 3.4, 2.1),
    _SparkleSpec(0.241, 0.453, 3.8, 3.0),
    _SparkleSpec(0.354, 0.498, 6.0, 0.9, isCross: true),
    _SparkleSpec(0.212, 0.716, 4.0, 2.6),
    _SparkleSpec(0.562, 0.218, 4.2, 1.7),
    _SparkleSpec(0.657, 0.152, 4.6, 0.2),
    _SparkleSpec(0.602, 0.299, 5.2, 2.9, isCross: true),
    _SparkleSpec(0.822, 0.320, 3.4, 1.1),
    _SparkleSpec(0.892, 0.430, 4.2, 2.4),
    _SparkleSpec(0.752, 0.512, 5.0, 0.7, isCross: true),
    _SparkleSpec(0.814, 0.540, 5.2, 1.9, isCross: true),
    _SparkleSpec(0.785, 0.805, 3.4, 3.4),
    _SparkleSpec(0.324, 0.644, 4.2, 1.5),
  ];

  // Blossom cluster centers in normalized 576x1024 coordinates for radial pulse.
  static const List<Offset> _blossomCenters = <Offset>[
    Offset(0.50, 0.175),
    Offset(0.74, 0.245),
    Offset(0.56, 0.375),
    Offset(0.24, 0.345),
  ];

  // Glyph advance width factors (relative to capHeight) for BLORPLE.
  static const List<(String, double)> _wordmarkGlyphs = <(String, double)>[
    ('B', 0.76),
    ('L', 0.65),
    ('O', 0.84),
    ('R', 0.78),
    ('P', 0.74),
    ('L', 0.65),
    ('E', 0.69),
  ];

  static Uint8List _decodeRle(String rle, int total) {
    final out = Uint8List(total);
    var idx = 0;
    for (var i = 0; i < rle.length && idx < total; i++) {
      final code = rle.codeUnitAt(i);
      if (code == 48) {
        idx++;
      } else if (code >= 49 && code <= 57) {
        out[idx++] = code - 48;
      } else if (code >= 97 && code <= 102) {
        out[idx++] = code - 87;
      } else {
        idx += code - 101;
      }
    }
    return out;
  }

  static Float32List _buildGrain(int count) {
    final out = Float32List(count * 3);
    var seed = 0x13579BDF;
    for (var i = 0; i < count; i++) {
      seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      out[i * 3] = seed / 0x7FFFFFFF;
      seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      out[i * 3 + 1] = seed / 0x7FFFFFFF;
      seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      out[i * 3 + 2] = 0.035 + 0.11 * (seed / 0x7FFFFFFF);
    }
    return out;
  }

  static List<Float32List> _buildGrainBuckets() {
    final buckets = List<List<double>>.generate(_grainBuckets, (_) => []);
    for (var i = 0; i < _grainCoords.length; i += 3) {
      final nx = _grainCoords[i];
      final ny = _grainCoords[i + 1];
      final cornerWeight = _beamBrightnessEstimate(nx, ny);
      if (cornerWeight < 0.12) continue;
      final intensity =
          (_grainCoords[i + 2] * cornerWeight / _grainMaxAlpha).clamp(0.0, 1.0);
      final bucket =
          (intensity * _grainBuckets).floor().clamp(0, _grainBuckets - 1);
      buckets[bucket]
        ..add(nx)
        ..add(ny);
    }
    return [for (final bucket in buckets) Float32List.fromList(bucket)];
  }

  static Float32List _buildSizeLut() {
    final out = Float32List(256);
    for (var i = 0; i < out.length; i++) {
      out[i] = math.pow(i / 255.0, 0.72).toDouble();
    }
    return out;
  }

  static List<_MatrixRow> _buildMatrixRows() {
    final rows = <_MatrixRow>[];
    for (var r = 0; r < _rows; r++) {
      final heightFrac = (_rows - 1 - r) / (_rows - 1);
      final swayEnvelope = math.pow(heightFrac, 1.38).toDouble();
      final baseYNorm = _y0Norm + r * _dyNorm;
      final dots = <_MatrixDot>[];

      for (var c = 0; c < _cols; c++) {
        final raw = _grid[r * _cols + c];
        if (raw == 0) continue;

        final colFrac = c / (_cols - 1);
        final baseXNorm = _x0Norm + c * _dxNorm;

        var minDist = 1.0;
        for (final center in _blossomCenters) {
          final ddx = baseXNorm - center.dx;
          final ddy = (baseYNorm - center.dy) * 1.55;
          final d = math.sqrt(ddx * ddx + ddy * ddy);
          if (d < minDist) minDist = d;
        }

        dots.add(
          _MatrixDot(
            baseXNorm: baseXNorm,
            branchPhase: -heightFrac * 3.6 + colFrac * 3.1,
            blossomPhase: -minDist * 13.5,
            shimmerPhase: r * 0.39 + c * 0.53,
            baseIntensity: raw / 15.0,
          ),
        );
      }

      if (dots.isNotEmpty) {
        rows.add(
          _MatrixRow(
            heightFrac: heightFrac,
            swayEnvelope: swayEnvelope,
            baseYNorm: baseYNorm,
            dots: dots,
          ),
        );
      }
    }
    return rows;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final palette = _SplashThemePalette.of(brightness);
    final t = seconds.value;
    final motionT = frozen ? 0.0 : (subtleAmbient ? t * 0.55 : t);
    final bloom = (frozen || subtleAmbient)
        ? 1.0
        : Curves.easeInOutCubic.transform((t / bloomSeconds).clamp(0.0, 1.0));

    // 1. Full-bleed background + sweeping diagonal washes + subtle grain.
    if (!transparentBackground) {
      _paintBackgroundBeams(canvas, size, palette, motionT);
    }

    // 2. Fit 576x1024 reference composition cleanly inside any screen aspect.
    final scale = math.min(size.width / _refW, size.height / _refH);
    final artW = _refW * scale;
    final artH = _refH * scale;
    final originX = (size.width - artW) * 0.5;
    final originY = (size.height - artH) * (showWordmark ? 0.5 : 0.54);

    canvas.save();
    canvas.translate(originX, originY);

    // 3. Soft luminescence behind the blossom heads.
    _paintFlowerGlow(canvas, artW, artH, palette, bloom, motionT);

    // 4. Animated 100x176 dot-matrix / ASCII square flower cluster.
    _paintFlowerMatrix(canvas, artW, artH, palette, bloom, motionT);

    // 5. Floating pixel sparkles & mini-stars around the stems.
    _paintSparkles(canvas, artW, artH, scale, palette, bloom, motionT);

    // 6. Big, bold bespoke geometric display wordmark: BLORPLE.
    if (showWordmark) {
      _paintBoldWordmark(canvas, artW, artH, scale, palette, t);
    }

    canvas.restore();
  }

  void _paintBackgroundBeams(
    Canvas canvas,
    Size size,
    _SplashThemePalette palette,
    double t,
  ) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = palette.background,
    );

    final driftX = math.sin(t * 0.28) * 0.028;
    final driftY = math.cos(t * 0.22) * 0.028;
    final pulse = 0.92 + 0.08 * math.sin(t * 0.55);
    final s = palette.beamAlphaScale * pulse;

    void drawBeam({
      required double cx,
      required double cy,
      required double rx,
      required double ry,
      required double angle,
      required Color color,
      required double alpha,
    }) {
      canvas.save();
      canvas.translate(size.width * (cx + driftX), size.height * (cy + driftY));
      canvas.rotate(angle);
      final maxR = math.max(size.width * rx, size.height * ry);
      canvas.scale(
        (size.width * rx) / maxR,
        (size.height * ry) / maxR,
      );
      final a = (alpha * s).clamp(0.0, 1.0);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: a),
            color.withValues(alpha: a * 0.44),
            color.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.46, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: maxR));
      canvas.drawCircle(Offset.zero, maxR, paint);
      canvas.restore();
    }

    // Top-left sweeping lavender + cobalt diagonal wash.
    drawBeam(
      cx: 0.08,
      cy: 0.11,
      rx: 0.56,
      ry: 0.26,
      angle: 0.74,
      color: palette.beamPrimary,
      alpha: 0.85,
    );
    drawBeam(
      cx: 0.03,
      cy: 0.05,
      rx: 0.34,
      ry: 0.18,
      angle: 0.74,
      color: palette.beamAccent,
      alpha: 0.65,
    );

    // Mid-right cobalt diagonal wash.
    drawBeam(
      cx: 0.96,
      cy: 0.47,
      rx: 0.44,
      ry: 0.22,
      angle: -0.56,
      color: palette.beamSecondary,
      alpha: 0.80,
    );

    // Bottom-left cobalt wash.
    drawBeam(
      cx: 0.10,
      cy: 0.90,
      rx: 0.48,
      ry: 0.22,
      angle: -0.60,
      color: palette.beamPrimary,
      alpha: 0.82,
    );

    // Bottom-right cobalt + lavender wash.
    drawBeam(
      cx: 0.88,
      cy: 0.81,
      rx: 0.44,
      ry: 0.25,
      angle: 0.62,
      color: palette.beamPrimary,
      alpha: 0.76,
    );
    drawBeam(
      cx: 0.89,
      cy: 0.77,
      rx: 0.24,
      ry: 0.16,
      angle: 0.62,
      color: palette.beamAccent,
      alpha: 0.55,
    );

    // Subtle film / paper stipple grain across the corner washes. The
    // positions never move, so draw them as a handful of batched point
    // clouds instead of ~1,200 rects on every frame.
    _paintGrain(canvas, size, palette);
  }

  void _paintGrain(
    Canvas canvas,
    Size size,
    _SplashThemePalette palette,
  ) {
    final grainFactor = palette.isDark ? 1.0 : 0.45;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.square;
    for (var b = 0; b < _grainBuckets; b++) {
      final points = _grainBucketPoints[b];
      if (points.isEmpty) continue;
      final scratch = _grainScratch[b];
      for (var i = 0; i < points.length; i += 2) {
        scratch[i] = points[i] * size.width;
        scratch[i + 1] = points[i + 1] * size.height;
      }
      final alpha = ((b + 0.5) / _grainBuckets) * _grainMaxAlpha * grainFactor;
      paint.color = palette.grainColor.withValues(alpha: alpha);
      canvas.drawRawPoints(PointMode.points, scratch, paint);
    }
  }

  static double _beamBrightnessEstimate(double nx, double ny) {
    final tl = math.max(0.0, 1.0 - (nx * 1.4 + ny * 1.6));
    final br = math.max(0.0, (nx - 0.55) * 1.3 + (ny - 0.55) * 1.1);
    final bl = math.max(0.0, (0.45 - nx) * 1.4 + (ny - 0.68) * 1.5);
    final mr = math.max(0.0, (nx - 0.65) * 1.8 - (ny - 0.46).abs() * 1.5);
    return (tl + br + bl + mr).clamp(0.0, 1.0);
  }

  void _paintFlowerGlow(
    Canvas canvas,
    double artW,
    double artH,
    _SplashThemePalette palette,
    double bloom,
    double t,
  ) {
    if (bloom <= 0.05) return;
    final breathe = 1.0 + 0.10 * math.sin(t * 1.35);
    for (var i = 0; i < _blossomCenters.length; i++) {
      final c = _blossomCenters[i];
      final sway = math.sin(t * 0.92 - (1.0 - c.dy) * 2.2) * 0.009 * artW;
      final center = Offset(c.dx * artW + sway, c.dy * artH);
      final radius = artW * (i == 0 ? 0.25 : 0.18) * bloom * breathe;
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            palette.flowerGlowInner.withValues(
              alpha: palette.flowerGlowInner.a * bloom,
            ),
            palette.flowerGlowOuter.withValues(
              alpha: palette.flowerGlowOuter.a * bloom,
            ),
            palette.flowerGlowOuter.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, glowPaint);
    }
  }

  void _paintFlowerMatrix(
    Canvas canvas,
    double artW,
    double artH,
    _SplashThemePalette palette,
    double bloom,
    double t,
  ) {
    final dx = _dxNorm * artW;
    final dy = _dyNorm * artH;
    final cellSpan = math.min(dx, dy);

    final fillPaths = List<Path>.generate(8, (_) => Path());
    final hollowBasePath = Path();
    final hollowShimmerPath = Path();

    for (final row in _matrixRows) {
      final heightFrac = row.heightFrac;
      final swayEnvelope = row.swayEnvelope;

      // Unhurried, clearly visible botanical wind sway anchored at the base.
      final primarySwayX =
          math.sin(t * 0.92 - heightFrac * 2.3) * (dx * 1.35) * swayEnvelope;
      final rowSwayY =
          math.cos(t * 0.74 - heightFrac * 1.8) * (dy * 0.35) * heightFrac;
      final baseCy = row.baseYNorm * artH + rowSwayY;

      for (final dot in row.dots) {
        // Subtle secondary branch wave so left & right stems move organically.
        final branchWaveX =
            math.sin(t * 1.32 + dot.branchPhase) * (dx * 0.42) * swayEnvelope;
        final baseCx = dot.baseXNorm * artW + primarySwayX + branchWaveX;
        final nx = baseCx / artW;

        // Deliberate, clearly visible stem-to-petal bloom progression.
        final delay = heightFrac * 0.62 + (nx - 0.50).abs() * 0.22;
        final cellOpen = ((bloom - delay) / 0.32).clamp(0.0, 1.0);
        if (cellOpen <= 0.01) continue;

        // Radial breathing & shimmer wave rippling across blossoms.
        final blossomWave = 0.85 + 0.15 * math.sin(t * 1.55 + dot.blossomPhase);

        // Per-cell ASCII halftone twinkle.
        final cellShimmer = 0.92 + 0.08 * math.sin(t * 2.1 + dot.shimmerPhase);

        final intensity =
            (dot.baseIntensity * cellOpen * blossomWave * cellShimmer)
                .clamp(0.0, 1.0);

        if (intensity < 0.06) continue;

        // Frontier bloom shimmer (Video 1): newly opening or faint edge cells
        // render as crisp hollow ASCII squares before filling in.
        final isFrontier = cellOpen < 0.54;
        if (isFrontier || intensity < 0.22) {
          final half = cellSpan * (0.28 + 0.14 * cellOpen);
          final rect = Rect.fromCenter(
            center: Offset(baseCx, baseCy),
            width: half * 2,
            height: half * 2,
          );
          if (isFrontier && cellOpen > 0.22) {
            hollowShimmerPath.addRect(rect);
          } else {
            hollowBasePath.addRect(rect);
          }
          continue;
        }

        final sizeT = _sizeLut[(intensity * 255).round()];
        final half = cellSpan * (0.16 + 0.24 * sizeT);
        final bucket = ((intensity - 0.22) / 0.78 * 7.99).floor().clamp(0, 7);
        fillPaths[bucket].addRect(
          Rect.fromCenter(
            center: Offset(baseCx, baseCy),
            width: half * 2,
            height: half * 2,
          ),
        );
      }
    }

    final hollowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, cellSpan * 0.16)
      ..color = palette.hollowBase;
    canvas.drawPath(hollowBasePath, hollowPaint);

    hollowPaint.color = palette.hollowShimmer;
    canvas.drawPath(hollowShimmerPath, hollowPaint);

    final fillPaint = Paint()..style = PaintingStyle.fill;
    for (var b = 0; b < 8; b++) {
      fillPaint.color = palette.fillBuckets[b];
      canvas.drawPath(fillPaths[b], fillPaint);
    }
  }

  void _paintSparkles(
    Canvas canvas,
    double artW,
    double artH,
    double scale,
    _SplashThemePalette palette,
    double bloom,
    double t,
  ) {
    final fade =
        Curves.easeOut.transform(((bloom - 0.30) / 0.55).clamp(0.0, 1.0));
    if (fade <= 0) return;

    final paint = Paint()..style = PaintingStyle.fill;
    for (final sp in _sparkles) {
      final twinkle = 0.50 + 0.50 * math.sin(t * 1.65 + sp.phase);
      final bobY = math.sin(t * 0.85 + sp.phase) * 3.0 * scale;
      final cx = sp.nx * artW;
      final cy = sp.ny * artH + bobY;
      final s = sp.size * scale * (0.72 + 0.28 * twinkle);
      final alpha = fade * (0.48 + 0.52 * twinkle);

      paint.color = palette.sparkleHalo.withValues(
        alpha: palette.sparkleHalo.a * alpha,
      );
      canvas.drawCircle(Offset(cx, cy), s * 1.55, paint);

      paint.color = palette.sparkleCore.withValues(alpha: alpha);
      if (sp.isCross) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: s * 1.85,
            height: s * 0.45,
          ),
          paint,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: s * 0.45,
            height: s * 1.85,
          ),
          paint,
        );
      } else {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy), width: s, height: s),
          paint,
        );
      }
    }
  }

  /// Paints a large, bold, bespoke geometric display `BLORPLE` wordmark
  /// without any surrounding box or lines.
  void _paintBoldWordmark(
    Canvas canvas,
    double artW,
    double artH,
    double scale,
    _SplashThemePalette palette,
    double t,
  ) {
    final capH = 46.0 * scale;
    final stem = 10.6 * scale;
    final tracking = 0.145 * capH;
    final totalW = _wordmarkGlyphs.fold<double>(
          0,
          (sum, g) => sum + g.$2 * capH,
        ) +
        tracking * (_wordmarkGlyphs.length - 1);

    var cursorX = (artW - totalW) * 0.5;
    final baseTopY = artH * 0.876;

    for (var i = 0; i < _wordmarkGlyphs.length; i++) {
      final (ch, wf) = _wordmarkGlyphs[i];
      final gw = wf * capH;

      // Staggered smooth upward entrance per letter during the bloom.
      final letterStart = 0.55 + i * 0.09;
      final reveal = frozen
          ? 1.0
          : Curves.easeOutCubic.transform(
              ((t - letterStart) / 0.95).clamp(0.0, 1.0),
            );

      if (reveal > 0) {
        final slideY = (1.0 - reveal) * 14.0 * scale;
        final glyphTop = baseTopY + slideY;
        // Glyph outlines never change shape while the splash is on screen, so
        // build each one once (Path.combine is expensive) and slide it into
        // place instead of rebuilding it on every frame.
        final path =
            _glyphAtOrigin(ch, gw, capH, stem).shift(Offset(cursorX, glyphTop));
        final bounds = Rect.fromLTWH(cursorX, glyphTop, gw, capH);

        // Soft ambient glow behind the bold letterform.
        canvas.drawPath(
          path,
          Paint()
            ..color = palette.wordmarkGlow.withValues(
              alpha: palette.wordmarkGlow.a * reveal,
            )
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8.0 * scale),
        );

        // Crisp vertical tonal gradient fill.
        final fillPaint = Paint()
          ..style = PaintingStyle.fill
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.wordmarkTop.withValues(alpha: reveal),
              palette.wordmarkBottom.withValues(alpha: reveal),
            ],
          ).createShader(bounds);
        canvas.drawPath(path, fillPaint);
      }

      cursorX += gw + tracking;
    }
  }

  Path _glyphAtOrigin(String ch, double w, double h, double st) {
    final key = '$ch|${w.toStringAsFixed(2)}|${h.toStringAsFixed(2)}'
        '|${st.toStringAsFixed(2)}';
    return _glyphCache.putIfAbsent(
      key,
      () => _buildGlyphPath(ch, 0, 0, w, h, st),
    );
  }

  Path _buildGlyphPath(
    String ch,
    double x0,
    double y0,
    double w,
    double h,
    double st,
  ) {
    final x1 = x0 + w;
    final y1 = y0 + h;
    final yMid = y0 + h * 0.50;

    switch (ch) {
      case 'P':
        final bowlH = h * 0.58;
        final outer = Path()
          ..addRect(Rect.fromLTRB(x0, y0, x0 + st, y1))
          ..addRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTRB(x0, y0, x1, y0 + bowlH),
              topRight: Radius.circular(bowlH * 0.5),
              bottomRight: Radius.circular(bowlH * 0.5),
            ),
          );
        final innerH = math.max(2.0, bowlH - st * 1.84);
        final inner = Path()
          ..addRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTRB(
                x0 + st,
                y0 + st * 0.92,
                x1 - st * 0.94,
                y0 + bowlH - st * 0.92,
              ),
              topRight: Radius.circular(innerH * 0.5),
              bottomRight: Radius.circular(innerH * 0.5),
            ),
          );
        return Path.combine(PathOperation.difference, outer, inner);

      case 'B':
        // Stem plus two stacked bowls; the lower bowl is slightly wider.
        final split = y0 + h * 0.48;
        Path bowl(double top, double bottom, double right) {
          final bh = bottom - top;
          final ih = math.max(2.0, bh - st * 1.84);
          final outerBowl = Path()
            ..addRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTRB(x0, top, right, bottom),
                topRight: Radius.circular(bh * 0.5),
                bottomRight: Radius.circular(bh * 0.5),
              ),
            );
          final innerBowl = Path()
            ..addRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTRB(
                  x0 + st,
                  top + st * 0.92,
                  right - st * 0.94,
                  bottom - st * 0.92,
                ),
                topRight: Radius.circular(ih * 0.5),
                bottomRight: Radius.circular(ih * 0.5),
              ),
            );
          return Path.combine(PathOperation.difference, outerBowl, innerBowl);
        }

        final stemB = Path()..addRect(Rect.fromLTRB(x0, y0, x0 + st, y1));
        return Path.combine(
          PathOperation.union,
          stemB,
          Path.combine(
            PathOperation.union,
            bowl(y0, split + st * 0.46, x1 - w * 0.08),
            bowl(split - st * 0.46, y1, x1),
          ),
        );

      case 'R':
        final pPath = _buildGlyphPath('P', x0, y0, w * 0.94, h, st);
        final legTop = y0 + h * 0.58 - st * 0.9;
        final leg = Path()
          ..moveTo(x0 + w * 0.40, legTop)
          ..lineTo(x0 + w * 0.40 + st * 1.1, legTop)
          ..lineTo(x1 + st * 0.06, y1)
          ..lineTo(x1 - st * 1.12, y1)
          ..close();
        return Path.combine(PathOperation.union, pPath, leg);

      case 'O':
        final rOut = Radius.circular(w * 0.45);
        final rIn = Radius.circular(math.max(2.0, w * 0.45 - st));
        final outer = Path()
          ..addRRect(
              RRect.fromRectAndRadius(Rect.fromLTRB(x0, y0, x1, y1), rOut));
        final inner = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(x0 + st, y0 + st * 0.94, x1 - st, y1 - st * 0.94),
              rIn,
            ),
          );
        return Path.combine(PathOperation.difference, outer, inner);

      case 'C':
        final oPath = _buildGlyphPath('O', x0, y0, w, h, st);
        final cutout = Path()
          ..addRect(
            Rect.fromLTRB(
              x0 + w * 0.52,
              y0 + h * 0.28,
              x1 + 2.0,
              y1 - h * 0.28,
            ),
          );
        return Path.combine(PathOperation.difference, oPath, cutout);

      case 'K':
        final stemPath = Path()..addRect(Rect.fromLTRB(x0, y0, x0 + st, y1));
        final upperArm = Path()
          ..moveTo(x1 - st * 1.18, y0)
          ..lineTo(x1, y0)
          ..lineTo(x0 + st * 1.62, yMid + st * 0.12)
          ..lineTo(x0 + st * 0.85, yMid - st * 0.32)
          ..close();
        final lowerLeg = Path()
          ..moveTo(x0 + st * 1.25, yMid - st * 0.26)
          ..lineTo(x0 + st * 2.12, yMid - st * 0.26)
          ..lineTo(x1 + st * 0.06, y1)
          ..lineTo(x1 - st * 1.14, y1)
          ..close();
        return Path.combine(
          PathOperation.union,
          Path.combine(PathOperation.union, stemPath, upperArm),
          lowerLeg,
        );

      case 'E':
        return Path()
          ..addRect(Rect.fromLTRB(x0, y0, x0 + st, y1))
          ..addRect(Rect.fromLTRB(x0, y0, x1, y0 + st * 0.92))
          ..addRect(
            Rect.fromLTRB(
                x0, yMid - st * 0.44, x1 - w * 0.12, yMid + st * 0.44),
          )
          ..addRect(Rect.fromLTRB(x0, y1 - st * 0.92, x1, y1));

      case 'T':
        final cx = (x0 + x1) * 0.5;
        return Path()
          ..addRect(Rect.fromLTRB(x0, y0, x1, y0 + st * 0.94))
          ..addRect(Rect.fromLTRB(cx - st * 0.5, y0, cx + st * 0.5, y1));

      case 'L':
        return Path()
          ..addRect(Rect.fromLTRB(x0, y0, x0 + st, y1))
          ..addRect(Rect.fromLTRB(x0, y1 - st * 0.94, x1, y1));

      case 'M':
        final mx = (x0 + x1) * 0.5;
        final leftPillar = Path()
          ..addRect(Rect.fromLTRB(x0, y0, x0 + st * 0.95, y1));
        final rightPillar = Path()
          ..addRect(Rect.fromLTRB(x1 - st * 0.95, y0, x1, y1));
        final leftDiag = Path()
          ..moveTo(x0, y0)
          ..lineTo(x0 + st * 1.05, y0)
          ..lineTo(mx + st * 0.42, y1 - h * 0.13)
          ..lineTo(mx - st * 0.42, y1 - h * 0.13)
          ..close();
        final rightDiag = Path()
          ..moveTo(x1 - st * 1.05, y0)
          ..lineTo(x1, y0)
          ..lineTo(mx + st * 0.42, y1 - h * 0.13)
          ..lineTo(mx - st * 0.42, y1 - h * 0.13)
          ..close();
        return Path.combine(
          PathOperation.union,
          Path.combine(PathOperation.union, leftPillar, rightPillar),
          Path.combine(PathOperation.union, leftDiag, rightDiag),
        );

      default:
        return Path();
    }
  }

  @override
  bool shouldRepaint(BotanicalMatrixPainter old) =>
      old.bloomSeconds != bloomSeconds ||
      old.brightness != brightness ||
      old.showWordmark != showWordmark ||
      old.subtleAmbient != subtleAmbient ||
      old.transparentBackground != transparentBackground ||
      old.frozen != frozen;

  static const String _flowerRle =
      'yyi11111yyyyt11111yyyyq111111111yyyyp111111111yyyyp1221121111yyyyi101h22'
      '23232111yyyyi112111476c765511yyyyg1263538578dfdec9751g1112111yyyo2225867'
      '6edeeeeeeeedd433433323211yyyk765425e9d9edeeeedfeeeeeeedc85333364yyyj5553'
      '24ddddeefefeeefedeeeeee96434466yyyh5354433423d9efeeeeedeefefeefeed954356'
      'yyyh222232121187eeeeeeeeeefefeefffe822254yyyj4333277634eeeeeeeeeeeeeeefe'
      'ee833221yyyj55355edddefeeeeeeeeeefeeffeeed33242yyyi465559eeeefeddeeeeeee'
      'eeeefd6562222257yyyg556459ceeedeedeeeeffffeeefed4664332455yyygc654578eee'
      'eeedeeeeffffeeeffeeeee6634454yyy08554556deeefeeeeeeffffeeeffeeeee8c34343'
      'yyy074544468cdceeeeeeefffeeeefeeeeeed724349yyy054454556ddd8eeeeeefeeeeee'
      'eeeeeee4434345v88yyi785437768464feeefeeeeefeee5573343333s42g45yyi7865376'
      '4c455feeefeeeeeeeed6652352334r35321531yyj878dec62eefeeeef32fe4355543234'
      '1u25363863yyjc8eeed51eeeeeedf526c5545444334v154527641yyqefeeeeeffegeeeed'
      'c7368p1j26671c761g1yyneeeeeefeeegeeeedd63ceo1111h26760dd71g221yyj44ddeec'
      '7eecc4301edeed4q33343301c7c487c237855221yyg65c6eeeede6643g2eeee5q443675'
      '24ddc3eec66ed872432yy853437744454374i11q645446d86deee6eeec8eecc25321yx52'
      '22111111211d2w1121136424d8c6dd78487441yyi322111111122x275654688cceeeedec'
      '969c54121yyg543221112245x2858558dcdedeeedeee8ed8721yyj76a44344y1ee8c78dc'
      'eeedeeeddfffed873321yyhecedddd8y1eeedcdedefeeeddddeefeee8552yyi15ed12yh1'
      'eec87ceeeeeeddddedeeeec565111yy025e61yjeed646ddededddddddefeed57321yygac'
      'eyq2ddfdeddddddddfedc57521yyg47eyq1c7eeeddddddfeedde4764yyhee1yq277dddd'
      'eeddeecc8562532yyhee1yp1446dedeffdfec467541333yyhee1yp24435ceeecddec3653'
      'yymed1yp2443457d88cdd94624v36o8c8uee1yq332333366eedd2x1241n6c61tee1yr322'
      '11164eedd2w369d33k29cccce24qee1yx1cedee1w35ce431j199887c772j22iae1yyddde'
      'e1v17def7623h3389dd8eeee6j967g7d3yy1dd311v1cedec7334g24eeeedeeee8eh1deeg'
      'edeyy0de21w1cedd983331087eeeedeeeeae8h1eee6ced1yyde1x19eee774321133deeed'
      'eecfce8ieed75eeyy0ee1x17cee872121133g349dd8e7d7idec86dd1yyee1y25ee654121'
      '122113447755475icee96ee1yx1ee1y018d44212101j22101066i2edc8ce91yv19ee1y0'
      '14e46212101k2443156i1dee8dee1yv2edd1yhd14211g31l2215461ie837eeq656613y9'
      'fde1yh143321g41m224372ie855fep576d747x19eed1y122g3322s3244l1fen1dcdcd88e'
      'x1aeee1y123g22231r1365l18e1m6edddec8dx2cdedp1l5431i1141t6871k3edm4eeeeeed'
      'e856c46r4ed51od881j442j1131t6756k6eem4eeeeeede756755q15ee1o1dec2i1cd46yi'
      '399leeh996506ddeedeeeedce8cq1ee2o1eef7j6ee76yj58l1ee01898985eeeedefedd68'
      '43p1eed1n12eee2g244cdede1yi272lee8c79d8eceeedeeeeee8d45p1ee1n19efed1g142'
      '7dda831yi54lde84436588eeddeddedc6721p2e8n12defe8i16deedd53yi545k2e521345'
      '77fddddded8523q5e61m1eedeec1j9deeeedd11yg146k5eec47deeefdddddeeee6c2o6ce'
      '1m18eedfe82j48c7edc911yh24l8ee22c8ecfedeeddfd833pc41m18eeeefe7l115dede22'
      'yh131k1ee316cc8dfeedeee4544o8e1n1edddeee1ocddd451yh14ldd41565377fededc23'
      '3pc9n1eeeddeed1q505711yg13l2e4143425576551401p4e5m18eeeedeed1s34yj31l943'
      '11i113111rcen3eeedeedd7yyp511m1212q3ecndeeedee751yqd6e9u21k12357e1p5en1e'
      'eedeee821yn7c896dcedceq53l4eede1p7cn799ceecc51yo35442535665q241k2edda2o9'
      '95m158acefd731yn34214112231111p21l56981o11n576cde7321yo222111111111111j1'
      '111022m1331o11ndddede922ypaa63525687477743h1654203652l488n452m1cdedee861'
      'ys2c8dee947102298de8941018653me6m68n9eefec81yu8edeeee6d2145eeeeef4213ec9'
      '5meemdcn9feef61ywecedided8eefe852267fde6m2e9lecmdeef311yydd1ideeaeded642'
      '277eeeo8eld9meeee2yynded7dcc62235ddfeqcdk751k8eee1yyo9ed9dcd5g3789d9q242'
      'j341j17d91yyrc513f878cfd9fer34j441j4ec1yyu14ec58dedefer152i541i35d2yyv6e'
      'ee45deeeeeer631h542i7e61yyvcdee538eeeeee1r89h543h2c81yyv1eeee8e6deeeeedr'
      '68h445h896yyv21edec8d649ceee7r162g34h3891yyv65eee6c86538cde71r62g4410185'
      '5yyw538886561g668c61r32g13g2521yyw112221k13961s1h10252yyy10111l12631y12y'
      'yy01111g11j1a21t1g11211yyy3121011211h1d31t2g122yyy03847122h11101e6u10125'
      '3yyy47856332i2211e4u113571yyy8c9987l165e8v3dc6yyy0ced99cm78e9v7ee1yyy08e'
      'edo28e9v4eeyyygcd86p3c6u22d7yyygef7q1e82s1eed1yyyeefer1c76s1ebe1yyyeeecq'
      '23aca1r1ee2yyy0ee7p6758ede9r1ed1yyy0ed8p7759edee1q2e2yyj1d97d56meeeco685'
      '769eeef1q9e1yy011111d97c4521keeedo77788cdeff1p1ee1yy02364cfeeeeedee9ied7'
      '1n2565601eefe1p3feyy014487dfeefefceedd810651o335jded1p4d1yy1113aaceeeeef'
      'ede98941541o1l598q76yx5811259cdeeeeeecc1101cc84y21q91yx5c1225fdddeeefedc'
      'i6ec6y44p1cx1574u6891236dddde31211k2deyeeo24dvd85883u68c1326dddde1peeyee'
      '1n37dt48ec5cd3t487c021299dde1pfei24r1ef1n7d1r18ede847u1487c022397ceeqee1'
      'idc5p1ef1neer1cceeec48u6597c12112111r1f6i3eeee1m1ff1m8eeq1eeeeee92v5699d'
      '13g1u1e8jedee81mfe1meeep1eefedeedw12211yg83k2ed9a2l36n171o13edef941x1221'
      '1yg841kdeac31k12n18o124edee81y111yi534k16dfdd1k51m24o1eee811y02111yi158l'
      '1efff21j71l143n12edd1yh211yk561l16efa6jc8l251n8881yj211yk7a1m2eefd1iedl3'
      '4n1ee1r1111yw466ncefee1h8d1k14m1dd9q66747711yu152n7deea1h194k12m5ed1p135'
      '5376411yu762i1211379c98idak21l17c1p156677c9c422yt394g1234223469cc9hee1j42'
      'k1689p12677eefefd6c1yt781062eedc77657895hd9i331k7961q1456feeeee7c3yt8e21'
      'a4ddfeed6738d6hec1h763kde5r2455fddyygccaeeededec676387h3d7h86k1dd1q13786'
      'ddeyygeeddddeeefe5585864he9hc7j1cedq1238678deyyh6deddeeecc7447c59hdag1d7'
      'j3ee1p1ed8edc78eyyh5eeeeeefce8955c5e1geeg1ecj9fd1o14feffeee8eyyi7eeeeee9'
      '82269d7eche903d7i1af1o1eeeeefed613yyi2edddfecdg7dedfehfd48e7i1de1o1eeeee'
      'eedyym23eee51j23792g135482i254n156eda811yyp26653l18841g288d3h1221m236655'
      '42yys4532m3787g2ddf81g245m18cc81yyw122n166201cef7h121l4473yyyg332n572118'
      'ee7h11m3d1yyyi221n2972dddd1g2l231yyyk122n1dd5aded1g5k134yyym12n4deaeeee2'
      '011k3yys15eeddeece351i121h271259cdeeee1l312yyp48d27eeddeeee7c5d5h23h2e97'
      'ceeceeee3k35l1eeyy088967168eedeeee9d9ed1g151012ea9dee8eeee511111667k19e1'
      'yy6776431124c8eeeedfeee5h12226eedeee6dfef37ea9881k1aeeyyr125dddeee92h154'
      '6edddee11edd26dcd85j183ee1yyt1daeeefc87h2edddea81gdee19fed6i19ce6aeyyv49'
      'eeefd98h2eeddd96h2fe07de93h129ce571yyw5ceffeee1g1d2de32i16c01141101648ed'
      'e21yyy5efeedd11g55dd22j48g12111263add81yyy017dec9d211g1121l5i2262212111y'
      'yx38429ee8ce211h14l29h167a52yyy011123222d52351123h71k37g2522154yyy143222'
      '111123121123h621j1201232102321yyu4326321j131110131g321k102221h1267yyr365'
      '4221m52i1110131k1021k2382yyq132211n4j1431021k111m13731yym112221p3k111g1k'
      '11o12221yyl222211p2l11211k13p12211yyk2322yg431l12r22431yyh112yj211l21r13'
      '851yyyp11l21s13532yyyp1l11t125521yyyn111j11v23551yyyn11j12w1ce71yyyn2k21'
      'x1521yyym11j31y0522yyys221yyyyw11yyyyw11yq';
}
