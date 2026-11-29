import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Shared constants for the 5-Act 1,280-point 3D ASCII/Bitmap engine
/// and interactive underwater shark.
abstract final class AsciiEngineConstants {
  static const int numScenes = 5;
  static const int pointCount = 1280;
  static const double cell = 8.2;
  static const String densityRamp = r'.,:;~!/|(){}[]?1750dSX%968W#@';
  static const List<String> waterGlyphs = <String>[
    '*',
    'o',
    '°',
    '~',
    ':',
    '·',
  ];
  static const double goldenAngle = 137.507764;

  static const List<List<int>> bayer4 = <List<int>>[
    <int>[0, 8, 2, 10],
    <int>[12, 4, 14, 6],
    <int>[3, 11, 1, 9],
    <int>[15, 7, 13, 5],
  ];
}

/// Adaptive theme tokens for Bitmap Light & Ocean Dark rendering.
@immutable
class AsciiEnginePalette {
  const AsciiEnginePalette({
    required this.isDark,
    required this.frameBg,
    required this.surface1,
    required this.surface2,
    required this.surfaceGlass,
    required this.hairline,
    required this.hairlineStrong,
    required this.textStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ctaBg,
    required this.ctaFg,
    required this.ctaTrackBg,
    required this.ctaTrackBorder,
    required this.segBg,
    required this.segPill,
    required this.segPillBorder,
    required this.washAlpha,
    required this.signalCyan,
    required this.signalAmber,
    required this.signalAmberBg,
    required this.signalEmerald,
    required this.signalEmeraldBg,
  });

  final bool isDark;
  final Color frameBg;
  final Color surface1;
  final Color surface2;
  final Color surfaceGlass;
  final Color hairline;
  final Color hairlineStrong;
  final Color textStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color ctaBg;
  final Color ctaFg;
  final Color ctaTrackBg;
  final Color ctaTrackBorder;
  final Color segBg;
  final Color segPill;
  final Color segPillBorder;
  final double washAlpha;
  final Color signalCyan;
  final Color signalAmber;
  final Color signalAmberBg;
  final Color signalEmerald;
  final Color signalEmeraldBg;

  static const AsciiEnginePalette light = AsciiEnginePalette(
    isDark: false,
    frameBg: Color(0xFFFAFBFD),
    surface1: Color(0xFFFFFFFF),
    surface2: Color(0xFFEFF1F7),
    surfaceGlass: Color(0xCCFFFFFF),
    hairline: Color(0x170F172A),
    hairlineStrong: Color(0x2B0F172A),
    textStrong: Color(0xFF111318),
    textPrimary: Color(0xFF262B36),
    textSecondary: Color(0xFF61697C),
    textMuted: Color(0xFF8E96A8),
    ctaBg: Color(0xFF13151B),
    ctaFg: Color(0xFFFFFFFF),
    ctaTrackBg: Color(0x13111318),
    ctaTrackBorder: Color(0x1C111318),
    segBg: Color(0x110F172A),
    segPill: Color(0xFFFFFFFF),
    segPillBorder: Color(0x1A0F172A),
    washAlpha: 0.15,
    signalCyan: Color(0xFF0284C7),
    signalAmber: Color(0xFFD97706),
    signalAmberBg: Color(0x26F59E0B),
    signalEmerald: Color(0xFF059669),
    signalEmeraldBg: Color(0x2410B981),
  );

  static const AsciiEnginePalette dark = AsciiEnginePalette(
    isDark: true,
    frameBg: Color(0xFF060A14),
    surface1: Color(0xFF0F1624),
    surface2: Color(0xFF172033),
    surfaceGlass: Color(0xAD0E1624),
    hairline: Color(0x1FBAE6FD),
    hairlineStrong: Color(0x3DBAE6FD),
    textStrong: Color(0xFFF4F7FC),
    textPrimary: Color(0xFFD4DEEB),
    textSecondary: Color(0xFF8698B2),
    textMuted: Color(0xFF566882),
    ctaBg: Color(0xFFF4F7FC),
    ctaFg: Color(0xFF070B14),
    ctaTrackBg: Color(0x17FFFFFF),
    ctaTrackBorder: Color(0x24FFFFFF),
    segBg: Color(0x14FFFFFF),
    segPill: Color(0x2BFFFFFF),
    segPillBorder: Color(0x33FFFFFF),
    washAlpha: 0.28,
    signalCyan: Color(0xFF38BDF8),
    signalAmber: Color(0xFFFBBF24),
    signalAmberBg: Color(0x29FBBF24),
    signalEmerald: Color(0xFF34D399),
    signalEmeraldBg: Color(0x2934D399),
  );

  static AsciiEnginePalette of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;
}

