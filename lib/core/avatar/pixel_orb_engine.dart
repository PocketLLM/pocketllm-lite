import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'pixel_orb_seed.dart';

/// How lively an orb is: from frozen to streaming.
enum PixelOrbMotion {
  /// Frozen on its seed frame. Costs nothing after the first paint.
  staticFrame,

  /// Slow, hypnotic drift. The resting state of an active persona.
  calm,

  /// Faster internal evolution with a slow orbiting glow: reasoning, tools.
  thinking,

  /// Energetic diagonal drift while tokens stream.
  streaming,

  /// A gentle radial breathing wave during voice input.
  voice,
}

/// The target values a [PixelOrbMotion] eases towards. The widget animates
/// from the current values to these, so changing motion never makes the orb
/// jump.
class PixelOrbMotionProfile {
  const PixelOrbMotionProfile({
    required this.speed,
    this.think = 0,
    this.voice = 0,
    this.stream = 0,
  });

  /// How fast time advances (1 = calm).
  final double speed;

  /// Strength of the orbiting "thinking" glow, 0 to 1.
  final double think;

  /// Strength of the radial "voice" wave, 0 to 1.
  final double voice;

  /// Strength of the extra diagonal drift, 0 to 1.
  final double stream;

  static PixelOrbMotionProfile of(PixelOrbMotion motion) {
    switch (motion) {
      case PixelOrbMotion.staticFrame:
        return const PixelOrbMotionProfile(speed: 0);
      case PixelOrbMotion.calm:
        return const PixelOrbMotionProfile(speed: 1);
      case PixelOrbMotion.thinking:
        return const PixelOrbMotionProfile(speed: 2.15, think: 1);
      case PixelOrbMotion.streaming:
        return const PixelOrbMotionProfile(speed: 1.75, stream: 1);
      case PixelOrbMotion.voice:
        return const PixelOrbMotionProfile(speed: 1.4, voice: 1);
    }
  }
}

/// Immutable visual DNA derived deterministically from a seed.
class PixelOrbGenome {
  const PixelOrbGenome({
    required this.seed,
    required this.seedInt,
    required this.baseHue,
    required this.shiftDir,
    required this.hueSpread,
    required this.stopsH,
    required this.stopsS,
    required this.stopsL,
    required this.accentColor,
    required this.glowColor,
    required this.driftVx,
    required this.driftVy,
    required this.zSpeed,
    required this.ox,
    required this.oy,
    required this.hueOx,
    required this.hueOy,
    required this.perm,
  });

  final String seed;
  final int seedInt;
  final double baseHue;
  final double shiftDir;
  final double hueSpread;

  /// Five perceptual HSL ramp stops, stored flat for fast lookup.
  final Float32List stopsH;
  final Float32List stopsS;
  final Float32List stopsL;

  /// A vibrant colour for active borders, status dots and swarm links.
  final Color accentColor;

  /// A soft translucent glow in the orb's core hue.
  final Color glowColor;

  final double driftVx;
  final double driftVy;
  final double zSpeed;
  final double ox;
  final double oy;
  final double hueOx;
  final double hueOy;
  final Uint8List perm;
}

/// Turns a seed and a moment in time into crisp mosaic pixels.
class PixelOrbEngine {
  PixelOrbEngine._();

  static const int _maxCacheEntries = 256;
  static final LinkedHashMap<String, PixelOrbGenome> _cache =
      LinkedHashMap<String, PixelOrbGenome>();

  /// Number of genomes currently cached (for tests).
  static int get cacheSize => _cache.length;

