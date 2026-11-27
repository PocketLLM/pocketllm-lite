import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// What an agent is doing. Each state has its own motion.
enum AgentOrbState {
  /// Idle: a slowly turning dotted sphere.
  base,

  /// Running a tool: a ring of light runs down the sphere.
  working,

  /// Thinking: a lit spark walks across the dots.
  reasoning,

  /// Looking something up: a lens glides between spots and magnifies them.
  searching,

  /// Busy in the background (loading a model): a slow, sparse turn.
  background,

  /// Trying again: spins, brakes and springs back.
  retrying,

  /// Shrinking context: a line sweeps across, packing the dots.
  compacting,

  /// Waiting for the first word: a comet circles the sphere.
  waiting,
}

/// The alternative look of a state. `standard` is each state's default.
enum AgentOrbVariant {
  standard,
  gyro,
  twins,
  lighthouse,
  spiral,
  surge,
  squeeze,
  fuse
}

/// The looks each state comes in, `standard` first.
const Map<AgentOrbState, List<AgentOrbVariant>> agentOrbVariants = {
  AgentOrbState.base: [AgentOrbVariant.standard],
  AgentOrbState.working: [AgentOrbVariant.standard, AgentOrbVariant.gyro],
  AgentOrbState.reasoning: [AgentOrbVariant.standard, AgentOrbVariant.twins],
  AgentOrbState.searching: [
    AgentOrbVariant.standard,
    AgentOrbVariant.lighthouse,
  ],
  AgentOrbState.background: [AgentOrbVariant.standard, AgentOrbVariant.spiral],
  AgentOrbState.retrying: [AgentOrbVariant.standard, AgentOrbVariant.surge],
  AgentOrbState.compacting: [
    AgentOrbVariant.standard,
    AgentOrbVariant.squeeze,
    AgentOrbVariant.fuse,
  ],
  AgentOrbState.waiting: [AgentOrbVariant.standard],
};

/// An animated dotted sphere for what an AI agent is doing.
///
/// Ported from the "thinking orbs" web component: the same dot layout, timing
/// and per-state motion, drawn with a canvas. Dots are tinted with a slowly
/// turning gradient between [color] and [secondaryColor] (theme primary and
/// tertiary by default). Every orb of one look shares one clock, so orbs side
/// by side stay in step. Motion stops under reduced motion or when [paused].
class AgentOrb extends StatefulWidget {
  const AgentOrb({
    super.key,
    this.state = AgentOrbState.base,
    this.variant = AgentOrbVariant.standard,
    this.size = 20,
    this.speed = 1,
    this.paused = false,
    this.color,
    this.secondaryColor,
    this.density = 1,
    this.dotSize = 1,
    this.tilt = 20,
    this.semanticLabel,
  });

  final AgentOrbState state;
  final AgentOrbVariant variant;

  /// Width and height. Every look is tuned to read at 20.
  final double size;

  /// 1 is as designed, 0.5 half speed.
  final double speed;
  final bool paused;
  final Color? color;
  final Color? secondaryColor;

  /// Number of dots as a multiple of the tuned count.
  final double density;

  /// Dot size as a multiple of the tuned size.
  final double dotSize;

  /// Degrees the sphere is seen from above.
  final double tilt;

  /// What screen readers announce. Without one the orb is hidden from them.
  final String? semanticLabel;

  @override
  State<AgentOrb> createState() => _AgentOrbState();
}

