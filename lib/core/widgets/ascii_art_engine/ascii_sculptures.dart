import 'dart:math' as math;

import 'ascii_math_noise.dart';

enum SculpturePointRole {
  pad,
  globeGrid,
  continent,
  globeCore,
  satRing,
  satBeacon,
  shackle,
  vaultRim,
  vault,
  offlineRing,
  clockBezel,
  clockTick,
  clockBell,
  clockHand,
  clockPin,
  calFrame,
  calHeader,
  calRing,
  calActiveDate,
  calDate,
  checkRing,
  checkMark,
  dataBridge,
  voiceBar,
  voiceRibbon,
  shark,
}

enum ClockHandKind { none, minute, hour }

class SculpturePoint {
  const SculpturePoint({
    required this.x,
    required this.y,
    required this.z,
    required this.w,
    required this.role,
    this.lat = 0.0,
    this.lon = 0.0,
    this.rSphere = 0.0,
    this.a = 0.0,
    this.rr = 0.0,
    this.handKind = ClockHandKind.none,
    this.handT = 0.0,
    this.bridgeT = 0.0,
    this.bridgeIdx = 0,
    this.colIdx = 0,
    this.colNorm = 0.0,
    this.barEnv = 0.0,
    this.vyFrac = 0.0,
    this.layer = 0,
    this.wt = 0.0,
    this.u = 0.0,
    this.v = 0.0,
    this.hasUv = false,
    this.tight = false,
  });

  final double x;
  final double y;
  final double z;
  final double w;
  final SculpturePointRole role;

  final double lat;
  final double lon;
  final double rSphere;
  final double a;
  final double rr;

  final ClockHandKind handKind;
  final double handT;
  final double bridgeT;
  final int bridgeIdx;

  final int colIdx;
  final double colNorm;
  final double barEnv;
  final double vyFrac;
  final int layer;
  final double wt;

  final double u;
  final double v;
  final bool hasUv;
  final bool tight;
}

/// Output struct reused during point animation to avoid per-point heap allocations.
class AnimatedPointOut {
  double x = 0.0;
  double y = 0.0;
  double z = 0.0;
  double w = 0.0;
  bool tight = false;
}

/// Lazily builds and caches all 1,280-point 3D sculptures with spatial sorting.
class AsciiSculptureRegistry {
  AsciiSculptureRegistry._();

  static List<SculpturePoint>? _globe;
  static List<SculpturePoint>? _vault;
  static List<SculpturePoint>? _connectors;
  static List<SculpturePoint>? _voiceWave;
  static List<SculpturePoint>? _shark;

  static List<SculpturePoint> get globe => _globe ??= _buildGlobeSculpture();
  static List<SculpturePoint> get vault => _vault ??= _buildVaultSculpture();
  static List<SculpturePoint> get connectors =>
      _connectors ??= _buildConnectorsSculpture();
  static List<SculpturePoint> get voiceWave =>
      _voiceWave ??= _buildVoiceWaveSculpture();
  static List<SculpturePoint> get shark => _shark ??= _buildSharkSculpture();

  static List<List<SculpturePoint>> get onboardingScenes =>
      <List<SculpturePoint>>[globe, vault, connectors, voiceWave, shark];

  static List<SculpturePoint> _finalizeSculpture(List<SculpturePoint> pts) {
    const targetCount = AsciiEngineConstants.pointCount;
    final origLen = pts.length;
    const fallback = SculpturePoint(
      x: 0,
      y: 0,
      z: 0,
      w: 0.85,
      role: SculpturePointRole.pad,
    );
    while (pts.length < targetCount) {
      final src = origLen > 0 ? pts[pts.length % origLen] : fallback;
      pts.add(src);
    }
    if (pts.length > targetCount) {
      pts.length = targetCount;
    }

    // Sort spatially by polar sector + radius for smooth, non-chaotic morphing.
    pts.sort((a, b) {
      final bA = ((math.atan2(a.y, a.x) + math.pi) * 7.0).floor();
      final bB = ((math.atan2(b.y, b.x) + math.pi) * 7.0).floor();
      if (bA != bB) return bA.compareTo(bB);
      final rA = a.x * a.x + a.y * a.y;
      final rB = b.x * b.x + b.y * b.y;
      return rA.compareTo(rB);
    });
    return List<SculpturePoint>.unmodifiable(pts);
  }