@pragma('vm:prefer-inline')
double asciiClamp(double v, double lo, double hi) =>
    v < lo ? lo : (v > hi ? hi : v);

@pragma('vm:prefer-inline')
double asciiLerp(double a, double b, double t) => a + (b - a) * t;

@pragma('vm:prefer-inline')
double asciiSmoothstep(double e0, double e1, double x) {
  final t = asciiClamp((x - e0) / (e1 - e0), 0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

/// Converts HSL (`h` in `[0..360]`, `s` in `[0..1]`, `l` in `[0..1]`) to packed
/// 24-bit RGB (`(r << 16) | (g << 8) | b`).
int hslToPackedRgb(double h, double s, double l) {
  final hh = ((h % 360.0) + 360.0) % 360.0;
  final c = (1.0 - (2.0 * l - 1.0).abs()) * s;
  final x = c * (1.0 - (((hh / 60.0) % 2.0) - 1.0).abs());
  final m = l - c * 0.5;
  double r1 = 0, g1 = 0, b1 = 0;
  if (hh < 60.0) {
    r1 = c;
    g1 = x;
  } else if (hh < 120.0) {
    r1 = x;
    g1 = c;
  } else if (hh < 180.0) {
    g1 = c;
    b1 = x;
  } else if (hh < 240.0) {
    g1 = x;
    b1 = c;
  } else if (hh < 300.0) {
    r1 = x;
    b1 = c;
  } else {
    r1 = c;
    b1 = x;
  }
  final r = ((r1 + m) * 255.0).round().clamp(0, 255);
  final g = ((g1 + m) * 255.0).round().clamp(0, 255);
  final b = ((b1 + m) * 255.0).round().clamp(0, 255);
  return (r << 16) | (g << 8) | b;
}

/// Exact 32-bit unsigned Mulberry32 PRNG matching the JavaScript reference.
class Mulberry32 {
  Mulberry32(int seed) : _a = seed & 0xFFFFFFFF;

  int _a;

  static int _imul32(int a, int b) {
    final ah = (a >>> 16) & 0xFFFF;
    final al = a & 0xFFFF;
    final bh = (b >>> 16) & 0xFFFF;
    final bl = b & 0xFFFF;
    return ((al * bl) + (((ah * bl + al * bh) & 0xFFFF) << 16)) & 0xFFFFFFFF;
  }

  double nextDouble() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _imul32(_a ^ (_a >>> 15), 1 | _a);
    t = (t + _imul32(t ^ (t >>> 7), 61 | t)) ^ t;
    t &= 0xFFFFFFFF;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296.0;
  }
}

/// 3D Perlin gradient noise used by Slide 4's living voice spectrum.
abstract final class GradNoise3D {
  static const List<List<int>> _grad3 = <List<int>>[
    <int>[1, 1, 0],
    <int>[-1, 1, 0],
    <int>[1, -1, 0],
    <int>[-1, -1, 0],
    <int>[1, 0, 1],
    <int>[-1, 0, 1],
    <int>[1, 0, -1],
    <int>[-1, 0, -1],
    <int>[0, 1, 1],
    <int>[0, -1, 1],
    <int>[0, 1, -1],
    <int>[0, -1, -1],
  ];

  @pragma('vm:prefer-inline')
  static double _fade(double t) => t * t * t * (t * (t * 6.0 - 15.0) + 10.0);

  static Uint8List buildPermTable(Mulberry32 rng) {
    final p = Uint8List(256);
    for (var i = 0; i < 256; i++) {
      p[i] = i;
    }
    for (var j = 255; j > 0; j--) {
      final k = (rng.nextDouble() * (j + 1)).floor();
      final tmp = p[j];
      p[j] = p[k];
      p[k] = tmp;
    }
    final perm = Uint8List(512);
    for (var m = 0; m < 512; m++) {
      perm[m] = p[m & 255];
    }
    return perm;
  }

  @pragma('vm:prefer-inline')
  static double _dot(int h, double dx, double dy, double dz) {
    final g = _grad3[h % 12];
    return g[0] * dx + g[1] * dy + g[2] * dz;
  }

  static double sample(double x, double y, double z, Uint8List perm) {
    final xFloor = x.floorToDouble();
    final yFloor = y.floorToDouble();
    final zFloor = z.floorToDouble();
    final ix = xFloor.toInt() & 255;
    final iy = yFloor.toInt() & 255;
    final iz = zFloor.toInt() & 255;
    final xf = x - xFloor;
    final yf = y - yFloor;
    final zf = z - zFloor;
    final u = _fade(xf);
    final v = _fade(yf);
    final w = _fade(zf);

    final a = perm[ix] + iy;
    final aa = perm[a] + iz;
    final ab = perm[a + 1] + iz;
    final b = perm[ix + 1] + iy;
    final ba = perm[b] + iz;
    final bb = perm[b + 1] + iz;

    final x1 = asciiLerp(
      _dot(perm[aa], xf, yf, zf),
      _dot(perm[ba], xf - 1.0, yf, zf),
      u,
    );
    final x2 = asciiLerp(
      _dot(perm[ab], xf, yf - 1.0, zf),
      _dot(perm[bb], xf - 1.0, yf - 1.0, zf),
      u,
    );
    final x3 = asciiLerp(
      _dot(perm[aa + 1], xf, yf, zf - 1.0),
      _dot(perm[ba + 1], xf - 1.0, yf, zf - 1.0),
      u,
    );
    final x4 = asciiLerp(
      _dot(perm[ab + 1], xf, yf - 1.0, zf - 1.0),
      _dot(perm[bb + 1], xf - 1.0, yf - 1.0, zf - 1.0),
      u,
    );
    return asciiLerp(asciiLerp(x1, x2, v), asciiLerp(x3, x4, v), w);
  }
}

/// Dynamic 4-hue 3D Perlin spectrum for Slide 4 ("Speak naturally. Shape personas.").
class VoiceSpectrumPalette {
  VoiceSpectrumPalette({
    required this.hues,
    required this.anchorR,
    required this.anchorG,
    required this.anchorB,
    required this.perm,
    required this.ox,
    required this.oy,
    required this.vx,
    required this.vy,
    required this.zSpeed,
    this.pulseAge = 0.0,
  });

  factory VoiceSpectrumPalette.fromSeed(int seedUint32, double baseHue) {
    final rng = Mulberry32(seedUint32);
    final stepDeg = 54.0 + rng.nextDouble() * 34.0;
    final dir = rng.nextDouble() > 0.5 ? 1.0 : -1.0;
    final hues = <double>[
      (baseHue + 360.0) % 360.0,
      (baseHue + dir * stepDeg + 360.0) % 360.0,
      (baseHue + dir * stepDeg * 2.0 + 360.0) % 360.0,
      (baseHue + dir * AsciiEngineConstants.goldenAngle + 360.0) % 360.0,
    ];
    final anchorPacked = hslToPackedRgb(hues[1], 0.84, 0.56);
    return VoiceSpectrumPalette(
      hues: hues,
      anchorR: (anchorPacked >> 16) & 0xFF,
      anchorG: (anchorPacked >> 8) & 0xFF,
      anchorB: anchorPacked & 0xFF,
      perm: GradNoise3D.buildPermTable(rng),
      ox: rng.nextDouble() * 40.0,
      oy: rng.nextDouble() * 40.0,
      vx: (0.28 + rng.nextDouble() * 0.14) *
          (rng.nextDouble() > 0.5 ? 1.0 : -1.0),
      vy: (0.14 + rng.nextDouble() * 0.10) *
          (rng.nextDouble() > 0.5 ? 1.0 : -1.0),
      zSpeed: 0.46 + rng.nextDouble() * 0.16,
      pulseAge: 0.0,
    );
  }

  final List<double> hues;
  final int anchorR;
  final int anchorG;
  final int anchorB;
  final Uint8List perm;
  final double ox;
  final double oy;
  final double vx;
  final double vy;
  final double zSpeed;
  double pulseAge;

  /// Returns packed 24-bit RGB `(r << 16) | (g << 8) | b`.
  int sampleCellPackedRgb(
    double nx,
    double ny,
    double density,
    double timeSec,
    bool isDark,
  ) {
    final tHoriz = asciiClamp((nx + 1.0) * 0.5, 0.0, 1.0);
    final dx = timeSec * vx;
    final dy = timeSec * vy;
    final tz = timeSec * zSpeed;
    final n1 = GradNoise3D.sample(
      ox + nx * 2.1 + dx,
      oy + ny * 1.9 + dy,
      tz,
      perm,
    );
    final n2 = GradNoise3D.sample(
      ox + 13.7 + nx * 4.0 - dx * 0.6,
      oy + 8.3 + ny * 3.6 + dy * 0.5,
      tz * 1.35,
      perm,
    );
    final nMix = n1 * 0.72 + n2 * 0.28;

    var pulseBoost = 0.0;
    if (pulseAge < 1.15) {
      final rad = math.sqrt(nx * nx + (ny * 0.75) * (ny * 0.75));
      final front = pulseAge * 1.45;
      final diff = (rad - front) * 4.8;
      pulseBoost = math.exp(-(diff * diff)) * (1.0 - pulseAge / 1.15);
    }

    final spanPos = asciiClamp(tHoriz + nMix * 0.28, 0.0, 0.999) * 3.0;
    final idx0 = spanPos.floor();
    final idx1 = math.min(3, idx0 + 1);
    final frac = spanPos - idx0;
    final h0 = hues[idx0];
    final h1 = hues[idx1];
    final dh = ((h1 - h0 + 540.0) % 360.0) - 180.0;
    final hue =
        (h0 + dh * frac + n2 * 26.0 + pulseBoost * 32.0 + 360.0) % 360.0;

    if (!isDark) {
      final satL =
          asciiClamp(0.84 + density * 0.10 + pulseBoost * 0.08, 0.78, 0.98);
      final litL =
          asciiClamp(0.54 - density * 0.14 + pulseBoost * 0.08, 0.34, 0.62);
      return hslToPackedRgb(hue, satL, litL);
    } else {
      final satDrop = density > 0.84 ? (density - 0.84) * 1.4 : 0.0;
      final satD = asciiClamp(0.90 + pulseBoost * 0.08 - satDrop, 0.65, 1.0);
      final litD =
          asciiClamp(0.50 + density * 0.30 + pulseBoost * 0.14, 0.46, 0.88);
      return hslToPackedRgb(hue, satD, litD);
    }
  }
}

/// Signed distance to a 2D triangle `(ax,ay)-(bx,by)-(cx,cy)`.
double sdTri(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
) {
  final e0x = bx - ax, e0y = by - ay;
  final e1x = cx - bx, e1y = cy - by;
  final e2x = ax - cx, e2y = ay - cy;
  final v0x = px - ax, v0y = py - ay;
  final v1x = px - bx, v1y = py - by;
  final v2x = px - cx, v2y = py - cy;
  final c0 = asciiClamp(
    (v0x * e0x + v0y * e0y) / (e0x * e0x + e0y * e0y),
    0.0,
    1.0,
  );
  final c1 = asciiClamp(
    (v1x * e1x + v1y * e1y) / (e1x * e1x + e1y * e1y),
    0.0,
    1.0,
  );
  final c2 = asciiClamp(
    (v2x * e2x + v2y * e2y) / (e2x * e2x + e2y * e2y),
    0.0,
    1.0,
  );
  final p0x = v0x - e0x * c0, p0y = v0y - e0y * c0;
  final p1x = v1x - e1x * c1, p1y = v1y - e1y * c1;
  final p2x = v2x - e2x * c2, p2y = v2y - e2y * c2;
  final d0 = p0x * p0x + p0y * p0y;
  final d1 = p1x * p1x + p1y * p1y;
  final d2 = p2x * p2x + p2y * p2y;
  final s = (e0x * e2y - e0y * e2x) >= 0.0 ? 1.0 : -1.0;
  final s0 = s * (v0x * e0y - v0y * e0x);
  final s1 = s * (v1x * e1y - v1y * e1x);
  final s2 = s * (v2x * e2y - v2y * e2x);
  final minS = math.min(s0, math.min(s1, s2));
  final minD = math.min(d0, math.min(d1, d2));
  return -math.sqrt(minD) * (minS >= 0.0 ? 1.0 : -1.0);
}

/// Top-down hydrodynamic shark SDF (snout at `u ≈ -0.96`, tail tips at `u ≈ +1.28`).
double sharkStaticSdf(double u, double v) {
  final p = asciiClamp((u + 0.94) / 1.92, 0.0, 1.0);
  final halfW = p < 0.27
      ? math.pow(p / 0.27, 0.56).toDouble() * 0.24
      : 0.24 * math.pow(1.0 - (p - 0.27) / 0.73, 1.35).toDouble() + 0.034;
  var d = v.abs() - halfW;
  if (u < -0.94) {
    final dv = math.max(0.0, v.abs() - 0.02);
    d = math.sqrt((u + 0.94) * (u + 0.94) + dv * dv) - 0.02;
  }
  if (u > 0.98) {
    final dv = math.max(0.0, v.abs() - 0.03);
    d = math.sqrt((u - 0.98) * (u - 0.98) + dv * dv) - 0.03;
  }
  // Swept pectoral fins
  d = math.min(d, sdTri(u, v, -0.42, 0.13, 0.08, 0.72, 0.11, 0.10));
  d = math.min(d, sdTri(u, v, -0.42, -0.13, 0.08, -0.72, 0.11, -0.10));
  // Pelvic fins
  d = math.min(d, sdTri(u, v, 0.22, 0.07, 0.46, 0.30, 0.48, 0.05));
  d = math.min(d, sdTri(u, v, 0.22, -0.07, 0.46, -0.30, 0.48, -0.05));
  // Asymmetric crescent caudal tail fin
  d = math.min(d, sdTri(u, v, 0.85, 0.02, 1.28, 0.36, 1.08, 0.0));
  d = math.min(d, sdTri(u, v, 0.87, -0.02, 1.18, -0.24, 1.05, 0.0));
  return d;
}