class _AgentOrbState extends State<AgentOrb>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _time.value = _clockNow());
  final ValueNotifier<double> _time = ValueNotifier(0);
  late _OrbModel _model = _buildModel();
  bool _reduceMotion = false;

  static final Stopwatch _clock = Stopwatch()..start();

  double _clockNow() => _clock.elapsedMicroseconds / 1000 * widget.speed;

  _OrbModel _buildModel() => _OrbModel(
        _lookOf(widget.state, widget.variant),
        widget.size,
        widget.density,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _sync();
  }

  @override
  void didUpdateWidget(AgentOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state ||
        oldWidget.variant != widget.variant ||
        oldWidget.size != widget.size ||
        oldWidget.density != widget.density) {
      _model = _buildModel();
    }
    _sync();
  }

  void _sync() {
    _time.value = _clockNow();
    final run = !widget.paused && !_reduceMotion;
    if (run && !_ticker.isActive) {
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final orb = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _AgentOrbPainter(
          model: _model,
          time: _time,
          from: widget.color ?? _vivid(scheme.primary),
          to: widget.secondaryColor ?? _vivid(scheme.tertiary, hueShift: -18),
          dotSize: widget.dotSize,
          tilt: widget.tilt,
        ),
      ),
    );
    if (widget.semanticLabel == null) return ExcludeSemantics(child: orb);
    return Semantics(image: true, label: widget.semanticLabel, child: orb);
  }
}

/// A livelier version of a theme colour: more saturated, mid lightness, and
/// optionally nudged round the colour wheel, so small dots read as colour
/// rather than grey.
Color _vivid(Color color, {double hueShift = 0}) {
  final hsl = HSLColor.fromColor(color);
  return hsl
      .withHue((hsl.hue + hueShift) % 360)
      .withSaturation((hsl.saturation + 0.32).clamp(0.0, 0.92))
      .withLightness(hsl.lightness.clamp(0.42, 0.6))
      .toColor();
}

// ---------------------------------------------------------------------------
// The drawing, ported from the web component.

enum _Look {
  base,
  working,
  workingGyro,
  reasoning,
  reasoningTwins,
  searching,
  searchingLighthouse,
  background,
  backgroundSpiral,
  retrying,
  retryingSurge,
  compacting,
  compactingSqueeze,
  compactingFuse,
  waiting,
}

_Look _lookOf(AgentOrbState state, AgentOrbVariant variant) {
  final allowed = agentOrbVariants[state]!.contains(variant);
  final v = allowed ? variant : AgentOrbVariant.standard;
  switch (state) {
    case AgentOrbState.base:
      return _Look.base;
    case AgentOrbState.working:
      return v == AgentOrbVariant.gyro ? _Look.workingGyro : _Look.working;
    case AgentOrbState.reasoning:
      return v == AgentOrbVariant.twins
          ? _Look.reasoningTwins
          : _Look.reasoning;
    case AgentOrbState.searching:
      return v == AgentOrbVariant.lighthouse
          ? _Look.searchingLighthouse
          : _Look.searching;
    case AgentOrbState.background:
      return v == AgentOrbVariant.spiral
          ? _Look.backgroundSpiral
          : _Look.background;
    case AgentOrbState.retrying:
      return v == AgentOrbVariant.surge ? _Look.retryingSurge : _Look.retrying;
    case AgentOrbState.compacting:
      if (v == AgentOrbVariant.squeeze) return _Look.compactingSqueeze;
      if (v == AgentOrbVariant.fuse) return _Look.compactingFuse;
      return _Look.compacting;
    case AgentOrbState.waiting:
      return _Look.waiting;
  }
}

const double _tau = math.pi * 2;
final double _golden = math.pi * (3 - math.sqrt(5));
double _ease(double x) => (1 - math.cos(math.pi * x)) / 2;
double _hash(double n) {
  final s = math.sin(n * 127.1) * 43758.5453;
  return s - s.floorToDouble();
}

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double _dist2(List<double> a, List<double> b) {
  final dx = a[0] - b[0], dy = a[1] - b[1], dz = a[2] - b[2];
  return dx * dx + dy * dy + dz * dz;
}

/// The k points nearest pts[i], nearest first.
List<int> agentOrbNearest(List<List<double>> pts, int i, int k) {
  final idx = <int>[], d = <double>[];
  final p = pts[i];
  for (var j = 0; j < pts.length; j++) {
    if (j == i) continue;
    final e = _dist2(p, pts[j]);
    var at = idx.length;
    if (at == k) {
      if (e >= d[k - 1]) continue;
      at--;
    } else {
      idx.add(0);
      d.add(0);
    }
    while (at > 0 && d[at - 1] > e) {
      idx[at] = idx[at - 1];
      d[at] = d[at - 1];
      at--;
    }
    idx[at] = j;
    d[at] = e;
  }
  return idx;
}