  static void _addLineSegment(
    List<SculpturePoint> pts,
    double x0,
    double y0,
    double x1,
    double y1,
    int count,
    double weight,
    SculpturePointRole role, {
    int? bridgeIdx,
    ClockHandKind handKind = ClockHandKind.none,
  }) {
    for (var i = 0; i < count; i++) {
      final t = count > 1 ? i / (count - 1) : 0.5;
      pts.add(
        SculpturePoint(
          x: asciiLerp(x0, x1, t),
          y: asciiLerp(y0, y1, t),
          z: 0.04,
          w: weight,
          role: role,
          tight: true,
          bridgeIdx: bridgeIdx ?? 0,
          bridgeT: bridgeIdx != null ? t : 0.0,
          handKind: handKind,
          handT: handKind != ClockHandKind.none ? t : 0.0,
        ),
      );
    }
  }

  // ── SLIDE 1 / FLOW 1: ROTATING 3D GLOBE CORE + CONTINENTS + SATELLITE ──
  static List<SculpturePoint> _buildGlobeSculpture() {
    final pts = <SculpturePoint>[];
    final rng = Mulberry32(101);
    const R = 0.66;

    // 1. 5 Latitude Parallels -> 220 pts
    const lats = <double>[-1.01, -0.45, 0.0, 0.45, 1.01];
    const latCounts = <int>[32, 46, 64, 46, 32];
    for (var i = 0; i < lats.length; i++) {
      final lat = lats[i];
      final cnt = latCounts[i];
      final rRing = math.cos(lat) * R;
      final yRing = math.sin(lat) * R;
      final wRing = (i == 2) ? 1.15 : 0.78;
      for (var j = 0; j < cnt; j++) {
        final lon = (j / cnt) * math.pi * 2.0;
        pts.add(
          SculpturePoint(
            x: math.cos(lon) * rRing,
            y: yRing,
            z: math.sin(lon) * rRing,
            w: wRing,
            role: SculpturePointRole.globeGrid,
            lat: lat,
            lon: lon,
            rSphere: R,
          ),
        );
      }
    }

    // 2. 12 Longitude Meridians -> 288 pts
    for (var i = 0; i < 12; i++) {
      final mLon = (i / 12) * math.pi * 2.0;
      for (var j = 0; j < 24; j++) {
        final mLat = -1.38 + (j / 23) * 2.76;
        final rm = math.cos(mLat) * R;
        pts.add(
          SculpturePoint(
            x: math.cos(mLon) * rm,
            y: math.sin(mLat) * R,
            z: math.sin(mLon) * rm,
            w: (i % 3 == 0) ? 0.90 : 0.68,
            role: SculpturePointRole.globeGrid,
            lat: mLat,
            lon: mLon,
            rSphere: R,
          ),
        );
      }
    }

    // 3. Procedural Continental Landmasses -> 440 pts
    const continents = <(double, double, double, double, int)>[
      (-0.62, -1.65, 0.36, 0.50, 85),
      (0.34, -1.12, 0.42, 0.28, 65),
      (-0.74, 0.45, 0.28, 0.60, 85),
      (-0.45, 1.65, 0.36, 0.55, 85),
      (0.08, 0.38, 0.44, 0.34, 75),
      (0.48, 2.35, 0.22, 0.30, 45),
    ];
    for (final (lat, lon, dLat, dLon, n) in continents) {
      for (var k = 0; k < n; k++) {
        final u1 = rng.nextDouble() + rng.nextDouble() - 1.0;
        final u2 = rng.nextDouble() + rng.nextDouble() - 1.0;
        final cLat = asciiClamp(lat + u1 * dLat, -1.42, 1.42);
        final cLon = lon + u2 * dLon;
        final rc = math.cos(cLat) * (R + 0.014);
        pts.add(
          SculpturePoint(
            x: math.cos(cLon) * rc,
            y: math.sin(cLat) * (R + 0.014),
            z: math.sin(cLon) * rc,
            w: 1.24,
            role: SculpturePointRole.continent,
            lat: cLat,
            lon: cLon,
            rSphere: R + 0.014,
          ),
        );
      }
    }

    // 4. Dense Pulsing Inner Silicon Nucleus -> 112 pts
    final golden = math.pi * (3.0 - math.sqrt(5.0));
    for (var i = 0; i < 112; i++) {
      final cy = 1.0 - (i / 111) * 2.0;
      final cr = math.sqrt(math.max(0.0, 1.0 - cy * cy));
      final th = golden * i;
      pts.add(
        SculpturePoint(
          x: math.cos(th) * cr * 0.21,
          y: cy * 0.21,
          z: math.sin(th) * cr * 0.21,
          w: 1.32,
          role: SculpturePointRole.globeCore,
        ),
      );
    }

    // 5. Tilted Data Satellite Orbit Ring + Beacon
    final satN = AsciiEngineConstants.pointCount - pts.length;
    for (var i = 0; i < satN; i++) {
      final sa = (i / math.max(1, satN)) * math.pi * 2.0;
      final isBeacon = i < 24;
      final sr = isBeacon ? 0.96 + (rng.nextDouble() - 0.5) * 0.04 : 0.96;
      final rx = math.cos(sa) * sr;
      final rz = math.sin(sa) * sr;
      pts.add(
        SculpturePoint(
          x: rx,
          y: -rz * math.sin(0.46) + rx * 0.12,
          z: rz * math.cos(0.46),
          w: isBeacon ? 1.55 : 0.72,
          role: isBeacon
              ? SculpturePointRole.satBeacon
              : SculpturePointRole.satRing,
          a: isBeacon ? (i / 24) * 0.16 : sa,
          rr: sr,
        ),
      );
    }

    return _finalizeSculpture(pts);
  }