  /// Resolves, and caches, the genome for [seed], or for [fallbackKey] when
  /// the seed is missing.
  static PixelOrbGenome genomeFor(String? seed,
      {String fallbackKey = 'agent'}) {
    final resolved = (seed != null && seed.isNotEmpty)
        ? seed
        : PixelOrbSeedGenerator.fromLegacyKey(fallbackKey);

    final cached = _cache.remove(resolved);
    if (cached != null) {
      _cache[resolved] = cached; // refresh LRU order
      return cached;
    }

    final built = _buildGenome(resolved);
    if (_cache.length >= _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[resolved] = built;
    return built;
  }

  /// The accent colour of an orb, to match chips, borders and badges to it.
  static Color accentColor(String? seed, {String fallbackKey = 'agent'}) =>
      genomeFor(seed, fallbackKey: fallbackKey).accentColor;

  static PixelOrbGenome _buildGenome(String seedStr) {
    final seedInt = PixelOrbSeedGenerator.parseSeed(seedStr);
    final rng = Mulberry32(seedInt);

    final baseHue = rng.next() * 360.0;
    final shiftDir = rng.next() > 0.5 ? 1.0 : -1.0;
    final hueSpread = 52.0 + rng.next() * 44.0;

    final stopsH = Float32List.fromList([
      baseHue - shiftDir * hueSpread * 0.44,
      baseHue - shiftDir * hueSpread * 0.12,
      baseHue + shiftDir * hueSpread * 0.24,
      baseHue + shiftDir * hueSpread * 0.58,
      baseHue + shiftDir * hueSpread * 0.82,
    ]);

    final stopsS = Float32List.fromList([
      0.72 + rng.next() * 0.14,
      0.80 + rng.next() * 0.12,
      0.86 + rng.next() * 0.10,
      0.90 + rng.next() * 0.09,
      0.86 + rng.next() * 0.14,
    ]);

    final stopsL = Float32List.fromList([
      0.14 + rng.next() * 0.05,
      0.31 + rng.next() * 0.06,
      0.49 + rng.next() * 0.06,
      0.65 + rng.next() * 0.07,
      0.86 + rng.next() * 0.07,
    ]);

    final accentArgb = hslToArgb(stopsH[2], stopsS[2], stopsL[2]);
    final accent = Color(accentArgb);
    final glow = Color((0x85 << 24) | (accentArgb & 0x00FFFFFF));

    final driftAngle = rng.next() * math.pi * 2.0;
    final driftSpeed = 0.14 + rng.next() * 0.08;
    final zSpeed = 0.34 + rng.next() * 0.14;
    final ox = rng.next() * 40.0;
    final oy = rng.next() * 40.0;
    final hueOx = ox + 17.3 + rng.next() * 15.0;
    final hueOy = oy + 29.7 + rng.next() * 15.0;

    return PixelOrbGenome(
      seed: seedStr,
      seedInt: seedInt,
      baseHue: baseHue,
      shiftDir: shiftDir,
      hueSpread: hueSpread,
      stopsH: stopsH,
      stopsS: stopsS,
      stopsL: stopsL,
      accentColor: accent,
      glowColor: glow,
      driftVx: math.cos(driftAngle) * driftSpeed,
      driftVy: math.sin(driftAngle) * driftSpeed,
      zSpeed: zSpeed,
      ox: ox,
      oy: oy,
      hueOx: hueOx,
      hueOy: hueOy,
      perm: _buildPermTable(rng),
    );
  }

  static Uint8List _buildPermTable(Mulberry32 rng) {
    final p = Uint8List(256);
    for (var i = 0; i < 256; i++) {
      p[i] = i;
    }
    for (var i = 255; i > 0; i--) {
      final j = (rng.next() * (i + 1)).floor();
      final tmp = p[i];
      p[i] = p[j];
      p[j] = tmp;
    }
    final perm = Uint8List(512);
    for (var i = 0; i < 512; i++) {
      perm[i] = p[i & 255];
    }
    return perm;
  }

  /// Allocation-free HSL to 0xFFRRGGBB.
  static int hslToArgb(double h, double s, double l) {
    final hue = (((h % 360.0) + 360.0) % 360.0) / 360.0;
    final sat = s.clamp(0.0, 1.0);
    final lig = l.clamp(0.0, 1.0);

    if (sat == 0.0) {
      final g = (lig * 255.0).round() & 0xFF;
      return 0xFF000000 | (g << 16) | (g << 8) | g;
    }

    final q = lig < 0.5 ? lig * (1.0 + sat) : lig + sat - lig * sat;
    final p = 2.0 * lig - q;

    final r = (_hue2rgb(p, q, hue + 1.0 / 3.0) * 255.0).round() & 0xFF;
    final g = (_hue2rgb(p, q, hue) * 255.0).round() & 0xFF;
    final b = (_hue2rgb(p, q, hue - 1.0 / 3.0) * 255.0).round() & 0xFF;
    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }

  static double _hue2rgb(double p, double q, double t) {
    var tt = t;
    if (tt < 0.0) tt += 1.0;
    if (tt > 1.0) tt -= 1.0;
    if (tt < 1.0 / 6.0) return p + (q - p) * 6.0 * tt;
    if (tt < 0.5) return q;
    if (tt < 2.0 / 3.0) return p + (q - p) * (2.0 / 3.0 - tt) * 6.0;
    return p;
  }

  static double _fade(double t) => t * t * t * (t * (t * 6.0 - 15.0) + 10.0);

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static double _gradDot(int hash, double x, double y, double z) {
    switch (hash % 12) {
      case 0:
        return x + y;
      case 1:
        return -x + y;
      case 2:
        return x - y;
      case 3:
        return -x - y;
      case 4:
        return x + z;
      case 5:
        return -x + z;
      case 6:
        return x - z;
      case 7:
        return -x - z;
      case 8:
        return y + z;
      case 9:
        return -y + z;
      case 10:
        return y - z;
      default:
        return -y - z;
    }
  }

  /// Continuous 3D gradient noise (Perlin style) for the drifting mosaic.
  static double gradNoise3D(double x, double y, double z, Uint8List perm) {
    final xi = x.floor();
    final yi = y.floor();
    final zi = z.floor();

    final xx = xi & 255;
    final yy = yi & 255;
    final zz = zi & 255;

    final xf = x - xi;
    final yf = y - yi;
    final zf = z - zi;

    final u = _fade(xf);
    final v = _fade(yf);
    final w = _fade(zf);

    final a = perm[xx] + yy;
    final aa = perm[a] + zz;
    final ab = perm[a + 1] + zz;
    final b = perm[xx + 1] + yy;
    final ba = perm[b] + zz;
    final bb = perm[b + 1] + zz;

    final x1 = _lerp(
        _gradDot(perm[aa], xf, yf, zf), _gradDot(perm[ba], xf - 1, yf, zf), u);
    final x2 = _lerp(_gradDot(perm[ab], xf, yf - 1, zf),
        _gradDot(perm[bb], xf - 1, yf - 1, zf), u);
    final y1 = _lerp(x1, x2, v);

    final x3 = _lerp(_gradDot(perm[aa + 1], xf, yf, zf - 1),
        _gradDot(perm[ba + 1], xf - 1, yf, zf - 1), u);
    final x4 = _lerp(_gradDot(perm[ab + 1], xf, yf - 1, zf - 1),
        _gradDot(perm[bb + 1], xf - 1, yf - 1, zf - 1), u);
    final y2 = _lerp(x3, x4, v);

    return _lerp(y1, y2, w);
  }
}

double _dist(double dx, double dy) => math.sqrt(dx * dx + dy * dy);

/// Per-painter frame solver with pre-allocated typed arrays, so animating at
/// 60 to 120 fps causes almost no garbage-collection churn.
class PixelOrbFrameBuffer {
  PixelOrbFrameBuffer(this.gridSize)
      : _lumRaw = Float32List(gridSize * gridSize),
        _hueNoise = Float32List(gridSize * gridSize),
        argbPixels = Uint32List(gridSize * gridSize);