const Map<_Look, double> _period = {
  _Look.base: 6500,
  _Look.working: 3000,
  _Look.workingGyro: 3000,
  _Look.reasoning: 6500,
  _Look.reasoningTwins: 6500,
  _Look.searching: 13000,
  _Look.searchingLighthouse: 13000,
  _Look.background: 13000,
  _Look.backgroundSpiral: 13000,
  _Look.retrying: 13000,
  _Look.retryingSurge: 13000,
  _Look.compacting: 10000,
  _Look.compactingSqueeze: 10000,
  _Look.compactingFuse: 10000,
  _Look.waiting: 13000,
};

double _spring(double x) =>
    1 - math.exp(-4.5 * x) * math.cos(3 * math.pi * x) - x * math.exp(-4.5);

/// Retrying's spin: turns 2s, brakes, springs back 60%, speeds up again.
double _rewind(double t, double w) {
  const p = 3200.0;
  final k = (t / p).floorToDouble();
  final u = t - k * p;
  final back = 0.6 * 2100 * w;
  final fwd = (2000 + 100 + 100) * w;
  double a;
  if (u < 2000) {
    a = u * w;
  } else if (u < 2200) {
    final x = (u - 2000) / 200;
    a = (2000 + 200 * (x - (x * x) / 2)) * w;
  } else if (u < 3000) {
    a = 2100 * w - back * _spring((u - 2200) / 800);
  } else {
    final x = (u - 3000) / 200;
    a = 2100 * w - back + 100 * x * x * w;
  }
  return k * (fwd - back) + a;
}

double _yawOf(_Look look, double t) {
  if (look == _Look.retrying) return _rewind(2 * t, _tau / 9000);
  if (look == _Look.retryingSurge) {
    final turns = t / 3250;
    final u = turns - turns.floorToDouble();
    return (turns.floorToDouble() + (1 - math.pow(1 - u, 3))) * _tau;
  }
  return (t / _period[look]!) * _tau;
}

final List<double> _ringAxis = () {
  const tip = 30 * math.pi / 180, roll = 10 * math.pi / 180;
  return [
    -math.sin(roll) * math.cos(tip),
    math.cos(roll) * math.cos(tip),
    math.sin(tip),
  ];
}();
const double _twist = 1.4;
const double _lean = 30 * math.pi / 180;
const double _trail = math.pi / 2;

const double _lensMs = 1800, _move = 0.4, _lens = 0.6;
List<double> _spot(double k) {
  final phi = k * 2.45 + _hash(k) * 1.5;
  final theta = (15 + 30 * _hash(k + 0.5)) * math.pi / 180;
  return [
    math.sin(theta) * math.cos(phi),
    math.sin(theta) * math.sin(phi),
    math.cos(theta),
  ];
}

List<double> _lensAt(double t) {
  final k = (t / _lensMs).floorToDouble();
  final u = t / _lensMs - k;
  final e = u < _move ? (1 - math.cos((u / _move) * math.pi)) / 2 : 1.0;
  final a = _spot(k), b = _spot(k + 1);
  final v = [for (var j = 0; j < 3; j++) a[j] + (b[j] - a[j]) * e];
  final n = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
  return [for (final x in v) x / n];
}

const double _hop = 220;
const int _tail = 5, _reach = 24, _walk = 16;

/// Background · Spiral's eight arms, wound pole to pole.
List<List<double>> _arms(int count) {
  List<double> at(double lat, double lon) => [
        math.cos(lat) * math.cos(lon),
        math.sin(lat),
        math.cos(lat) * math.sin(lon),
      ];
  final g = math.sqrt((4 * math.pi) / count);
  const n = 8;
  final along = 0.6 * g;
  final out = <List<double>>[];
  for (var m = 0; m < n; m++) {
    final room = m == 0 ? n : (m & -m);
    final lim = math.min(
      85 * math.pi / 180,
      math.acos(math.min(1, (g * n) / (_tau * room))),
    );
    var lat = -lim + ((m * 0.618) % 1) * along;
    while (lat <= lim) {
      out.add(at(lat, (m / n) * _tau - lat));
      lat += along / math.sqrt(1 + math.pow(math.cos(lat), 2));
    }
  }
  return out;
}