  // ── SLIDE 2: DEMONSTRATIVE OFFLINE PADLOCK + DASHED SEALED RING ──
  static List<SculpturePoint> _buildVaultSculpture() {
    final pts = <SculpturePoint>[];
    final rng = Mulberry32(202);

    // 1. Thick Hollow U-Shackle Arch + Straight Legs -> 260 pts
    for (var i = 0; i < 172; i++) {
      final t = i / 171;
      final ang = math.pi + t * math.pi;
      final layer = i % 3;
      final rad = 0.26 + layer * 0.042;
      pts.add(
        SculpturePoint(
          x: math.cos(ang) * rad,
          y: -0.34 + math.sin(ang) * rad,
          z: 0.06,
          w: layer == 1 ? 1.32 : 1.02,
          role: SculpturePointRole.shackle,
          tight: true,
        ),
      );
    }
    for (var i = 0; i < 44; i++) {
      final tl = (i >> 1) / 21;
      final side = (i % 2 == 0) ? -1.0 : 1.0;
      final ly = asciiLerp(-0.34, -0.14, tl);
      pts.add(
        SculpturePoint(
          x: side * 0.28,
          y: ly,
          z: 0.06,
          w: 1.24,
          role: SculpturePointRole.shackle,
          tight: true,
        ),
      );
      pts.add(
        SculpturePoint(
          x: side * 0.33,
          y: ly,
          z: 0.06,
          w: 1.08,
          role: SculpturePointRole.shackle,
          tight: true,
        ),
      );
    }

    // 2. Rounded-Rectangle Padlock Body Contour -> 216 pts
    const bLeft = -0.54, bRight = 0.54, bTop = -0.14, bBot = 0.62, bR = 0.13;
    for (var i = 0; i < 160; i++) {
      final p = (i / 160) * 4.0;
      double bx = 0, by = 0;
      if (p < 1.0) {
        bx = asciiLerp(bLeft + bR, bRight - bR, p);
        by = bTop;
      } else if (p < 2.0) {
        bx = bRight;
        by = asciiLerp(bTop + bR, bBot - bR, p - 1.0);
      } else if (p < 3.0) {
        bx = asciiLerp(bRight - bR, bLeft + bR, p - 2.0);
        by = bBot;
      } else {
        bx = bLeft;
        by = asciiLerp(bBot - bR, bTop + bR, p - 3.0);
      }
      pts.add(
        SculpturePoint(
          x: bx,
          y: by,
          z: 0.10,
          w: 1.38,
          role: SculpturePointRole.vaultRim,
          tight: true,
        ),
      );
    }

    const corners = <(double, double, double, double)>[
      (bLeft + bR, bTop + bR, math.pi, math.pi * 1.5),
      (bRight - bR, bTop + bR, -math.pi * 0.5, 0.0),
      (bRight - bR, bBot - bR, 0.0, math.pi * 0.5),
      (bLeft + bR, bBot - bR, math.pi * 0.5, math.pi),
    ];
    for (final (cx, cy, a0, a1) in corners) {
      for (var c = 0; c < 14; c++) {
        final ca = asciiLerp(a0, a1, c / 13);
        pts.add(
          SculpturePoint(
            x: cx + math.cos(ca) * bR,
            y: cy + math.sin(ca) * bR,
            z: 0.10,
            w: 1.38,
            role: SculpturePointRole.vaultRim,
            tight: true,
          ),
        );
      }
    }

    // 3. Padlock Interior Fill with Cleanly Carved Hollow Keyhole Void
    bool isInsideKeyhole(double x, double y) {
      if (math.sqrt(x * x + (y - 0.15) * (y - 0.15)) < 0.155) return true;
      if (y >= 0.15 && y <= 0.48) {
        final tSlot = (y - 0.15) / 0.33;
        final halfSlotW = asciiLerp(0.062, 0.095, tSlot);
        if (x.abs() < halfSlotW) return true;
      }
      return false;
    }

    for (var i = 0; i < 48; i++) {
      final ka = (i / 48) * math.pi * 2.0;
      final kx = math.cos(ka) * 0.165;
      final ky = 0.15 + math.sin(ka) * 0.165;
      if (!(ky > 0.22 && kx.abs() < 0.072)) {
        pts.add(
          SculpturePoint(
            x: kx,
            y: ky,
            z: 0.11,
            w: 1.30,
            role: SculpturePointRole.vault,
            tight: true,
          ),
        );
      }
    }
    for (var i = 0; i < 20; i++) {
      final ts = i / 19;
      final sy = asciiLerp(0.24, 0.49, ts);
      final sw = asciiLerp(0.072, 0.104, ts);
      pts.add(
        SculpturePoint(
          x: -sw,
          y: sy,
          z: 0.11,
          w: 1.26,
          role: SculpturePointRole.vault,
          tight: true,
        ),
      );
      pts.add(
        SculpturePoint(
          x: sw,
          y: sy,
          z: 0.11,
          w: 1.26,
          role: SculpturePointRole.vault,
          tight: true,
        ),
      );
    }

    var fillPlaced = 0;
    var guard = 0;
    while (fillPlaced < 380 && guard < 40000) {
      guard++;
      final fx = asciiLerp(bLeft + 0.04, bRight - 0.04, rng.nextDouble());
      final fy = asciiLerp(bTop + 0.04, bBot - 0.04, rng.nextDouble());
      final rcx = math.max(0.0, fx.abs() - (bRight - bR));
      final rcy = math.max(
        0.0,
        (fy - (bTop + bBot) * 0.5).abs() - ((bBot - bTop) * 0.5 - bR),
      );
      if (rcx * rcx + rcy * rcy > bR * bR) continue;
      if (isInsideKeyhole(fx, fy)) continue;
      pts.add(
        SculpturePoint(
          x: fx,
          y: fy,
          z: (rng.nextDouble() - 0.5) * 0.08,
          w: 0.88,
          role: SculpturePointRole.vault,
          tight: true,
        ),
      );
      fillPlaced++;
    }

    // 4. Dashed Rotating Offline Ring
    final ringN = math.max(64, AsciiEngineConstants.pointCount - pts.length);
    const numDashes = 16;
    final perDash = math.max(4, ringN ~/ numDashes);
    for (var i = 0; i < numDashes; i++) {
      final dashStart = (i / numDashes) * math.pi * 2.0;
      const dashSpan = (math.pi * 2.0 / numDashes) * 0.58;
      for (var j = 0; j < perDash; j++) {
        final da = dashStart + (j / math.max(1, perDash - 1)) * dashSpan;
        pts.add(
          SculpturePoint(
            x: math.cos(da) * 0.96,
            y: math.sin(da) * 0.96 + 0.05,
            z: 0.0,
            w: 0.78,
            role: SculpturePointRole.offlineRing,
            a: (i + j / perDash) / numDashes,
            tight: true,
          ),
        );
      }
    }

    return _finalizeSculpture(pts);
  }

