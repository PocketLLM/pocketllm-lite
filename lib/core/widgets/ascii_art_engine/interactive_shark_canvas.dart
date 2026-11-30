import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'ascii_bitmap_renderer.dart';
import 'ascii_math_noise.dart';
import 'ascii_sculptures.dart';

/// Seamless pose bridge so the shark diving out of `OnboardingScreen` lands
/// in `ChatScreen` at the exact same normalized position, heading, velocity,
/// turn curve, and swim phase with zero visual jump or freeze.
class SharkDiveHandoff {
  SharkDiveHandoff._();

  static double? normX;
  static double? normY;
  static double? heading;
  static double? swimPhase;
  static double? speed;
  static double? turnRate;
  static double? timeSec;

  static void record({
    required double nx,
    required double ny,
    required double head,
    required double phase,
    double spd = 68.0,
    double turn = 0.0,
    double elapsedSec = 0.0,
  }) {
    normX = nx;
    normY = ny;
    heading = head;
    swimPhase = phase;
    speed = spd;
    turnRate = turn;
    timeSec = elapsedSec;
  }

  static ({
    double nx,
    double ny,
    double heading,
    double swimPhase,
    double speed,
    double turnRate,
    double timeSec,
  })? consume() {
    if (normX == null ||
        normY == null ||
        heading == null ||
        swimPhase == null) {
      return null;
    }
    final out = (
      nx: normX!,
      ny: normY!,
      heading: heading!,
      swimPhase: swimPhase!,
      speed: speed ?? 68.0,
      turnRate: turnRate ?? 0.0,
      timeSec: timeSec ?? 0.0,
    );
    normX = null;
    normY = null;
    heading = null;
    swimPhase = null;
    speed = null;
    turnRate = null;
    timeSec = null;
    return out;
  }
}

class _SharkRipple {
  _SharkRipple({
    required this.x,
    required this.y,
    required this.r,
    required this.maxR,
  });

  final double x;
  final double y;
  double r;
  final double maxR;
  double life = 1.0;
}

class _SharkBubble {
  _SharkBubble({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.glyphIdx,
  });

  double x;
  double y;
  final double vx;
  final double vy;
  final int glyphIdx;
  double life = 1.0;
}

/// Imperative controller allowing outer overlays or empty-chat backgrounds to
/// forward tap coordinates straight into the underwater ASCII shark simulation.
class InteractiveSharkController extends ChangeNotifier {
  double x = 205.0;
  double y = 300.0;
  double heading = -2.14;
  double turnRate = 0.0;
  double speed = 58.0;
  double swimPhase = 0.0;
  double burstTimer = 0.0;
  double timeSec = 0.0;

  double? _attractX;
  double? _attractY;
  double _attractLife = 0.0;

  bool _seeded = false;
  final math.Random _rng = math.Random();
  final List<_SharkRipple> _ripples = <_SharkRipple>[];
  final List<_SharkBubble> _bubbles = <_SharkBubble>[];

  void seedExplicit({
    required double x,
    required double y,
    required double heading,
    double turnRate = 0.0,
    double speed = 86.0,
    double swimPhase = 0.0,
    double timeSec = 0.0,
  }) {
    _seeded = true;
    this.x = x;
    this.y = y;
    this.heading = heading;
    this.turnRate = turnRate;
    this.speed = speed;
    this.swimPhase = swimPhase;
    this.timeSec = timeSec;
  }

  void ensureSeeded(Size size) {
    if (_seeded || size.isEmpty) return;
    _seeded = true;
    final handoff = SharkDiveHandoff.consume();
    if (handoff != null) {
      x = handoff.nx * size.width;
      y = handoff.ny * size.height;
      heading = handoff.heading;
      swimPhase = handoff.swimPhase;
      speed = handoff.speed;
      turnRate = handoff.turnRate;
      timeSec = handoff.timeSec;
    } else {
      x = size.width * 0.52;
      y = size.height * 0.36;
      heading = -2.14;
    }
  }