List<List<double>> _distribute(_Look look, int count) {
  if (look == _Look.backgroundSpiral) return _arms(count);
  return List.generate(count, (i) {
    final y = 1 - (2 * (i + 0.5)) / count;
    final r = math.sqrt(1 - y * y);
    final th = i * _golden;
    return [r * math.cos(th), y, r * math.sin(th)];
  });
}

/// Dots and the reasoning walk's state for one orb.
class _OrbModel {
  _OrbModel(this.look, this.size, double density)
      : dens = look == _Look.background ? 1 : 4 {
    final count = math.max(8, (size * dens * density).round());
    pts = _distribute(look, count);
    reasoning = (look == _Look.reasoning || look == _Look.reasoningTwins) &&
        pts.length > 1;
    near = reasoning
        ? [for (var i = 0; i < pts.length; i++) agentOrbNearest(pts, i, _reach)]
        : const [];
    walks = List.generate(look == _Look.reasoningTwins ? 2 : 1, (_) => <int>[]);
  }

  final _Look look;
  final double size;
  final int dens;
  late final List<List<double>> pts;
  late final bool reasoning;
  late final List<List<int>> near;
  late final List<List<int>> walks;
  int hops = 0;
}

class _AgentOrbPainter extends CustomPainter {
  _AgentOrbPainter({
    required this.model,
    required this.time,
    required this.from,
    required this.to,
    required this.dotSize,
    required this.tilt,
  }) : super(repaint: time);

  final _OrbModel model;
  final ValueNotifier<double> time;
  final Color from;
  final Color to;
  final double dotSize;
  final double tilt;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final size = canvasSize.shortestSide;
    if (size <= 0) return;
    final t = time.value;
    final look = model.look;
    final pts = model.pts;
    final c = size / 2;
    final radius = c * 0.8;
    final rs =
        math.pow(size / 64, 0.6) * (0.72 * math.sqrt(4 / model.dens)) * dotSize;

    final period = _period[look]!;
    final yaw = _yawOf(look, t);
    final gyro = look == _Look.workingGyro ? (t / 5000) * _tau : null;
    final pitch =
        (tilt + (gyro == null ? 0 : 10 * math.cos(gyro))) * math.pi / 180;
    final roll = gyro == null ? 0.0 : (12 * math.sin(gyro)) * math.pi / 180;
    final sr = math.sin(roll), cr = math.cos(roll);
    final sy = math.sin(yaw), cy = math.cos(yaw);
    final st = math.sin(pitch), ct = math.cos(pitch);
    double facing(int k) =>
        pts[k][1] * st + (-pts[k][0] * sy + pts[k][2] * cy) * ct;

    // Reasoning: how lit each dot on the walk's tail is.
    final lit = <int, double>{};
    if (model.reasoning) {
      final s = t / _hop;
      final n = s.floor();
      final f = s - n;
      final walks = model.walks;
      if (walks[0].isEmpty) {
        var first = 0;
        for (var k = 0; k < pts.length; k++) {
          if (facing(k) > facing(first)) first = k;
        }
        double apart(int k) => facing(k) + _dist2(pts[k], pts[first]);
        for (var w = 0; w < walks.length; w++) {
          if (w == 0) {
            walks[w].add(first);
          } else {
            var best = 0;
            for (var k = 0; k < pts.length; k++) {
              if (apart(k) > apart(best)) best = k;
            }
            walks[w].add(best);
          }
        }
      }
      model.hops = math.max(model.hops, n - _walk);
      for (; model.hops < n; model.hops++) {
        for (var w = 0; w < walks.length; w++) {
          final walk = walks[w];
          final recent = walk.sublist(math.max(0, walk.length - 8)).toSet();
          final from = walk.last;
          var best = -1;
          var score = double.negativeInfinity;
          final other = look == _Look.reasoningTwins ? walks[1 - w].last : null;
          final near = model.near[from];
          for (var j = 0; j < near.length; j++) {
            final k = near[j];
            final apart = other == null
                ? 0.0
                : 1.2 * math.min(math.sqrt(_dist2(pts[k], pts[other])), 0.8);
            final sc = facing(k) +
                0.35 * _hash((model.hops * 31 + j + w * 977).toDouble()) +
                apart;
            if (!recent.contains(k) && sc > score) {
              score = sc;
              best = k;
            }
          }
          walk.add(best < 0 ? near[0] : best);
          if (walk.length > _walk) walk.removeAt(0);
        }
      }
      void light(int index, double v) {
        final prev = lit[index] ?? 0;
        if (v > prev) lit[index] = v;
      }

      for (final walk in walks) {
        for (var j = _tail - 1; j >= 0; j--) {
          final at = walk.length - 1 - j;
          if (at < 0) continue;
          light(
            walk[at],
            j == 0 ? _ease(math.min(1, f * 2)) : 1 - (j - 1 + f) / _tail,
          );
        }
      }
    }

