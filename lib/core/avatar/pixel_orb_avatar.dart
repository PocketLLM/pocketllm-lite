import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'pixel_orb_engine.dart';

/// The shared clock one orb paints from. A painter listens to it, so a frame
/// repaints only the orb's own layer; no widget rebuilds.
class _OrbClock extends ChangeNotifier {
  int version = 0;
  double time = 3.0;
  double speed = 0;
  double think = 0;
  double voice = 0;
  double stream = 0;
  double streamPhase = 0;
  double pulseAge = 99;
  double pulseX = 0.5;
  double pulseY = 0.5;

  void bump() {
    version++;
    notifyListeners();
  }
}

/// A deterministic, living pixel-mosaic avatar: an N by N grid of tiles whose
/// colours drift smoothly. The same seed always gives the same look.
///
/// Performance notes: it paints inside a [RepaintBoundary]; it repaints via a
/// listenable, not `setState`; the ticker runs only while something is moving
/// (and stops completely at [PixelOrbMotion.staticFrame]); it stops while the
/// app is in the background or the widget is off-screen (`TickerMode`); and it
/// holds still when the system asks for reduced motion.
class PixelOrbAvatar extends StatefulWidget {
  const PixelOrbAvatar({
    super.key,
    required this.seed,
    this.fallbackKey = 'agent',
    this.size = 40,
    this.motion = PixelOrbMotion.staticFrame,
    this.gridSize = 8,
    this.ringColor,
    this.ringWidth = 2,
    this.semanticLabel,
    this.pulseOnTap = true,
  });

  /// The stored `av1_xxxxxxxx` seed. May be null for records that predate
  /// avatars; [fallbackKey] then gives a stable look.
  final String? seed;

  /// A stable key (such as a persona id) used when [seed] is missing.
  final String fallbackKey;

  /// Width and height in logical pixels.
  final double size;

  final PixelOrbMotion motion;

  /// Tiles per side.
  final int gridSize;

  /// Draws a ring of this colour around the orb (for example, the accent of a
  /// selected persona). Use theme colours or [PixelOrbEngine.accentColor].
  final Color? ringColor;
  final double ringWidth;

  /// Read by screen readers. Without it the orb is decorative and hidden from
  /// assistive technology.
  final String? semanticLabel;

  /// Sends a soft ripple across the orb when it is tapped. It never consumes
  /// the tap, so a parent list row or button still receives it.
  final bool pulseOnTap;

  @override
  State<PixelOrbAvatar> createState() => _PixelOrbAvatarState();
}