  /// Responds to user taps:
  /// - Tapping near the shark (`< 66dp`) triggers a burst-dart + bubble spray.
  /// - Tapping open water spawns an ASCII ripple ring and attracts the shark.
  void handleTap(Offset localPosition, {bool enableHaptics = true}) {
    final tx = localPosition.dx;
    final ty = localPosition.dy;
    final dist = math.sqrt((tx - x) * (tx - x) + (ty - y) * (ty - y));

    if (dist < 66.0) {
      if (enableHaptics) HapticFeedback.lightImpact();
      final away = math.atan2(y - ty, x - tx);
      heading = away + (_rng.nextDouble() - 0.5) * 0.45;
      speed = 238.0;
      burstTimer = 0.85;
      _attractLife = 0.0;
      _attractX = null;
      _attractY = null;
      _ripples.add(_SharkRipple(x: tx, y: ty, r: 8.0, maxR: 122.0));
      for (var i = 0; i < 9; i++) {
        final a = away + math.pi + (_rng.nextDouble() - 0.5) * 1.25;
        final spd = 28.0 + _rng.nextDouble() * 54.0;
        _bubbles.add(
          _SharkBubble(
            x: x,
            y: y,
            vx: math.cos(a) * spd,
            vy: math.sin(a) * spd,
            glyphIdx: i % AsciiEngineConstants.waterGlyphs.length,
          ),
        );
      }
    } else {
      if (enableHaptics) HapticFeedback.selectionClick();
      _ripples.add(_SharkRipple(x: tx, y: ty, r: 6.0, maxR: 92.0));
      _attractX = tx;
      _attractY = ty;
      _attractLife = 3.2;
      speed = math.max(speed, 140.0);
    }
    notifyListeners();
  }

  void step(double dt, Size size) {
    if (size.isEmpty) return;
    ensureSeeded(size);
    timeSec += dt;

    if (burstTimer > 0.0) {
      burstTimer = math.max(0.0, burstTimer - dt);
    }
    final hasAttract =
        _attractLife > 0.0 && _attractX != null && _attractY != null;
    final desiredSpd = burstTimer > 0.0
        ? 212.0
        : (hasAttract ? 132.0 : 56.0 + math.sin(timeSec * 0.7) * 10.0);
    speed += (desiredSpd - speed) * (1.0 - math.exp(-3.5 * dt));
    swimPhase += dt * (3.2 + (speed / 60.0) * 3.2);

    var desiredH = heading;
    if (hasAttract) {
      _attractLife -= dt;
      final dx = _attractX! - x;
      final dy = _attractY! - y;
      if (math.sqrt(dx * dx + dy * dy) < 26.0 || _attractLife <= 0.0) {
        _attractLife = 0.0;
        _attractX = null;
        _attractY = null;
      } else {
        desiredH = math.atan2(dy, dx);
      }
    }
    if (_attractX == null) {
      desiredH = heading +
          (math.sin(timeSec * 0.6) * 0.55 + math.cos(timeSec * 0.3) * 0.45) *
              dt *
              1.4;
    }

    var sx = math.cos(desiredH);
    var sy = math.sin(desiredH);
    const padX = 70.0, padTop = 105.0, padBot = 205.0;
    if (x < padX) {
      sx += ((padX - x) / padX) * 2.2;
    } else if (x > size.width - padX) {
      sx -= ((x - (size.width - padX)) / padX) * 2.2;
    }
    if (y < padTop) {
      sy += ((padTop - y) / padTop) * 2.2;
    } else if (y > size.height - padBot) {
      sy -= ((y - (size.height - padBot)) / padBot) * 2.4;
    }

    var err = math.atan2(sy, sx) - heading;
    while (err > math.pi) {
      err -= math.pi * 2.0;
    }
    while (err < -math.pi) {
      err += math.pi * 2.0;
    }
    final maxTurn = burstTimer > 0.0 ? 4.4 : 2.5;
    turnRate += (asciiClamp(err * 3.2, -maxTurn, maxTurn) - turnRate) *
        (1.0 - math.exp(-7.0 * dt));
    heading += turnRate * dt;
    x = asciiClamp(
      x + math.cos(heading) * speed * dt,
      24.0,
      math.max(24.0, size.width - 24.0),
    );
    y = asciiClamp(
      y + math.sin(heading) * speed * dt,
      40.0,
      math.max(40.0, size.height - 40.0),
    );

    for (var i = _ripples.length - 1; i >= 0; i--) {
      final rp = _ripples[i];
      rp.life -= dt * 0.95;
      rp.r += (rp.maxR - rp.r) * (1.0 - math.exp(-4.2 * dt));
      if (rp.life <= 0.0) {
        _ripples.removeAt(i);
      }
    }

    for (var i = _bubbles.length - 1; i >= 0; i--) {
      final b = _bubbles[i];
      b.life -= dt * 0.78;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      if (b.life <= 0.0) {
        _bubbles.removeAt(i);
      }
    }

    notifyListeners();
  }
}