    // Waiting: a comet's head laps every 2s while spiralling pole to pole.
    final head = (t / 2000) * _tau + yaw;
    final ahead = _tau / 2000 + _tau / period;
    double headLat(double tt) =>
        (70 * math.pi / 180) * (1 - 2 * ((tt % 6000) / 6000));
    final glow = math.min(1.0, 3 * math.sin(math.pi * ((t % 6000) / 6000)));
    final lens = look == _Look.searching ? _lensAt(t) : null;
    final tw = look == _Look.workingGyro
        ? 0.5 * math.sin((t / 2600) * _tau)
        : look == _Look.compactingSqueeze
            ? math.sin((t / 2600) * _tau)
            : 0.0;

    double? sweepAt, sweepHold;
    if (look == _Look.compacting || look == _Look.compactingFuse) {
      final u = (t % 2800) / 2800;
      final s = (u - 0.7) / 0.3;
      final double release;
      if (look == _Look.compactingFuse) {
        release = math.pow(1 - s, 3).toDouble();
      } else if (s < 0.45) {
        release = 1 - 1.25 * _ease(s / 0.45);
      } else if (s < 0.7) {
        release = -0.25 * math.pow(1 - (s - 0.45) / 0.25, 2);
      } else {
        release = 0;
      }
      sweepAt = -1.15 + 2.3 * math.min(1, u / 0.7);
      sweepHold = u < 0.7 ? 1 : release;
    }