class _PixelOrbAvatarState extends State<PixelOrbAvatar>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _easeRate = 4.5; // per second
  static const double _pulseLength = 1.1; // seconds
  static const double _tapSlop = 18;
  static const Duration _tapMaxDuration = Duration(milliseconds: 350);

  final _OrbClock _clock = _OrbClock();
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  bool _reduceMotion = false;
  bool _started = false;
  Offset? _downPosition;
  Duration? _downTime;

  PixelOrbMotion get _effectiveMotion =>
      _reduceMotion ? PixelOrbMotion.staticFrame : widget.motion;

  @override
  void initState() {
    super.initState();
    // Created here, not lazily: dispose must never create a ticker.
    _ticker = createTicker(_onTick);
    WidgetsBinding.instance.addObserver(this);
    _snapToTarget();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    final first = !_started;
    _started = true;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      _snapToTarget();
      _syncTicker();
    } else if (first) {
      // The initial motion (for example calm) must start its ticker.
      _syncTicker();
    }
  }

  @override
  void didUpdateWidget(PixelOrbAvatar old) {
    super.didUpdateWidget(old);
    if (old.motion != widget.motion) {
      _syncTicker();
    }
    if (old.seed != widget.seed ||
        old.fallbackKey != widget.fallbackKey ||
        old.gridSize != widget.gridSize) {
      _clock.bump();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    _ticker.muted = !active;
    if (active) _lastElapsed = _ticker.isActive ? _lastElapsed : Duration.zero;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  /// Puts the clock at the current target without animating (first build, or
  /// when reduced motion toggles).
  void _snapToTarget() {
    final p = PixelOrbMotionProfile.of(_effectiveMotion);
    _clock
      ..speed = p.speed
      ..think = p.think
      ..voice = p.voice
      ..stream = p.stream;
  }

  bool get _settled {
    final p = PixelOrbMotionProfile.of(_effectiveMotion);
    return p.speed == 0 &&
        _clock.speed < 0.01 &&
        _clock.think < 0.003 &&
        _clock.voice < 0.003 &&
        _clock.stream < 0.003 &&
        _clock.pulseAge >= _pulseLength;
  }

  void _syncTicker() {
    if (_settled) {
      final wasActive = _ticker.isActive;
      if (wasActive) _ticker.stop();
      _clock
        ..speed = 0
        ..think = 0
        ..voice = 0
        ..stream = 0;
      // Repaint the resting frame once after motion stops.
      if (wasActive) _clock.bump();
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    if (dt <= 0) return;
    if (dt > 0.1) dt = 0.1; // after a pause, do not jump

    final target = PixelOrbMotionProfile.of(_effectiveMotion);
    final k = 1.0 - math.exp(-dt * _easeRate);

    _clock
      ..speed += (target.speed - _clock.speed) * k
      ..think += (target.think - _clock.think) * k
      ..voice += (target.voice - _clock.voice) * k
      ..stream += (target.stream - _clock.stream) * k;

    _clock.time += dt * _clock.speed;
    _clock.streamPhase += dt * _clock.stream * _clock.speed;
    if (_clock.pulseAge < _pulseLength) _clock.pulseAge += dt;

    _clock.bump();

    if (_settled) _syncTicker();
  }

  void _onPointerDown(PointerDownEvent e) {
    _downPosition = e.localPosition;
    _downTime = e.timeStamp;
  }

  void _onPointerUp(PointerUpEvent e) {
    final start = _downPosition;
    final startTime = _downTime;
    _downPosition = null;
    _downTime = null;
    if (start == null || startTime == null) return;
    if ((e.localPosition - start).distance > _tapSlop) return;
    if (e.timeStamp - startTime > _tapMaxDuration) return;
    if (_reduceMotion) return;

    final s = widget.size <= 0 ? 1.0 : widget.size;
    _clock
      ..pulseX = (e.localPosition.dx / s).clamp(0.0, 1.0)
      ..pulseY = (e.localPosition.dy / s).clamp(0.0, 1.0)
      ..pulseAge = 0;
    _syncTicker();
  }

  @override
  Widget build(BuildContext context) {
    final genome =
        PixelOrbEngine.genomeFor(widget.seed, fallbackKey: widget.fallbackKey);
    final dpr = MediaQuery.devicePixelRatioOf(context);

    Widget orb = CustomPaint(
      size: Size.square(widget.size),
      painter: _PixelOrbPainter(
        clock: _clock,
        genome: genome,
        gridSize: widget.gridSize,
        devicePixelRatio: dpr,
        ringColor: widget.ringColor,
        ringWidth: widget.ringWidth,
      ),
    );

    if (widget.pulseOnTap) {
      orb = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: _onPointerDown,
        onPointerUp: _onPointerUp,
        child: orb,
      );
    }

    orb = RepaintBoundary(
        child: SizedBox.square(dimension: widget.size, child: orb));

    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: orb);
    return Semantics(
        label: label, image: true, child: ExcludeSemantics(child: orb));
  }
}

class _PixelOrbPainter extends CustomPainter {
  _PixelOrbPainter({
    required this.clock,
    required this.genome,
    required this.gridSize,
    required this.devicePixelRatio,
    required this.ringColor,
    required this.ringWidth,
  })  : _buffer = PixelOrbFrameBuffer(gridSize),
        _vignette = Color(PixelOrbEngine.hslToArgb(
          genome.stopsH[0],
          genome.stopsS[0],
          genome.stopsL[0] * 0.7,
        )),
        super(repaint: clock);

  final _OrbClock clock;
  final PixelOrbGenome genome;
  final int gridSize;
  final double devicePixelRatio;
  final Color? ringColor;
  final double ringWidth;

  final PixelOrbFrameBuffer _buffer;
  final Color _vignette;
  final Paint _tilePaint = Paint()..isAntiAlias = false;
  int _solvedVersion = -1;