  // ── SLIDE 3: BALANCED TRIANGLE — CLOCK (TL), CALENDAR (TR), CHECKMARK (BC) ──
  static List<SculpturePoint> _buildConnectorsSculpture() {
    final pts = <SculpturePoint>[];

    // 1. TOP-LEFT: Analog Alarm Clock
    const clX = -0.47, clY = -0.30, clR = 0.32;
    for (var i = 0; i < 138; i++) {
      final ca = (i / 138) * math.pi * 2.0;
      final radC = (i % 3 == 0) ? clR - 0.022 : clR;
      pts.add(
        SculpturePoint(
          x: clX + math.cos(ca) * radC,
          y: clY + math.sin(ca) * radC,
          z: 0.06,
          w: 1.32,
          role: SculpturePointRole.clockBezel,
          tight: true,
        ),
      );
    }
    for (var i = 0; i < 4; i++) {
      final ta = (i / 4) * math.pi * 2.0;
      for (var j = 0; j < 7; j++) {
        final rt = asciiLerp(clR - 0.085, clR - 0.028, j / 6);
        pts.add(
          SculpturePoint(
            x: clX + math.cos(ta) * rt,
            y: clY + math.sin(ta) * rt,
            z: 0.07,
            w: 1.24,
            role: SculpturePointRole.clockTick,
            tight: true,
          ),
        );
      }
    }
    const bellAngles = <double>[-math.pi * 0.74, -math.pi * 0.26];
    for (final ba in bellAngles) {
      final bx = clX + math.cos(ba) * (clR + 0.045);
      final by = clY + math.sin(ba) * (clR + 0.045);
      for (var k = 0; k < 34; k++) {
        final arcA = ba - 0.95 + (k / 33) * 1.90;
        final bellR = (k % 2 == 0) ? 0.105 : 0.080;
        pts.add(
          SculpturePoint(
            x: bx + math.cos(arcA) * bellR,
            y: by + math.sin(arcA) * bellR,
            z: 0.06,
            w: 1.20,
            role: SculpturePointRole.clockBell,
            tight: true,
          ),
        );
      }
    }
    _addLineSegment(
      pts,
      clX - 0.20,
      clY + clR - 0.03,
      clX - 0.27,
      clY + clR + 0.07,
      9,
      1.15,
      SculpturePointRole.clockBezel,
    );
    _addLineSegment(
      pts,
      clX + 0.20,
      clY + clR - 0.03,
      clX + 0.27,
      clY + clR + 0.07,
      9,
      1.15,
      SculpturePointRole.clockBezel,
    );
    _addLineSegment(
      pts,
      clX,
      clY,
      clX,
      clY - 0.21,
      34,
      1.44,
      SculpturePointRole.clockHand,
      handKind: ClockHandKind.minute,
    );
    _addLineSegment(
      pts,
      clX,
      clY,
      clX + 0.14,
      clY - 0.03,
      24,
      1.48,
      SculpturePointRole.clockHand,
      handKind: ClockHandKind.hour,
    );
    for (var i = 0; i < 8; i++) {
      final pa = (i / 8) * math.pi * 2.0;
      pts.add(
        SculpturePoint(
          x: clX + math.cos(pa) * 0.022,
          y: clY + math.sin(pa) * 0.022,
          z: 0.10,
          w: 1.45,
          role: SculpturePointRole.clockPin,
          tight: true,
        ),
      );
    }

    // 2. TOP-RIGHT: Calendar Sheet
    const calL = 0.16, calR = 0.80, calT = -0.58, calB = 0.02;
    _addLineSegment(
        pts, calL, calT, calR, calT, 40, 1.32, SculpturePointRole.calFrame);
    _addLineSegment(
        pts, calR, calT, calR, calB, 40, 1.32, SculpturePointRole.calFrame);
    _addLineSegment(
        pts, calR, calB, calL, calB, 40, 1.32, SculpturePointRole.calFrame);
    _addLineSegment(
        pts, calL, calB, calL, calT, 40, 1.32, SculpturePointRole.calFrame);
    for (var i = 0; i < 3; i++) {
      final hy = asciiLerp(calT + 0.035, calT + 0.125, i / 2);
      _addLineSegment(
        pts,
        calL + 0.02,
        hy,
        calR - 0.02,
        hy,
        36,
        1.24,
        SculpturePointRole.calHeader,
      );
    }
    for (final rx in <double>[calL + 0.17, calR - 0.17]) {
      _addLineSegment(
        pts,
        rx - 0.018,
        calT - 0.095,
        rx - 0.018,
        calT + 0.045,
        11,
        1.38,
        SculpturePointRole.calRing,
      );
      _addLineSegment(
        pts,
        rx + 0.018,
        calT - 0.095,
        rx + 0.018,
        calT + 0.045,
        11,
        1.38,
        SculpturePointRole.calRing,
      );
    }
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final gx = asciiLerp(calL + 0.14, calR - 0.14, col / 2);
        final gy = asciiLerp(calT + 0.24, calB - 0.10, row / 2);
        if (row == 1 && col == 1) {
          for (var d = 0; d < 42; d++) {
            final dx = ((d % 7) / 6 - 0.5) * 0.105;
            final dy = ((d ~/ 7) / 5 - 0.5) * 0.095;
            pts.add(
              SculpturePoint(
                x: gx + dx,
                y: gy + dy,
                z: 0.12,
                w: 1.56,
                role: SculpturePointRole.calActiveDate,
                tight: true,
              ),
            );
          }
        } else {
          for (var s = 0; s < 12; s++) {
            final sdx = ((s % 4) / 3 - 0.5) * 0.052;
            final sdy = ((s ~/ 4) / 2 - 0.5) * 0.042;
            pts.add(
              SculpturePoint(
                x: gx + sdx,
                y: gy + sdy,
                z: 0.05,
                w: 0.94,
                role: SculpturePointRole.calDate,
                tight: true,
              ),
            );
          }
        }
      }
    }

    // 3. BOTTOM-CENTER: Bold Checkmark Circle
    const ckX = 0.0, ckY = 0.46, ckR = 0.28;
    for (var i = 0; i < 136; i++) {
      final cka = (i / 136) * math.pi * 2.0;
      final ckr = (i % 3 == 0) ? ckR - 0.022 : ckR;
      pts.add(
        SculpturePoint(
          x: ckX + math.cos(cka) * ckr,
          y: ckY + math.sin(cka) * ckr,
          z: 0.09,
          w: 1.38,
          role: SculpturePointRole.checkRing,
          tight: true,
        ),
      );
    }
    for (var off = -1; off <= 1; off++) {
      final dyOff = off * 0.018;
      _addLineSegment(
        pts,
        ckX - 0.13,
        ckY + 0.01 + dyOff,
        ckX - 0.03,
        ckY + 0.11 + dyOff,
        12,
        1.52,
        SculpturePointRole.checkMark,
      );
      _addLineSegment(
        pts,
        ckX - 0.03,
        ckY + 0.11 + dyOff,
        ckX + 0.15,
        ckY - 0.10 + dyOff,
        18,
        1.52,
        SculpturePointRole.checkMark,
      );
    }

    // 4. Animated Dotted Data Bridges
    final remain = math.max(90, AsciiEngineConstants.pointCount - pts.length);
    final perBridge = remain ~/ 3;
    _addLineSegment(
      pts,
      clX + clR + 0.05,
      clY + 0.02,
      calL - 0.05,
      -0.28,
      perBridge,
      0.78,
      SculpturePointRole.dataBridge,
      bridgeIdx: 0,
    );
    _addLineSegment(
      pts,
      clX + 0.16,
      clY + clR + 0.04,
      ckX - 0.18,
      ckY - ckR + 0.02,
      perBridge,
      0.78,
      SculpturePointRole.dataBridge,
      bridgeIdx: 1,
    );
    _addLineSegment(
      pts,
      calL + 0.20,
      calB + 0.05,
      ckX + 0.18,
      ckY - ckR + 0.02,
      remain - perBridge * 2,
      0.78,
      SculpturePointRole.dataBridge,
      bridgeIdx: 2,
    );

    return _finalizeSculpture(pts);
  }

  // ── SLIDE 4: UNIFIED COLORFUL PIXEL VOICE WAVE ──
  static List<SculpturePoint> _buildVoiceWaveSculpture() {
    final pts = <SculpturePoint>[];
    final rng = Mulberry32(404);

    const numCols = 19;
    const ptsPerCol = 48;
    for (var col = 0; col < numCols; col++) {
      final colNorm = (col / (numCols - 1)) * 2.0 - 1.0;
      final bx = colNorm * 0.94;
      final bell = math
          .pow(math.max(0.08, math.cos(colNorm * math.pi * 0.48)), 1.22)
          .toDouble();
      final harmonicShape = 0.56 + 0.44 * math.cos(colNorm * 2.75).abs();
      final barHalfH = 0.13 + 0.60 * bell * harmonicShape;

      for (var j = 0; j < ptsPerCol; j++) {
        final vyFrac = (j / (ptsPerCol - 1)) * 2.0 - 1.0;
        final microX = (rng.nextDouble() - 0.5) * 0.026;
        final y = vyFrac * barHalfH;
        final z = math.cos(vyFrac * math.pi * 0.5) * 0.14 +
            (rng.nextDouble() - 0.5) * 0.04;
        final capFeather = 1.0 - math.pow(vyFrac.abs(), 2.3).toDouble() * 0.52;
        pts.add(
          SculpturePoint(
            x: bx + microX,
            y: y,
            z: z,
            w: (0.78 + 0.56 * capFeather) * (0.78 + 0.28 * bell),
            role: SculpturePointRole.voiceBar,
            colIdx: col,
            colNorm: colNorm,
            barEnv: barHalfH,
            vyFrac: vyFrac,
          ),
        );
      }
    }

    final ribbonN = math.max(0, AsciiEngineConstants.pointCount - pts.length);
    const freqs = <double>[4.6, 7.2, 3.1];
    const amps = <double>[0.34, 0.24, 0.18];
    for (var k = 0; k < ribbonN; k++) {
      final layer = k % 3;
      final wt = ((k ~/ 3) / math.max(1, ribbonN ~/ 3)) * 2.0 - 1.0;
      final env = math
          .pow(math.max(0.0, math.cos(wt * math.pi * 0.5)), 1.15)
          .toDouble();
      final phase = layer * 2.09;
      pts.add(
        SculpturePoint(
          x: wt * 0.98,
          y: math.sin(wt * freqs[layer] + phase) * amps[layer] * env,
          z: math.cos(wt * freqs[layer] + phase) * 0.20,
          w: layer == 0 ? 1.16 : 0.88,
          role: SculpturePointRole.voiceRibbon,
          layer: layer,
          wt: wt,
        ),
      );
    }

    return _finalizeSculpture(pts);
  }

  // ── SLIDE 5 & CHAT: ARTICULATED TOP-DOWN SWIMMING SHARK ──
  static List<SculpturePoint> _buildSharkSculpture() {
    final pts = <SculpturePoint>[];
    final rng = Mulberry32(505);
    const ang = -2.14 + math.pi;
    final cosA = math.cos(ang), sinA = math.sin(ang);
    var tries = 0;
    while (pts.length < AsciiEngineConstants.pointCount && tries < 130000) {
      tries++;
      final u = -1.00 + rng.nextDouble() * 2.34;
      final v = (rng.nextDouble() * 2.0 - 1.0) * 0.75;
      final d = sharkStaticSdf(u, v);
      if (d <= 0.013) {
        final coreW = asciiClamp((-d + 0.02) / 0.20, 0.42, 1.28);
        pts.add(
          SculpturePoint(
            x: (u * cosA - v * sinA) * 0.92,
            y: (u * sinA + v * cosA) * 0.92,
            z: (rng.nextDouble() - 0.5) * 0.08,
            w: coreW,
            u: u,
            v: v,
            hasUv: true,
            role: SculpturePointRole.shark,
          ),
        );
      }
    }
    return _finalizeSculpture(pts);
  }

  // ── PER-SCENE LIVE MOTION & DEFORMATION ──
  static void _animateFlow0Globe(
    SculpturePoint pt,
    double timeSec,
    AnimatedPointOut out,
  ) {
    var x = pt.x, y = pt.y, z = pt.z, w = pt.w;
    switch (pt.role) {
      case SculpturePointRole.globeGrid:
      case SculpturePointRole.continent:
        final lon = pt.lon + timeSec * 0.42;
        final rRing = math.cos(pt.lat) * pt.rSphere;
        x = math.cos(lon) * rRing;
        y = math.sin(pt.lat) * pt.rSphere;
        z = math.sin(lon) * rRing;
        if (z < -0.1) {
          w *= (pt.role == SculpturePointRole.continent ? 0.32 : 0.45);
        }
      case SculpturePointRole.globeCore:
        final pulse = 1.0 + math.sin(timeSec * 2.8) * 0.14;
        x *= pulse;
        y *= pulse;
        z *= pulse;
      case SculpturePointRole.satRing:
      case SculpturePointRole.satBeacon:
        final sa = pt.a +
            timeSec * (pt.role == SculpturePointRole.satBeacon ? 1.05 : 0.42);
        final rx = math.cos(sa) * pt.rr;
        final rz = math.sin(sa) * pt.rr;
        x = rx;
        y = -rz * math.sin(0.46) + rx * 0.12;
        z = rz * math.cos(0.46);
      default:
        break;
    }
    out
      ..x = x
      ..y = y
      ..z = z
      ..w = w
      ..tight = pt.tight;
  }

  static void animatePoint({
    required SculpturePoint pt,
    required int sceneIdx,
    required double timeSec,
    required int ptIndex,
    required VoiceSpectrumPalette? voicePalette,
    required AnimatedPointOut out,
  }) {
    if (sceneIdx == 0) {
      _animateFlow0Globe(globe[ptIndex], timeSec, out);
      return;
    }

    var x = pt.x, y = pt.y, z = pt.z, w = pt.w;
    final tight = pt.tight;

    if (sceneIdx == 1) {
      if (pt.role == SculpturePointRole.shackle) {
        y += math.sin(timeSec * 1.8) * 0.018;
      } else if (pt.role == SculpturePointRole.offlineRing) {
        final angOff = timeSec * 0.22;
        final ox = x * math.cos(angOff) - (y - 0.05) * math.sin(angOff);
        final oy = x * math.sin(angOff) + (y - 0.05) * math.cos(angOff) + 0.05;
        x = ox;
        y = oy;
        final scan =
            (((pt.a - ((timeSec * 0.28) % 1.0) + 1.0) % 1.0) - 0.5).abs();
        if (scan > 0.43) w *= 1.85;
      }
    } else if (sceneIdx == 2) {
      if (pt.role == SculpturePointRole.clockHand) {
        const clX = -0.47, clY = -0.30;
        final hAng = pt.handKind == ClockHandKind.minute
            ? (-math.pi * 0.5 + timeSec * 1.15)
            : (-math.pi * 0.5 + timeSec * 0.22 + 1.1);
        final hLen = pt.handKind == ClockHandKind.minute ? 0.21 : 0.14;
        x = clX + math.cos(hAng) * (pt.handT * hLen);
        y = clY + math.sin(hAng) * (pt.handT * hLen);
      } else if (pt.role == SculpturePointRole.calActiveDate) {
        w *= (1.0 + math.sin(timeSec * 3.8) * 0.24);
      } else if (pt.role == SculpturePointRole.checkMark ||
          pt.role == SculpturePointRole.checkRing) {
        final cPulse = 1.0 + math.sin(timeSec * 2.6) * 0.04;
        x = x * cPulse;
        y = 0.46 + (y - 0.46) * cPulse;
      } else if (pt.role == SculpturePointRole.dataBridge) {
        final flow = (pt.bridgeT -
                ((timeSec * 0.95 + pt.bridgeIdx * 0.33) % 1.0) +
                1.0) %
            1.0;
        w = flow < 0.16 ? 1.88 : 0.48;
      }
    } else if (sceneIdx == 3) {
      var rerollSurge = 0.0;
      if (voicePalette != null && voicePalette.pulseAge < 1.0) {
        final distMid = x.abs();
        final pDiff = (distMid - voicePalette.pulseAge * 1.35) * 5.0;
        rerollSurge =
            math.exp(-(pDiff * pDiff)) * (1.0 - voicePalette.pulseAge) * 0.44;
      }
      if (pt.role == SculpturePointRole.voiceBar) {
        final cIdx = pt.colIdx;
        final v1 = math.sin(timeSec * 3.8 + cIdx * 0.72);
        final v2 = math.sin(timeSec * 6.5 - cIdx * 1.18);
        final v3 = math.cos(timeSec * 2.2 + cIdx * 0.44);
        final cadence =
            0.62 + 0.38 * math.sin(timeSec * 1.7 + pt.colNorm * 1.6);
        final ampScale = asciiClamp(
          0.46 +
              (0.48 + 0.30 * v1 + 0.20 * v2 + 0.12 * v3) * cadence +
              rerollSurge,
          0.24,
          1.32,
        );
        y = pt.vyFrac * pt.barEnv * ampScale;
        z = pt.z + v1 * 0.08;
        w = pt.w * (0.86 + ampScale * 0.24);
      } else if (pt.role == SculpturePointRole.voiceRibbon) {
        final env = math
            .pow(math.max(0.0, math.cos(pt.wt * math.pi * 0.5)), 1.15)
            .toDouble();
        const spds = <double>[3.8, -5.0, 2.9];
        const freqs = <double>[4.6, 7.2, 3.1];
        const amps = <double>[0.36, 0.26, 0.19];
        final lyr = pt.layer;
        final angleR = pt.wt * freqs[lyr] - timeSec * spds[lyr] + lyr * 2.09;
        y = math.sin(angleR) * (amps[lyr] + rerollSurge * 0.28) * env;
        z = math.cos(angleR) * 0.22;
      }
    } else if (sceneIdx == 4 && pt.hasUv) {
      final spineNorm = asciiClamp((pt.u + 0.96) / 2.28, 0.0, 1.0);
      final swv = math.sin(timeSec * 4.3 - pt.u * 2.95) *
          (0.015 + math.pow(spineNorm, 1.8).toDouble() * 0.22);
      x += swv * 0.84 + math.sin(timeSec * 0.72) * 0.06;
      y += swv * 0.54 + math.cos(timeSec * 0.95) * 0.04;
    }

    out
      ..x = x
      ..y = y
      ..z = z
      ..w = w
      ..tight = tight;
  }
}