/// Full-bleed interactive ASCII & Bayer-halftone Bitmap underwater shark canvas.
///
/// Automatically sleeps its ticker when off-route, backgrounded, or when
/// system `disableAnimations` is enabled.
class InteractiveSharkCanvas extends StatefulWidget {
  const InteractiveSharkCanvas({
    super.key,
    this.controller,
    this.dimmedForActiveChat = false,
    this.interactive = true,
    this.enableHaptics = true,
    this.paintAtmosphere = true,
  });

  final InteractiveSharkController? controller;

  /// When true (`hasConversation` in Chat), smoothly dims to `0.13` opacity
  /// and ignores pointer hits so chat text remains crisp and readable.
  final bool dimmedForActiveChat;

  final bool interactive;
  final bool enableHaptics;
  final bool paintAtmosphere;

  @override
  State<InteractiveSharkCanvas> createState() => _InteractiveSharkCanvasState();
}

class _InteractiveSharkCanvasState extends State<InteractiveSharkCanvas>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late InteractiveSharkController _internalController;
  late final Ticker _ticker;
  final AsciiFieldCompositor _compositor = AsciiFieldCompositor();

  Duration _lastElapsed = Duration.zero;
  double _pendingDt = 0;

  /// The ASCII field reads smoothly at 30 fps; drawing it at 60-120 fps
  /// doubles the work for no visible gain.
  static const double _frameInterval = 1 / 30;
  Size _lastSize = Size.zero;
  bool _appResumed = true;
  bool _reduceMotion = false;
  bool _routeActive = true;

  InteractiveSharkController get _ctrl =>
      widget.controller ?? _internalController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _internalController = InteractiveSharkController();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _routeActive = ModalRoute.of(context)?.isCurrent ?? true;
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant InteractiveSharkCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  void _syncTicker() {
    // A dimmed shark behind a conversation stays still: animating it there
    // only takes CPU from the model that is generating the reply.
    final shouldRun = _appResumed &&
        !_reduceMotion &&
        _routeActive &&
        !widget.dimmedForActiveChat;
    if (shouldRun && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _pendingDt = 0;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (routeCurrent != _routeActive) {
      _routeActive = routeCurrent;
      if (!_routeActive) {
        _ticker.stop();
        return;
      }
    }

    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.04);
    _lastElapsed = elapsed;
    _pendingDt += dt;
    if (_pendingDt < _frameInterval) return;
    final step = _pendingDt.clamp(0.001, 0.05);
    _pendingDt = 0;
    if (!_lastSize.isEmpty) {
      _ctrl.step(step, _lastSize);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _internalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AsciiEnginePalette.of(
      isDark ? Brightness.dark : Brightness.light,
    );

    Widget canvasTree = LayoutBuilder(
      builder: (context, constraints) {
        final nextSize = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 404.0,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 820.0,
        );
        _lastSize = nextSize;
        _ctrl.ensureSeeded(nextSize);

        return RepaintBoundary(
          child: CustomPaint(
            size: nextSize,
            painter: _InteractiveSharkPainter(
              controller: _ctrl,
              compositor: _compositor,
              palette: palette,
              paintAtmosphere: widget.paintAtmosphere,
            ),
          ),
        );
      },
    );

    if (widget.interactive && !widget.dimmedForActiveChat) {
      canvasTree = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: (details) => _ctrl.handleTap(
          details.localPosition,
          enableHaptics: widget.enableHaptics,
        ),
        child: canvasTree,
      );
    } else {
      canvasTree = IgnorePointer(child: canvasTree);
    }

    return AnimatedOpacity(
      opacity: widget.dimmedForActiveChat ? 0.13 : 1.0,
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      child: canvasTree,
    );
  }
}

class _InteractiveSharkPainter extends CustomPainter {
  _InteractiveSharkPainter({
    required this.controller,
    required this.compositor,
    required this.palette,
    required this.paintAtmosphere,
  }) : super(repaint: controller);