    // A gradient that turns slowly through the orb tints every dot.
    final rect = Offset.zero & Size.square(size);
    final paint = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        colors: [from, Color.lerp(from, to, 0.5)!, to],
        transform: GradientRotation((t / 9000) * _tau),
      ).createShader(rect);

    for (var i = 0; i < pts.length; i++) {
      final x = pts[i][0], y = pts[i][1], z = pts[i][2];
      final turn = yaw + _twist * tw * y;
      final ly = tw != 0 ? math.sin(turn) : sy;
      final lc = tw != 0 ? math.cos(turn) : cy;
      final z1 = -x * ly + z * lc;
      var vx = x * lc + z * ly;
      var vy = y * ct - z1 * st;
      final vz = y * st + z1 * ct;
      final d = (vz + 1) / 2;
      var r = (0.5 + 1.4 * d) * rs;
      var a = math.max(0.0, (d - 0.3) / 0.7);

      if (lens != null) {
        final len = math.sqrt(vx * vx + vy * vy + vz * vz);
        final dot = (vx * lens[0] + vy * lens[1] + vz * lens[2]) / len;
        final ang = math.acos(math.min(1, dot));
        final w = ang < _lens ? math.pow(1 - math.pow(ang / _lens, 2), 2) : 0.0;
        a *= 1 - 0.55 * (1 - w);
        if (size <= 24) r *= 1 + 0.5 * w;
        if (w > 0) {
          vx *= 1 + 0.12 * w;
          vy *= 1 + 0.12 * w;
          vx += (vx - lens[0]) * 0.35 * w;
          vy += (vy - lens[1]) * 0.35 * w;
          r *= 1 + 0.9 * w;
          a += (1 - a) * w;
        }
      }
      if (sweepAt != null) {
        final q = vx;
        final w = _clamp01((sweepAt - q) / 0.2) * sweepHold!;
        final k = look == _Look.compacting ? 1.5 : 1.0;
        vx *= 1 - 0.2 * k * w;
        vy *= 1 - 0.2 * k * w;
        r *= 1 - 0.3 * k * w;
        if (look == _Look.compactingFuse) {
          a *= 1 - 0.5 * w;
          final g = math.exp(-math.pow((q - sweepAt) / 0.08, 2)) *
              math.max(0, sweepHold) *
              math.min(1, d / 0.5);
          r *= 1 + 0.8 * g;
          a += (1 - a) * g;
        }
      }
      if (look == _Look.working) {
        final u = t % 1700;
        final at = 1.3 - 2.6 * _ease(math.min(1, u / 1200));
        final q = vx * _ringAxis[0] + vy * _ringAxis[1] + vz * _ringAxis[2];
        final g = u < 1200 ? math.exp(-math.pow((q - at) / 0.2, 2)) : 0.0;
        r *= 1 + 0.6 * g;
        a += (1 - a) * g;
        final w = _clamp01((q - at) / 0.2) *
            (u < 1200 ? 1 : 1 - math.min(1, 1.6 * ((u - 1200) / 800)));
        vx *= 1 - 0.08 * w;
        vy *= 1 - 0.08 * w;
        r *= 1 - 0.15 * w;
      }
      if (look == _Look.searchingLighthouse) {
        a *= 0.5;
        final lr = math.sin(_lean), lc2 = math.cos(_lean);
        final across = vx * lc2 - vy * lr;
        final toward = -st * (vx * lr + vy * lc2) + ct * vz;
        final off =
            math.atan2(across, toward) - (((t / 2500) % 1) * _tau - math.pi);
        final dphi = ((((off + math.pi) % _tau) + _tau) % _tau) - math.pi;
        final beam = dphi < 0
            ? math.max(0.0, 1 + dphi / _trail)
            : math.exp(-math.pow(dphi / 0.45, 2));
        final g = beam * (0.25 + 0.75 * _clamp01((d - 0.4) / 0.3));
        r *= 1 + 0.6 * g;
        a += (1 - a) * g;
      }
      if (model.reasoning) {
        final spark = lit[i] ?? 0;
        a *= 0.5;
        if (spark > 0) {
          r *= 1 + 0.8 * spark;
          a += (1 - a) * spark;
        }
      }
      if (look == _Look.waiting) {
        final len = math.sqrt(x * x + y * y + z * z);
        final lat = math.asin(y / (len == 0 ? 1 : len));
        final lon = math.atan2(z, x);
        final off = math.atan2(math.sin(lon - head), math.cos(lon - head));
        final along = off * math.cos(lat);
        final g =
            math.exp(-math.pow((lat - headLat(t + off / ahead)) / 0.28, 2)) *
                math.exp(-math.pow(along / (off * ahead > 0 ? 0.12 : 1), 2));
        final w = glow * math.pow(g, 0.6);
        a = a * 0.5 + (1 - a * 0.5) * w;
        r *= 1 + 1.1 * w;
      }
      if (roll != 0) {
        final nx = vx * cr - vy * sr;
        final ny = vx * sr + vy * cr;
        vx = nx;
        vy = ny;
      }
      if (a <= 0.004) continue;
      paint.color = Color.fromRGBO(0, 0, 0, _clamp01(a));
      canvas.drawCircle(
        Offset(c + vx * radius, c - vy * radius),
        math.max(0.45, r),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_AgentOrbPainter oldDelegate) =>
      oldDelegate.model != model ||
      oldDelegate.from != from ||
      oldDelegate.to != to ||
      oldDelegate.dotSize != dotSize ||
      oldDelegate.tilt != tilt ||
      oldDelegate.time != time;
}