  int gridSize;
  Float32List _lumRaw;
  Float32List _hueNoise;
  Uint32List argbPixels;

  void ensureGridSize(int size) {
    if (gridSize == size) return;
    gridSize = size;
    final count = size * size;
    _lumRaw = Float32List(count);
    _hueNoise = Float32List(count);
    argbPixels = Uint32List(count);
  }

  /// Fills [argbPixels] with the N by N grid for one moment.
  ///
  /// [timeSec] is the orb's own clock, already advanced at the current speed,
  /// so it never jumps when the motion changes. [thinkMix], [voiceMix] and
  /// [streamMix] (0 to 1) blend the activity effects in and out; [streamPhase]
  /// is the running integral of [streamMix], which keeps the diagonal drift
  /// continuous as it fades.
  void solve({
    required PixelOrbGenome genome,
    required double timeSec,
    double thinkMix = 0,
    double voiceMix = 0,
    double streamMix = 0,
    double streamPhase = 0,
    double pulseAge = 99.0,
    double pulseX = 0.5,
    double pulseY = 0.5,
  }) {
    final g = gridSize;
    final count = g * g;
    final perm = genome.perm;

    final scale1 = 2.65 / g;
    final scale2 = 5.40 / g;
    final hueScale = 2.15 / g;

    final t = timeSec;
    final dx = t * genome.driftVx - streamPhase * 0.28;
    final dy = t * genome.driftVy - streamPhase * 0.16;
    final tz = t * genome.zSpeed;
    final tzHue = t * (genome.zSpeed * 0.72) + 7.4;

    final hasPulse = pulseAge < 1.1;
    final pulseRad = pulseAge * 1.25;
    final pulseFade = hasPulse ? math.max(0.0, 1.0 - pulseAge / 1.1) : 0.0;

    var frameMin = double.infinity;
    var frameMax = double.negativeInfinity;
    final seedMask = genome.seedInt & 1023;

    for (var gy = 0; gy < g; gy++) {
      final ny = (gy + 0.5) / g;
      final rowOff = gy * g;

      for (var gx = 0; gx < g; gx++) {
        final nx = (gx + 0.5) / g;

        final n1 = PixelOrbEngine.gradNoise3D(
          genome.ox + gx * scale1 + dx,
          genome.oy + gy * scale1 + dy,
          tz,
          perm,
        );
        final n2 = PixelOrbEngine.gradNoise3D(
          genome.ox + 11.3 + gx * scale2 - dx * 0.6,
          genome.oy + 5.7 + gy * scale2 + dy * 0.6,
          tz * 1.35,
          perm,
        );

        final rawHash =
            math.sin((gx + 1) * 12.9898 + (gy + 1) * 78.233 + seedMask) *
                43758.5453;
        final cf = rawHash - rawHash.floorToDouble();
        final tileBreathe =
            math.sin(t * (0.55 + cf * 0.45) + cf * math.pi * 2.0) * 0.085 +
                (cf - 0.5) * 0.14;

        var v = n1 * 0.76 + n2 * 0.36 + tileBreathe;

        var hShift = PixelOrbEngine.gradNoise3D(
          genome.hueOx + gx * hueScale - dx * 0.5,
          genome.hueOy + gy * hueScale - dy * 0.4,
          tzHue,
          perm,
        );

        // Activity signatures that keep the clean mosaic look.
        if (voiceMix > 0.001) {
          final distC = _dist(nx - 0.5, ny - 0.5);
          v += math.sin(distC * 16.0 - t * 5.2) *
              (1.0 - distC) *
              0.28 *
              voiceMix;
        }
        if (thinkMix > 0.001) {
          final ang = math.atan2(ny - 0.5, nx - 0.5);
          final distC = _dist(nx - 0.5, ny - 0.5);
          final ring = math.exp(-math.pow(distC - 0.30, 2) * 26.0);
          v += math.cos(ang - t * 3.0) * ring * 0.30 * thinkMix;
        }

        if (hasPulse) {
          final pd = _dist(nx - pulseX, ny - pulseY);
          final ring =
              math.exp(-math.pow((pd - pulseRad) * 6.5, 2)) * pulseFade;
          v += ring * 0.48;
          hShift += ring * 0.65;
        }

        final idx = rowOff + gx;
        _lumRaw[idx] = v;
        _hueNoise[idx] = hShift;

        if (v < frameMin) frameMin = v;
        if (v > frameMax) frameMax = v;
      }
    }

    // Blend fixed reference bounds with the live frame's: rich contrast and no
    // brightness flicker.
    final lo = -0.62 + (frameMin - (-0.62)) * 0.32;
    final hi = 0.62 + (frameMax - 0.62) * 0.32;
    final invSpan = 1.0 / math.max(0.001, hi - lo);

    final stopsH = genome.stopsH;
    final stopsS = genome.stopsS;
    final stopsL = genome.stopsL;
    final maxStop = stopsH.length - 1;
    final hueSpreadScaled = genome.hueSpread * 0.68;

    for (var i = 0; i < count; i++) {
      final tLin = ((_lumRaw[i] - lo) * invSpan).clamp(0.0, 1.0);
      final norm = tLin * tLin * (3.0 - 2.0 * tLin);

      final scaled = norm * maxStop;
      final s0 = scaled.floor();
      final s1 = s0 < maxStop ? s0 + 1 : maxStop;
      final f = scaled - s0;

      final h = stopsH[s0] +
          (stopsH[s1] - stopsH[s0]) * f +
          _hueNoise[i] * hueSpreadScaled;
      final s = stopsS[s0] + (stopsS[s1] - stopsS[s0]) * f;
      final l = stopsL[s0] + (stopsL[s1] - stopsL[s0]) * f;

      argbPixels[i] = PixelOrbEngine.hslToArgb(h, s, l);
    }
  }
}