  final InteractiveSharkController controller;
  final AsciiFieldCompositor compositor;
  final AsciiEnginePalette palette;
  final bool paintAtmosphere;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (paintAtmosphere) {
      // Soft ocean top radial atmosphere wash
      final washRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.58);
      final washAlpha = palette.washAlpha * 0.48;
      final washColor = const Color(0xFF38BDF8);
      canvas.save();
      canvas.translate(size.width * 0.5, -size.height * 0.04);
      canvas.scale(1.0, 0.68);
      final r = size.width * 0.96;
      canvas.drawCircle(
        Offset.zero,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              washColor.withValues(alpha: washAlpha),
              washColor.withValues(alpha: washAlpha * 0.34),
              washColor.withValues(alpha: 0.0),
            ],
            stops: const <double>[0.0, 0.46, 0.88],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r)),
      );
      canvas.restore();
      // Suppress unused warning on washRect while keeping readable bounds intent
      assert(!washRect.isEmpty);
    }

    compositor.ensureGrid(size.width, size.height);
    compositor.drawMicroDotGrid(
      canvas,
      isDark: palette.isDark,
      rCol: 56,
      gCol: 189,
      bCol: 248,
      alphaScale: 0.9,
    );

    compositor.clearField();
    final rot = controller.heading + math.pi;
    final cosA = math.cos(rot), sinA = math.sin(rot);
    final scale = math.min(size.width, size.height) * 0.37;
    final sharkPts = AsciiSculptureRegistry.shark;
    final cols = compositor.gridCols;
    final rows = compositor.gridRows;
    final fld = compositor.field;
    const cell = AsciiEngineConstants.cell;

    for (var i = 0; i < sharkPts.length; i++) {
      final sp = sharkPts[i];
      final u = sp.u, v = sp.v;
      final spineNorm = asciiClamp((u + 0.96) / 2.28, 0.0, 1.0);
      final swv = math.sin(controller.swimPhase - u * 2.9) *
          (0.015 + math.pow(spineNorm, 1.8).toDouble() * 0.25);
      final turnBend = -controller.turnRate * 0.13 * (u * u);
      final lv = v + swv + turnBend;
      final px = controller.x + (u * cosA - lv * sinA) * scale;
      final py = controller.y + (u * sinA + lv * cosA) * scale;
      final gx = (px / cell).floor();
      final gy = (py / cell).floor();
      if (gx < 1 || gx >= cols - 1 || gy < 1 || gy >= rows - 1) continue;
      final idx = gy * cols + gx;
      final w = sp.w;
      fld[idx] += w * 0.62;
      fld[idx - 1] += w * 0.14;
      fld[idx + 1] += w * 0.14;
      fld[idx - cols] += w * 0.14;
      fld[idx + cols] += w * 0.14;
    }

    compositor.beginBatch();
    compositor.buildFieldSprites(
      isDark: palette.isDark,
      rCol: 56,
      gCol: 189,
      bCol: 248,
      timeSec: controller.timeSec,
      morphScramble: 0.0,
      globalFade: 0.94,
      voiceColorMix: 0.0,
      voicePalette: null,
      stageCX: size.width * 0.5,
      stageCY: size.height * 0.5,
      stageScale: 160.0,
    );

    // Expanding ASCII water ripples (`·` and `o`)
    for (final rp in controller._ripples) {
      final a = (rp.life * (palette.isDark ? 0.62 : 0.44)).clamp(0.0, 1.0);
      final col = palette.isDark
          ? const Color(0xFF7DD3FC).withValues(alpha: a)
          : const Color(0xFF111318).withValues(alpha: a);
      for (var j = 0; j < 16; j++) {
        final ang = (j / 16) * math.pi * 2.0 + rp.r * 0.02;
        compositor.addWaterGlyph(
          waterGlyphIndex: j % 2 == 0 ? 5 : 1, // '·' or 'o'
          x: rp.x + math.cos(ang) * rp.r,
          y: rp.y + math.sin(ang) * rp.r,
          size: 11.5,
          color: col,
        );
      }
    }

    // Burst-dart bubble spray particles
    for (final b in controller._bubbles) {
      final a = (b.life * (palette.isDark ? 0.65 : 0.45)).clamp(0.0, 1.0);
      final col = palette.isDark
          ? const Color(0xFFBAE6FD).withValues(alpha: a)
          : const Color(0xFF111318).withValues(alpha: a);
      compositor.addWaterGlyph(
        waterGlyphIndex: b.glyphIdx,
        x: b.x,
        y: b.y,
        size: 12.0,
        color: col,
      );
    }

    compositor.flushToCanvas(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _InteractiveSharkPainter oldDelegate) =>
      oldDelegate.palette != palette ||
      oldDelegate.paintAtmosphere != paintAtmosphere ||
      oldDelegate.controller != controller;
}