  @override
  void paint(Canvas canvas, Size size) {
    final hasRing = ringColor != null && ringWidth > 0;
    final inset = hasRing ? ringWidth + 1.5 : 0.0;
    final side = size.shortestSide - inset * 2;
    if (side <= 0) return;

    if (_solvedVersion != clock.version) {
      _buffer.ensureGridSize(gridSize);
      _buffer.solve(
        genome: genome,
        timeSec: clock.time,
        thinkMix: clock.think,
        voiceMix: clock.voice,
        streamMix: clock.stream,
        streamPhase: clock.streamPhase,
        pulseAge: clock.pulseAge,
        pulseX: clock.pulseX,
        pulseY: clock.pulseY,
      );
      _solvedVersion = clock.version;
    }

    final orbRect = Rect.fromLTWH(inset, inset, side, side);

    canvas.save();
    canvas.clipPath(Path()..addOval(orbRect));

    // Tile edges land on whole device pixels, so no seams and no blur.
    final dpr = devicePixelRatio;
    final originPx = inset * dpr;
    final sidePx = side * dpr;
    final pixels = _buffer.argbPixels;

    for (var gy = 0; gy < gridSize; gy++) {
      final top = (originPx + (gy * sidePx / gridSize)).roundToDouble() / dpr;
      final bottom =
          (originPx + ((gy + 1) * sidePx / gridSize)).roundToDouble() / dpr;
      for (var gx = 0; gx < gridSize; gx++) {
        final left =
            (originPx + (gx * sidePx / gridSize)).roundToDouble() / dpr;
        final right =
            (originPx + ((gx + 1) * sidePx / gridSize)).roundToDouble() / dpr;
        _tilePaint.color = Color(pixels[gy * gridSize + gx]);
        canvas.drawRect(Rect.fromLTRB(left, top, right, bottom), _tilePaint);
      }
    }

    // A soft vignette in the orb's own darkest tone gives it depth.
    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [
          _vignette.withValues(alpha: 0),
          _vignette.withValues(alpha: 0.42),
        ],
        stops: const [0.62, 1.0],
      ).createShader(orbRect);
    canvas.drawRect(orbRect, vignette);
    canvas.restore();

    if (hasRing) {
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
        ..isAntiAlias = true
        ..color = ringColor!;
      canvas.drawCircle(
        size.center(Offset.zero),
        (size.shortestSide - ringWidth) / 2,
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(_PixelOrbPainter old) =>
      old.genome.seed != genome.seed ||
      old.gridSize != gridSize ||
      old.devicePixelRatio != devicePixelRatio ||
      old.ringColor != ringColor ||
      old.ringWidth != ringWidth;
}

/// A tight, overlapping row of orbs for a swarm of agents, with a "+N" chip
/// when there are more than [maxVisible]. Colours come from the theme.
class PixelOrbSwarmCluster extends StatelessWidget {
  const PixelOrbSwarmCluster({
    super.key,
    required this.seeds,
    this.orbSize = 28,
    this.maxVisible = 4,
    this.overlap = 0.34,
    this.motion = PixelOrbMotion.staticFrame,
    this.semanticLabel,
  });

  final List<String?> seeds;
  final double orbSize;
  final int maxVisible;

  /// Fraction of each orb hidden under its neighbour.
  final double overlap;

  final PixelOrbMotion motion;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visible = seeds.length > maxVisible ? maxVisible : seeds.length;
    final extra = seeds.length - visible;
    final step = orbSize * (1 - overlap);
    final border = orbSize >= 24 ? 2.0 : 1.5;
    final slot = orbSize + border * 2;
    final count = visible + (extra > 0 ? 1 : 0);
    final width = count == 0 ? 0.0 : step * (count - 1) + slot;

    final children = <Widget>[];
    for (var i = 0; i < visible; i++) {
      children.add(Positioned(
        left: step * i,
        top: 0,
        child: Container(
          width: slot,
          height: slot,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surface,
          ),
          child: PixelOrbAvatar(
            seed: seeds[i],
            fallbackKey: 'swarm-$i',
            size: orbSize,
            motion: motion,
            pulseOnTap: false,
          ),
        ),
      ));
    }
    if (extra > 0) {
      children.add(Positioned(
        left: step * visible,
        top: 0,
        child: Container(
          width: slot,
          height: slot,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surface,
          ),
          child: Container(
            width: orbSize,
            height: orbSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.surfaceContainerHighest,
            ),
            child: Text(
              '+$extra',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ),
      ));
    }

    final cluster = SizedBox(
      width: width,
      height: slot,
      child: Stack(clipBehavior: Clip.none, children: children),
    );

    return Semantics(
      label: semanticLabel ?? '${seeds.length} agents',
      child: ExcludeSemantics(child: cluster),
    );
  }
}
