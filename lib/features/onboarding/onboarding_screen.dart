import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/widgets/ascii_art_engine/ascii_art_engine.dart';

enum _OnboardingMode { onboarding, diving }

class _DiveParticle {
  const _DiveParticle({
    required this.u,
    required this.v,
    required this.w,
    required this.tx,
    required this.ty,
    required this.angle,
    required this.eddyAmp,
    required this.eddyDir,
    required this.swirl,
    required this.driftX,
    required this.driftY,
    required this.delay,
  });

  final double u;
  final double v;
  final double w;
  final double tx;
  final double ty;
  final double angle;
  final double eddyAmp;
  final double eddyDir;
  final double swirl;
  final double driftX;
  final double driftY;
  final double delay;
}

class _DiveWakeDroplet {
  _DiveWakeDroplet({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.glyphIdx,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  final int glyphIdx;
}

/// Live simulation controller driving the 5-Act 1,280-point 3D morphing
/// sculptures, spring page scrubbing, voice spectrum rerolls, and the 3D shark
/// dive + full-screen pixel spread into `/chat`.
class _OnboardingSimState extends ChangeNotifier {
  _OnboardingSimState() {
    voicePalette = VoiceSpectrumPalette.fromSeed(0x5A7F31B9, _voiceHueCursor);
    sceneRgb[3] = <int>[
      voicePalette.anchorR,
      voicePalette.anchorG,
      voicePalette.anchorB,
    ];
  }

  // Dynamic per-slide atmospheric top wash & ASCII tint RGB
  final List<List<int>> sceneRgb = <List<int>>[
    <int>[14, 165, 233], // Slide 1: Rotating 3D Globe Core
    <int>[16, 185, 129], // Slide 2: Offline Padlock (Emerald)
    <int>[45, 99, 235], // Slide 3: Connected Apps Trio (Cobalt)
    <int>[168, 85, 247], // Slide 4: Colorful Pixel Voice Wave (dynamic anchor)
    <int>[56, 189, 248], // Slide 5: Swimming ASCII Shark (Ocean Cyan)
  ];

  _OnboardingMode mode = _OnboardingMode.onboarding;

  double progress = 0.0;
  int target = 0;
  double vel = 0.0;
  bool dragging = false;
  double dragVel = 0.0;

  double tiltX = 0.0;
  double tiltY = 0.0;
  double targetTiltX = 0.0;
  double targetTiltY = 0.0;
  double rippleX = 0.0;
  double rippleY = 0.0;
  double rippleLife = 0.0;

  double timeSec = 0.0;
  int lastVisitedSlide = 0;

  double _voiceHueCursor = 196.0;
  late VoiceSpectrumPalette voicePalette;
  final math.Random _rng = math.Random();

  // Shark dive & stratified pixel spread state
  double diveTime = 0.0;
  double diveStartPhase = 0.0;
  double diveWakeTimer = 0.0;
  bool diveHandoffEmitted = false;
  final InteractiveSharkController ambientShark = InteractiveSharkController();
  final List<_DiveParticle> diveParticles = <_DiveParticle>[];
  final List<_DiveWakeDroplet> diveWake = <_DiveWakeDroplet>[];

  int get nearestSlide =>
      progress.round().clamp(0, AsciiEngineConstants.numScenes - 1);

  Color get currentSceneColor {
    final p = asciiClamp(
      progress,
      0.0,
      (AsciiEngineConstants.numScenes - 1).toDouble(),
    );
    final i0 = math.min(AsciiEngineConstants.numScenes - 1, p.floor());
    final i1 = math.min(AsciiEngineConstants.numScenes - 1, i0 + 1);
    final ease = asciiSmoothstep(0.0, 1.0, p - i0);
    final c0 = sceneRgb[i0];
    final c1 = sceneRgb[i1];
    return Color.fromARGB(
      255,
      asciiLerp(c0[0].toDouble(), c1[0].toDouble(), ease).round(),
      asciiLerp(c0[1].toDouble(), c1[1].toDouble(), ease).round(),
      asciiLerp(c0[2].toDouble(), c1[2].toDouble(), ease).round(),
    );
  }

  void rerollVoiceColors() {
    _voiceHueCursor = (_voiceHueCursor +
            AsciiEngineConstants.goldenAngle +
            _rng.nextDouble() * 28.0) %
        360.0;
    final seed =
        (DateTime.now().microsecondsSinceEpoch ^ _rng.nextInt(0x7FFFFFFF)) &
            0xFFFFFFFF;
    voicePalette = VoiceSpectrumPalette.fromSeed(seed, _voiceHueCursor);
    sceneRgb[3] = <int>[
      voicePalette.anchorR,
      voicePalette.anchorG,
      voicePalette.anchorB,
    ];
    notifyListeners();
  }

  void goToPage(int idx) {
    if (mode != _OnboardingMode.onboarding) return;
    final clamped = idx.clamp(0, AsciiEngineConstants.numScenes - 1);
    if (clamped == 3 && target != 3) {
      rerollVoiceColors();
    }
    target = clamped;
    notifyListeners();
  }

  void beginDive(Size viewportSize) {
    if (mode != _OnboardingMode.onboarding) return;
    progress = 4.0;
    target = 4;
    vel = 0.0;

    mode = _OnboardingMode.diving;
    diveTime = 0.0;
    diveStartPhase = timeSec * 4.3;
    diveHandoffEmitted = false;
    diveWake.clear();
    diveWakeTimer = 0.0;

    final fw = viewportSize.width > 20 ? viewportSize.width : 404.0;
    final fh = viewportSize.height > 20 ? viewportSize.height : 820.0;

    // Seed the live autonomous chat shark right where the splash clears so
    // it glides continuously into ChatScreen without ever pausing or freezing.
    ambientShark.seedExplicit(
      x: fw * 0.52,
      y: fh * 0.42,
      heading: -2.08,
      turnRate: 0.25,
      speed: 92.0,
      swimPhase: diveStartPhase,
      timeSec: timeSec,
    );
    final sharkPts = AsciiSculptureRegistry.shark;
    final rng = Mulberry32(
      DateTime.now().millisecondsSinceEpoch & 0xFFFFFFFF,
    );

    const stratCols = 32;
    final stratRows = math.max(1, (sharkPts.length / stratCols).ceil());
    final shuffled = List<int>.generate(sharkPts.length, (i) => i);
    for (var sh = shuffled.length - 1; sh > 0; sh--) {
      final swp = (rng.nextDouble() * (sh + 1)).floor();
      final tmp = shuffled[sh];
      shuffled[sh] = shuffled[swp];
      shuffled[swp] = tmp;
    }

    diveParticles.clear();
    final originX = fw * 0.50;
    final originY = fh * 0.52;
    for (var i = 0; i < sharkPts.length; i++) {
      final sp = sharkPts[i];
      final u = sp.u;
      final v = sp.v;
      final cellIdx = shuffled[i];
      final sc = cellIdx % stratCols;
      final sr = cellIdx ~/ stratCols;
      final tx = ((sc + rng.nextDouble()) / stratCols) * fw;
      final ty = ((sr + rng.nextDouble()) / stratRows) * fh;
      final spreadAng = math.atan2(ty - originY, tx - originX);
      final noseToTail = asciiClamp((u + 1.0) / 2.34, 0.0, 1.0);

      diveParticles.add(
        _DiveParticle(
          u: u,
          v: v,
          w: sp.w,
          tx: tx,
          ty: ty,
          angle: spreadAng,
          eddyAmp: 22.0 + rng.nextDouble() * 44.0,
          eddyDir: rng.nextDouble() > 0.5 ? 1.0 : -1.0,
          swirl: (rng.nextDouble() - 0.5) * 2.2,
          driftX: (rng.nextDouble() - 0.5) * 34.0,
          driftY: -16.0 - rng.nextDouble() * 32.0,
          delay: noseToTail * 0.28 + rng.nextDouble() * 0.14,
        ),
      );
    }

    notifyListeners();
  }

  /// Steps simulation by `dt` seconds using frame-rate-independent sub-steps.
  /// Returns `true` when the dive completes.
  bool step(double dt, Size size) {
    final totalDt = dt.clamp(0.001, 1.0);
    final subSteps = math.max(1, (totalDt / 0.016).ceil());
    final sdt = totalDt / subSteps;
    for (var s = 0; s < subSteps; s++) {
      if (_stepSub(sdt, size)) {
        notifyListeners();
        return true;
      }
    }
    notifyListeners();
    return false;
  }

  bool _stepSub(double dt, Size size) {
    timeSec += dt;

    if (mode == _OnboardingMode.onboarding) {
      if (!dragging) {
        final force = (target - progress) * 195.0 - vel * 22.0;
        vel += force * dt;
        progress += vel * dt;
        if ((target - progress).abs() < 0.0006 && vel.abs() < 0.002) {
          progress = target.toDouble();
          vel = 0.0;
        }
      }

      final easeTouch = 1.0 - math.exp(-8.5 * dt);
      tiltX += (targetTiltX - tiltX) * easeTouch;
      tiltY += (targetTiltY - tiltY) * easeTouch;

      if (rippleLife > 0.0) {
        rippleLife = math.max(0.0, rippleLife - dt * 1.15);
      }

      if (voicePalette.pulseAge < 1.5) {
        voicePalette.pulseAge += dt;
      }

      final nearest = nearestSlide;
      if (nearest != lastVisitedSlide) {
        if (nearest == 3) {
          rerollVoiceColors();
        }
        lastVisitedSlide = nearest;
      }

      return false;
    }

    // Diving & full-screen pixel spread mode
    diveTime += dt;
    final T = diveTime;
    final fw = size.width > 20 ? size.width : 404.0;
    final fh = size.height > 20 ? size.height : 820.0;
    final diveT = asciiSmoothstep(0.0, 0.68, T);

    final startX = fw * 0.50;
    final startY = fh * 0.34;
    final diveX =
        startX + math.sin(diveT * math.pi * 1.15) * 44.0 - diveT * 24.0;
    final diveY = startY -
        math.sin(asciiClamp(T / 0.24, 0.0, 1.0) * math.pi) * 26.0 +
        math.pow(diveT, 1.42).toDouble() * (fh * 0.25);

    const baseAng = -2.14 + math.pi;
    final bankTurn = math.sin(diveT * math.pi) * 0.58;
    final diveAng = baseAng + diveT * 1.24 + bankTurn * 0.32;
    final cosD = math.cos(diveAng);
    final sinD = math.sin(diveAng);

    final depthZ = math.sin(diveT * math.pi) * 0.42 - diveT * 0.22;
    final perspDive = 2.6 / (2.6 - depthZ * 0.55);
    final diveScale =
        math.min(fw, fh * 0.45) * asciiLerp(0.47, 0.62, diveT) * perspDive;

    // Trailing ASCII wake droplets off fins & tail during Phase 1
    if (T < 0.72) {
      diveWakeTimer += dt;
      if (diveWakeTimer > 0.026) {
        diveWakeTimer = 0.0;
        final tailU = 0.85 + _rng.nextDouble() * 0.38;
        final tailV = (_rng.nextDouble() - 0.5) * 0.32;
        diveWake.add(
          _DiveWakeDroplet(
            x: diveX + (tailU * cosD - tailV * sinD) * diveScale,
            y: diveY + (tailU * sinD + tailV * cosD) * diveScale,
            vx: cosD * 28.0 + (_rng.nextDouble() - 0.5) * 36.0,
            vy: sinD * 28.0 - 18.0 - _rng.nextDouble() * 24.0,
            life: 0.75 + _rng.nextDouble() * 0.45,
            glyphIdx: _rng.nextInt(AsciiEngineConstants.waterGlyphs.length),
          ),
        );
      }
    }

    for (var i = diveWake.length - 1; i >= 0; i--) {
      final wk = diveWake[i];
      wk.life -= dt * 0.95;
      if (wk.life <= 0.0) {
        diveWake.removeAt(i);
        continue;
      }
      wk.x += wk.vx * dt;
      wk.y += wk.vy * dt;
      wk.vx *= math.exp(-1.6 * dt);
      wk.vy *= math.exp(-1.2 * dt);
    }

    // Advance the live autonomous chat shark continuously as the pixel splash
    // clears so it is already swimming smoothly into Chat with zero freeze.
    if (T >= 0.84) {
      ambientShark.step(dt, Size(fw, fh));
    }

    if (T >= 1.46 && !diveHandoffEmitted) {
      diveHandoffEmitted = true;
      SharkDiveHandoff.record(
        nx: (ambientShark.x / fw).clamp(0.08, 0.92),
        ny: (ambientShark.y / fh).clamp(0.10, 0.86),
        head: ambientShark.heading,
        phase: ambientShark.swimPhase,
        spd: ambientShark.speed,
        turn: ambientShark.turnRate,
        elapsedSec: ambientShark.timeSec,
      );
      return true;
    }

    return false;
  }

  @override
  void dispose() {
    ambientShark.dispose();
    super.dispose();
  }
}

/// Cinematic 5-Act 3D ASCII/Bitmap Morphing Onboarding & Shark Dive Screen.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final _OnboardingSimState _sim;
  late final Ticker _ticker;
  final AsciiFieldCompositor _compositor = AsciiFieldCompositor();
  final FocusNode _keyboardFocus = FocusNode(debugLabel: 'onboarding_keys');

  Duration _lastElapsed = Duration.zero;
  Size _viewportSize = const Size(404, 820);
  bool _reduceMotion = false;
  bool _navigated = false;

  // Drag gesture state
  double _dragStartX = 0.0;
  double _dragStartY = 0.0;
  double _dragStartProg = 0.0;
  double _lastDragX = 0.0;
  int _lastDragMs = 0;
  double _movedDist = 0.0;
  Timer? _wheelSnapTimer;

  static const List<String> _headlines = <String>[
    'AI that lives\non your phone.',
    'Private by\narchitecture.',
    'Acts on your apps,\nwith your say.',
    'Speak naturally.\nShape personas.',
    'Your pocket engine\nis ready.',
  ];

  @override
  void initState() {
    super.initState();
    _sim = _OnboardingSimState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _wheelSnapTimer?.cancel();
    _ticker.dispose();
    _keyboardFocus.dispose();
    _sim.dispose();
    super.dispose();
  }

  void _haptic() {
    if (ref.read(storageServiceProvider).getSetting(
              AppConstants.hapticFeedbackKey,
              defaultValue: true,
            ) ==
        true) {
      HapticFeedback.selectionClick();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.9);
    _lastElapsed = elapsed;

    final finishedDive = _sim.step(dt, _viewportSize);
    if (finishedDive && !_navigated) {
      _navigated = true;
      if (mounted) {
        context.go('/chat', extra: const <String, Object>{'fromDive': true});
      }
    }
  }

  Future<void> _persistOnboardingCompleted() async {
    final storage = ref.read(storageServiceProvider);
    await storage.saveSetting(AppConstants.isFirstLaunchKey, false);
    await storage.saveSetting(
      AppConstants.cinematicOnboardingCompletedKey,
      true,
    );
  }

  Future<void> _triggerSharkDiveAndFinish() async {
    if (_navigated || _sim.mode != _OnboardingMode.onboarding) return;
    _haptic();

    if (_reduceMotion) {
      await _persistOnboardingCompleted();
      if (!mounted) return;
      _navigated = true;
      SharkDiveHandoff.record(
        nx: 0.52,
        ny: 0.36,
        head: -2.14,
        phase: 0.0,
      );
      context.go('/chat', extra: const <String, Object>{'fromDive': true});
      return;
    }

    // Persist completion in the background right as the dive starts so there
    // is zero storage await stall when handing off into ChatScreen.
    unawaited(_persistOnboardingCompleted());
    _sim.beginDive(_viewportSize);
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  void _handlePrimaryCta() {
    if (_sim.mode != _OnboardingMode.onboarding) return;
    if (_sim.target < AsciiEngineConstants.numScenes - 1) {
      _haptic();
      final next = _sim.target + 1;
      _sim.goToPage(next);
      if (_reduceMotion) {
        _sim.progress = next.toDouble();
      }
    } else {
      unawaited(_triggerSharkDiveAndFinish());
    }
  }

  void _goToPage(int idx) {
    if (_sim.mode != _OnboardingMode.onboarding) return;
    _haptic();
    _sim.goToPage(idx);
    if (_reduceMotion) {
      _sim.progress =
          idx.clamp(0, AsciiEngineConstants.numScenes - 1).toDouble();
    }
  }

  void _onStagePointerDown(PointerDownEvent event, {required bool isArtStage}) {
    if (_sim.mode != _OnboardingMode.onboarding) return;
    _sim.dragging = true;
    _dragStartX = event.position.dx;
    _dragStartY = event.position.dy;
    _dragStartProg = _sim.progress;
    _lastDragX = event.position.dx;
    _lastDragMs = DateTime.now().millisecondsSinceEpoch;
    _sim.dragVel = 0.0;
    _sim.vel = 0.0;
    _movedDist = 0.0;

    if (isArtStage) {
      final fw = _viewportSize.width;
      final fh = _viewportSize.height;
      final stageCY = fh * 0.34;
      final sc = math.min(fw, fh * 0.44) * 0.45;
      final gx =
          asciiClamp((event.localPosition.dx - fw * 0.5) / sc, -1.1, 1.1);
      final gy = asciiClamp((event.localPosition.dy - stageCY) / sc, -1.1, 1.1);
      _sim.rippleX = gx;
      _sim.rippleY = gy;
      _sim.rippleLife = 1.0;
    }
  }

  void _onStagePointerMove(PointerMoveEvent event, {required bool isArtStage}) {
    if (_sim.mode != _OnboardingMode.onboarding) return;
    if (isArtStage) {
      final nx =
          (event.localPosition.dx / math.max(1.0, _viewportSize.width)) * 2.0 -
              1.0;
      final ny = (event.localPosition.dy /
                  math.max(1.0, _viewportSize.height * 0.56)) *
              2.0 -
          1.0;
      _sim.targetTiltY = asciiClamp(nx * 0.24, -0.26, 0.26);
      _sim.targetTiltX = asciiClamp(-ny * 0.20, -0.22, 0.22);
    }
    if (!_sim.dragging) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final dtSec = math.max(0.002, (nowMs - _lastDragMs) / 1000.0);
    final dxStep = event.position.dx - _lastDragX;
    _lastDragX = event.position.dx;
    _lastDragMs = nowMs;

    final distMove = math.sqrt(
      math.pow(event.position.dx - _dragStartX, 2) +
          math.pow(event.position.dy - _dragStartY, 2),
    );
    if (distMove > _movedDist) _movedDist = distMove;

    final swipeSpan = math.max(200.0, _viewportSize.width * 0.70);
    final stepVel = -(dxStep / swipeSpan) / dtSec;
    _sim.dragVel = _sim.dragVel * 0.55 + asciiClamp(stepVel, -9.0, 9.0) * 0.45;

    var raw = _dragStartProg - (event.position.dx - _dragStartX) / swipeSpan;
    const maxSlide = AsciiEngineConstants.numScenes - 1;
    if (raw < 0.0) {
      raw *= 0.25;
    } else if (raw > maxSlide) {
      raw = maxSlide + (raw - maxSlide) * 0.25;
    }
    _sim.progress = raw;
    if (_reduceMotion) setState(() {});
  }

  void _onStagePointerHover(PointerHoverEvent event) {
    if (_sim.mode != _OnboardingMode.onboarding) return;
    final nx =
        (event.localPosition.dx / math.max(1.0, _viewportSize.width)) * 2.0 -
            1.0;
    final ny =
        (event.localPosition.dy / math.max(1.0, _viewportSize.height * 0.56)) *
                2.0 -
            1.0;
    _sim.targetTiltY = asciiClamp(nx * 0.24, -0.26, 0.26);
    _sim.targetTiltX = asciiClamp(-ny * 0.20, -0.22, 0.22);
  }

  void _finishSwipe({required bool isArtStage}) {
    if (!_sim.dragging) return;
    _sim.dragging = false;

    final settledSlide = _sim.progress.round();
    if (isArtStage && _movedDist < 10.0 && settledSlide == 3) {
      // Silently reroll voice spectrum with tactile feedback — no popup toast.
      _haptic();
      _sim.rerollVoiceColors();
    }

    int nextTarget;
    if (_sim.dragVel.abs() > 1.2) {
      nextTarget =
          _sim.dragVel > 0 ? _sim.progress.ceil() : _sim.progress.floor();
    } else {
      nextTarget = _sim.progress.round();
    }
    _sim.goToPage(nextTarget);
    _sim.vel = asciiClamp(_sim.dragVel, -7.0, 7.0);
    if (_reduceMotion) {
      _sim.progress = _sim.target.toDouble();
      setState(() {});
    }
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (_sim.mode != _OnboardingMode.onboarding) return;
    if (event is PointerScrollEvent) {
      final delta = event.scrollDelta.dx.abs() > event.scrollDelta.dy.abs()
          ? event.scrollDelta.dx
          : event.scrollDelta.dy;
      if (delta.abs() < 1.0) return;
      _sim.progress = asciiClamp(
        _sim.progress + delta * 0.0022,
        0.0,
        (AsciiEngineConstants.numScenes - 1).toDouble(),
      );
      _sim.target =
          _sim.progress.round().clamp(0, AsciiEngineConstants.numScenes - 1);
      _sim.vel = 0.0;
      _wheelSnapTimer?.cancel();
      _wheelSnapTimer = Timer(const Duration(milliseconds: 120), () {
        if (mounted) _sim.goToPage(_sim.progress.round());
      });
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _sim.mode != _OnboardingMode.onboarding) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _goToPage(_sim.target + 1);
      return KeyEventResult.handled;
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _goToPage(_sim.target - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final palette = AsciiEnginePalette.of(brightness);
    final overlayStyle =
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Focus(
        focusNode: _keyboardFocus,
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: Scaffold(
          backgroundColor: palette.frameBg,
          body: Listener(
            onPointerSignal: _onPointerSignal,
            child: LayoutBuilder(
              builder: (context, constraints) {
                _viewportSize = Size(
                  constraints.maxWidth.isFinite ? constraints.maxWidth : 404.0,
                  constraints.maxHeight.isFinite
                      ? constraints.maxHeight
                      : 820.0,
                );

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  color: palette.frameBg,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 1. Dynamic Per-Slide Top Atmospheric Radial Wash + Full-Viewport 3D ASCII/Bitmap Canvas
                      RepaintBoundary(
                        child: CustomPaint(
                          size: _viewportSize,
                          painter: _OnboardingMoviePainter(
                            sim: _sim,
                            compositor: _compositor,
                            palette: palette,
                          ),
                        ),
                      ),

                      // 2. Clean 5-Act Onboarding Foreground UI Layer
                      AnimatedBuilder(
                        animation: _sim,
                        builder: (context, _) {
                          final isDiving = _sim.mode == _OnboardingMode.diving;
                          final clampedP = asciiClamp(
                            _sim.progress,
                            0.0,
                            (AsciiEngineConstants.numScenes - 1).toDouble(),
                          );
                          final nearest = _sim.nearestSlide;
                          final norm =
                              clampedP / (AsciiEngineConstants.numScenes - 1);
                          final widthFraction = asciiLerp(
                            0.38,
                            1.0,
                            asciiSmoothstep(0.0, 1.0, norm),
                          );
                          final isFinal = norm > 0.88;
                          final sceneCol = _sim.currentSceneColor;

                          return IgnorePointer(
                            ignoring: isDiving,
                            child: AnimatedOpacity(
                              opacity: isDiving ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              child: AnimatedScale(
                                scale: isDiving ? 0.98 : 1.0,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                                child: SafeArea(
                                  child: Column(
                                    children: [
                                      // Header: ONLY right-aligned Skip >
                                      SizedBox(
                                        height: 48,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              AnimatedOpacity(
                                                opacity: nearest ==
                                                        AsciiEngineConstants
                                                                .numScenes -
                                                            1
                                                    ? 0.0
                                                    : 1.0,
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                child: IgnorePointer(
                                                  ignoring: nearest ==
                                                      AsciiEngineConstants
                                                              .numScenes -
                                                          1,
                                                  child: Semantics(
                                                    button: true,
                                                    label: 'Skip onboarding',
                                                    child: Material(
                                                      color: Colors.transparent,
                                                      child: InkWell(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(999),
                                                        onTap:
                                                            _triggerSharkDiveAndFinish,
                                                        child: ConstrainedBox(
                                                          constraints:
                                                              const BoxConstraints(
                                                            minHeight: 40,
                                                            minWidth: 64,
                                                          ),
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .fromLTRB(
                                                              14,
                                                              8,
                                                              10,
                                                              8,
                                                            ),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: [
                                                                Text(
                                                                  'Skip',
                                                                  style:
                                                                      TextStyle(
                                                                    fontSize:
                                                                        13.8,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    color: palette
                                                                        .textSecondary,
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                    width: 3),
                                                                Icon(
                                                                  Icons
                                                                      .chevron_right_rounded,
                                                                  size: 18,
                                                                  color: palette
                                                                      .textSecondary,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      // Interactive 3D Stage Hit Zone
                                      Expanded(
                                        child: MouseRegion(
                                          cursor: _sim.dragging
                                              ? SystemMouseCursors.grabbing
                                              : SystemMouseCursors.grab,
                                          onHover: _onStagePointerHover,
                                          onExit: (_) {
                                            if (!_sim.dragging) {
                                              _sim.targetTiltX = 0.0;
                                              _sim.targetTiltY = 0.0;
                                            }
                                          },
                                          child: Listener(
                                            behavior: HitTestBehavior.opaque,
                                            onPointerDown: (e) =>
                                                _onStagePointerDown(
                                              e,
                                              isArtStage: true,
                                            ),
                                            onPointerMove: (e) =>
                                                _onStagePointerMove(
                                              e,
                                              isArtStage: true,
                                            ),
                                            onPointerUp: (_) =>
                                                _finishSwipe(isArtStage: true),
                                            onPointerCancel: (_) =>
                                                _finishSwipe(isArtStage: true),
                                            child: const SizedBox.expand(),
                                          ),
                                        ),
                                      ),

                                      // Clean Headline-Only Deck (+ Slide 5 Inline Light | Dark Glass Pill)
                                      Listener(
                                        behavior: HitTestBehavior.translucent,
                                        onPointerDown: (e) =>
                                            _onStagePointerDown(
                                          e,
                                          isArtStage: false,
                                        ),
                                        onPointerMove: (e) =>
                                            _onStagePointerMove(
                                          e,
                                          isArtStage: false,
                                        ),
                                        onPointerUp: (_) =>
                                            _finishSwipe(isArtStage: false),
                                        onPointerCancel: (_) =>
                                            _finishSwipe(isArtStage: false),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 168,
                                            maxHeight: 204,
                                          ),
                                          child: SizedBox(
                                            width: double.infinity,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                for (var idx = 0;
                                                    idx < _headlines.length;
                                                    idx++)
                                                  _buildSlideCopy(
                                                    idx: idx,
                                                    progress: _sim.progress,
                                                    nearest: nearest,
                                                    palette: palette,
                                                    isDark: isDark,
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),

                                      // Footer: 5 Dots + Circular Back + Progressive Expanding Pill CTA
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          22,
                                          6,
                                          22,
                                          18,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // 5 Static/Expanding Page Dots
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                for (var i = 0;
                                                    i <
                                                        AsciiEngineConstants
                                                            .numScenes;
                                                    i++)
                                                  Semantics(
                                                    button: true,
                                                    selected: i == nearest,
                                                    label:
                                                        'Go to slide ${i + 1}',
                                                    child: GestureDetector(
                                                      behavior: HitTestBehavior
                                                          .opaque,
                                                      onTap: () => _goToPage(i),
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 3.5,
                                                          vertical: 8,
                                                        ),
                                                        child:
                                                            AnimatedContainer(
                                                          duration:
                                                              const Duration(
                                                            milliseconds: 240,
                                                          ),
                                                          curve: Curves
                                                              .easeOutCubic,
                                                          height: 7,
                                                          width: i == nearest
                                                              ? 24
                                                              : 7,
                                                          decoration:
                                                              BoxDecoration(
                                                            color: i == nearest
                                                                ? palette.ctaBg
                                                                : palette
                                                                    .hairlineStrong,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        999),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),

                                            // Collapsing Back Circle + Progressive Expanding Pill CTA Track
                                            Row(
                                              children: [
                                                _CollapsibleBackCircle(
                                                  collapsed: nearest == 0,
                                                  palette: palette,
                                                  onTap: () => _goToPage(
                                                    _sim.target - 1,
                                                  ),
                                                ),
                                                Expanded(
                                                  child:
                                                      _ProgressiveCtaTrackPill(
                                                    palette: palette,
                                                    sceneColor: sceneCol,
                                                    fillFraction: widthFraction,
                                                    isFinal: isFinal,
                                                    onTap: _handlePrimaryCta,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlideCopy({
    required int idx,
    required double progress,
    required int nearest,
    required AsciiEnginePalette palette,
    required bool isDark,
  }) {
    final offset = idx - progress;
    final absOff = offset.abs();
    final opacity = asciiClamp(1.0 - absOff * 1.45, 0.0, 1.0);
    if (opacity <= 0.002) {
      return const SizedBox.shrink();
    }
    final tx = offset * 64.0;
    final sc = 1.0 - math.min(0.06, absOff * 0.05);
    final isActive = idx == nearest;

    return IgnorePointer(
      ignoring: !isActive,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(tx, 0.0),
          child: Transform.scale(
            scale: sc,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 332),
                      child: Semantics(
                        header: isActive,
                        child: Text(
                          _headlines[idx],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30.0,
                            fontWeight: FontWeight.w800,
                            height: 1.10,
                            letterSpacing: -1.05,
                            color: palette.textStrong,
                          ),
                        ),
                      ),
                    ),
                    if (idx == 4) ...[
                      const SizedBox(height: 16),
                      _LaunchThemePicker(
                        isDark: isDark,
                        palette: palette,
                        onSelectDark: (dark) {
                          _haptic();
                          ref.read(themeProvider.notifier).setThemeMode(
                                dark ? ThemeMode.dark : ThemeMode.light,
                              );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slide 5 inline `Light | Dark` frosted Liquid Glass pill toggle (`204 x 36`).
class _LaunchThemePicker extends StatelessWidget {
  const _LaunchThemePicker({
    required this.isDark,
    required this.palette,
    required this.onSelectDark,
  });

  final bool isDark;
  final AsciiEnginePalette palette;
  final ValueChanged<bool> onSelectDark;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: 204,
          height: 38,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: palette.segBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.hairline),
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                alignment:
                    isDark ? Alignment.centerRight : Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.segPill,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.segPillBorder),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: !isDark,
                      label: 'Light theme',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelectDark(false),
                        child: Center(
                          child: Text(
                            'Light',
                            style: TextStyle(
                              fontSize: 12.4,
                              fontWeight: FontWeight.w600,
                              color: !isDark
                                  ? palette.textStrong
                                  : palette.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: isDark,
                      label: 'Dark theme',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelectDark(true),
                        child: Center(
                          child: Text(
                            'Dark',
                            style: TextStyle(
                              fontSize: 12.4,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? palette.textStrong
                                  : palette.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollapsibleBackCircle extends StatelessWidget {
  const _CollapsibleBackCircle({
    required this.collapsed,
    required this.palette,
    required this.onTap,
  });

  final bool collapsed;
  final AsciiEnginePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      width: collapsed ? 0.0 : 50.0,
      height: 50.0,
      margin: EdgeInsets.only(right: collapsed ? 0.0 : 10.0),
      child: AnimatedOpacity(
        opacity: collapsed ? 0.0 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: IgnorePointer(
          ignoring: collapsed,
          child: Semantics(
            button: true,
            label: 'Previous slide',
            child: Material(
              color: palette.ctaTrackBg,
              shape: CircleBorder(
                side: BorderSide(
                  color:
                      collapsed ? Colors.transparent : palette.ctaTrackBorder,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: Center(
                  child: Icon(
                    Icons.chevron_left_rounded,
                    size: 22,
                    color: palette.textStrong,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressiveCtaTrackPill extends StatelessWidget {
  const _ProgressiveCtaTrackPill({
    required this.palette,
    required this.sceneColor,
    required this.fillFraction,
    required this.isFinal,
    required this.onTap,
  });

  final AsciiEnginePalette palette;
  final Color sceneColor;
  final double fillFraction;
  final bool isFinal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: palette.ctaTrackBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.ctaTrackBorder),
        ),
        child: Stack(
          children: [
            // Scene-tinted ambient track wash on the right
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      stops: const <double>[0.10, 1.0],
                      colors: <Color>[
                        sceneColor.withValues(alpha: 0.0),
                        sceneColor.withValues(alpha: 0.13),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                final targetW =
                    math.max(122.0, maxW * fillFraction).clamp(0.0, maxW);

                return Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: targetW,
                    height: double.infinity,
                    child: Semantics(
                      button: true,
                      label: isFinal ? 'Get Started' : 'Next',
                      child: Material(
                        color: palette.ctaBg,
                        borderRadius: BorderRadius.circular(999),
                        elevation: 4,
                        shadowColor: const Color(0x38000000),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: onTap,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisAlignment: isFinal
                                  ? MainAxisAlignment.center
                                  : MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    isFinal ? 'Get Started' : 'Next',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.15,
                                      color: palette.ctaFg,
                                    ),
                                  ),
                                ),
                                if (!isFinal) ...[
                                  const SizedBox(width: 8),
                                  Opacity(
                                    opacity: 0.72,
                                    child: Text(
                                      '›››',
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -2.0,
                                        color: palette.ctaFg,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingMoviePainter extends CustomPainter {
  _OnboardingMoviePainter({
    required this.sim,
    required this.compositor,
    required this.palette,
  }) : super(repaint: sim);

  final _OnboardingSimState sim;
  final AsciiFieldCompositor compositor;
  final AsciiEnginePalette palette;

  static final AnimatedPointOut _pa = AnimatedPointOut();
  static final AnimatedPointOut _pb = AnimatedPointOut();

  void _paintTopAtmosphere(Canvas canvas, Size size, Color washColor) {
    canvas.save();
    canvas.translate(size.width * 0.5, -size.height * 0.04);
    canvas.scale(1.0, 0.72);
    final radius = size.width * 0.96;
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            washColor.withValues(alpha: palette.washAlpha),
            washColor.withValues(alpha: palette.washAlpha * 0.34),
            washColor.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.46, 0.86],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius)),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    compositor.ensureGrid(size.width, size.height);
    if (sim.mode == _OnboardingMode.onboarding) {
      _paintOnboarding(canvas, size);
    } else {
      _paintDiveAndSpread(canvas, size);
    }
  }

  void _paintOnboarding(Canvas canvas, Size size) {
    final p = asciiClamp(
      sim.progress,
      0.0,
      (AsciiEngineConstants.numScenes - 1).toDouble(),
    );
    final i0 = math.min(AsciiEngineConstants.numScenes - 1, p.floor());
    final i1 = math.min(AsciiEngineConstants.numScenes - 1, i0 + 1);
    final frac = p - i0;
    final ease = asciiSmoothstep(0.0, 1.0, frac);

    final c0 = sim.sceneRgb[i0];
    final c1 = sim.sceneRgb[i1];
    final rCol = asciiLerp(c0[0].toDouble(), c1[0].toDouble(), ease).round();
    final gCol = asciiLerp(c0[1].toDouble(), c1[1].toDouble(), ease).round();
    final bCol = asciiLerp(c0[2].toDouble(), c1[2].toDouble(), ease).round();

    _paintTopAtmosphere(
      canvas,
      size,
      Color.fromARGB(255, rCol, gCol, bCol),
    );

    compositor.drawMicroDotGrid(
      canvas,
      isDark: palette.isDark,
      rCol: rCol,
      gCol: gCol,
      bCol: bCol,
      alphaScale: 1.0,
    );

    compositor.clearField();
    final scenes = AsciiSculptureRegistry.onboardingScenes;
    final sA = scenes[i0];
    final sB = scenes[i1];

    final baseYaw = math.sin(sim.timeSec * 0.52) * 0.16 + sim.tiltY;
    final basePitch = math.cos(sim.timeSec * 0.42) * 0.08 + sim.tiltX;
    final morphSwirl = math.sin(ease * math.pi) * 0.68;
    final yaw = baseYaw + morphSwirl;

    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final cosX = math.cos(basePitch), sinX = math.sin(basePitch);

    final stageCX = size.width * 0.5;
    final stageCY = size.height * 0.34;
    final scale = math.min(size.width, size.height * 0.45) * 0.47;

    final cols = compositor.gridCols;
    final rows = compositor.gridRows;
    final fld = compositor.field;
    const cell = AsciiEngineConstants.cell;

    for (var k = 0; k < AsciiEngineConstants.pointCount; k++) {
      AsciiSculptureRegistry.animatePoint(
        pt: sA[k],
        sceneIdx: i0,
        timeSec: sim.timeSec,
        ptIndex: k,
        voicePalette: sim.voicePalette,
        out: _pa,
      );
      AsciiSculptureRegistry.animatePoint(
        pt: sB[k],
        sceneIdx: i1,
        timeSec: sim.timeSec,
        ptIndex: k,
        voicePalette: sim.voicePalette,
        out: _pb,
      );

      final stagger = ((k * 13) % 100) / 100.0 * 0.24;
      final localT = asciiSmoothstep(
        stagger * 0.58,
        1.0 - (0.24 - stagger) * 0.58,
        frac,
      );
      final arcLift =
          math.sin(localT * math.pi) * 0.16 * (k % 2 == 0 ? 1.0 : -1.0) * 0.5;

      var px = asciiLerp(_pa.x, _pb.x, localT);
      var py = asciiLerp(_pa.y, _pb.y, localT) + arcLift * 0.32;
      final pz = asciiLerp(_pa.z, _pb.z, localT) + arcLift;

      if (sim.rippleLife > 0.01) {
        final rdx = px - sim.rippleX;
        final rdy = py - sim.rippleY;
        final rd = math.sqrt(rdx * rdx + rdy * rdy);
        final ringRad = (1.0 - sim.rippleLife) * 1.45;
        final rDiff = rd - ringRad;
        final wave = math.exp(-(rDiff * rDiff) * 22.0) * sim.rippleLife;
        if (rd > 0.001) {
          px += (rdx / rd) * wave * 0.16;
          py += (rdy / rd) * wave * 0.16;
        }
      }

      final rx = px * cosY - pz * sinY;
      final rz1 = px * sinY + pz * cosY;
      final ry = py * cosX - rz1 * sinX;
      final rz = py * sinX + rz1 * cosX;

      final persp = 2.8 / (2.8 - rz * 0.48);
      final sx = stageCX + rx * scale * persp;
      final sy = stageCY + ry * scale * persp;

      final gx = (sx / cell).floor();
      final gy = (sy / cell).floor();
      if (gx < 1 || gx >= cols - 1 || gy < 1 || gy >= rows - 1) continue;

      final weight = asciiLerp(_pa.w, _pb.w, localT) *
          (0.76 + 0.30 * asciiClamp((rz + 0.8) / 1.6, 0.0, 1.0));
      final isTight = ((_pa.tight || _pb.tight) && frac < 0.08) ||
          (_pb.tight && frac > 0.92);
      final idx = gy * cols + gx;

      if (isTight) {
        fld[idx] += weight * 0.82;
        fld[idx - 1] += weight * 0.08;
        fld[idx + 1] += weight * 0.08;
        fld[idx - cols] += weight * 0.08;
        fld[idx + cols] += weight * 0.08;
      } else {
        fld[idx] += weight * 0.62;
        fld[idx - 1] += weight * 0.15;
        fld[idx + 1] += weight * 0.15;
        fld[idx - cols] += weight * 0.15;
        fld[idx + cols] += weight * 0.15;
      }
    }

    final voiceColorMix = asciiSmoothstep(
      0.18,
      0.94,
      1.0 - (p - 3.0).abs() * 1.2,
    );

    compositor.beginBatch();
    compositor.buildFieldSprites(
      isDark: palette.isDark,
      rCol: rCol,
      gCol: gCol,
      bCol: bCol,
      timeSec: sim.timeSec,
      morphScramble: math.sin(ease * math.pi),
      globalFade: 1.0,
      voiceColorMix: voiceColorMix,
      voicePalette: sim.voicePalette,
      stageCX: stageCX,
      stageCY: stageCY,
      stageScale: scale,
    );
    compositor.flushToCanvas(canvas, size);
  }

  void _paintDiveAndSpread(Canvas canvas, Size size) {
    final T = sim.diveTime;
    final diveT = asciiSmoothstep(0.0, 0.68, T);
    final spreadT = asciiSmoothstep(0.42, 1.24, T);
    final splashFade = 1.0 - asciiSmoothstep(0.92, 1.44, T);
    final ambientIn = asciiSmoothstep(0.84, 1.38, T);
    final postDriftT = asciiSmoothstep(0.82, 1.46, T);

    _paintTopAtmosphere(canvas, size, const Color(0xFF38BDF8));

    compositor.drawMicroDotGrid(
      canvas,
      isDark: palette.isDark,
      rCol: 56,
      gCol: 189,
      bCol: 248,
      alphaScale: 0.90,
    );

    compositor.clearField();
    final cols = compositor.gridCols;
    final rows = compositor.gridRows;
    final fld = compositor.field;
    const cell = AsciiEngineConstants.cell;

    final diveSwimPhase = sim.diveStartPhase + T * 5.2 + (T * T) * 7.8;
    final startX = size.width * 0.50;
    final startY = size.height * 0.34;
    final diveX =
        startX + math.sin(diveT * math.pi * 1.15) * 44.0 - diveT * 24.0;
    final diveY = startY -
        math.sin(asciiClamp(T / 0.24, 0.0, 1.0) * math.pi) * 26.0 +
        math.pow(diveT, 1.42).toDouble() * (size.height * 0.25);

    const baseAng = -2.14 + math.pi;
    final bankTurn = math.sin(diveT * math.pi) * 0.58;
    final diveAng = baseAng + diveT * 1.24 + bankTurn * 0.32;
    final cosD = math.cos(diveAng);
    final sinD = math.sin(diveAng);

    final depthZ = math.sin(diveT * math.pi) * 0.42 - diveT * 0.22;
    final perspDive = 2.6 / (2.6 - depthZ * 0.55);
    final diveScale = math.min(size.width, size.height * 0.45) *
        asciiLerp(0.47, 0.62, diveT) *
        perspDive;

    // 1. Splat diving shark & staggered nose-to-tail organic pixel spread
    if (splashFade > 0.01) {
      final pts = sim.diveParticles;
      for (var i = 0; i < pts.length; i++) {
        final pt = pts[i];
        final u = pt.u;
        final v = pt.v;
        final spineNorm = asciiClamp((u + 0.96) / 2.28, 0.0, 1.0);

        final whip = math.sin(diveSwimPhase - u * 3.1) *
            (0.016 + math.pow(spineNorm, 1.72).toDouble() * 0.30);
        final turnBend = -bankTurn * 0.24 * (u * u);
        final lv = v + whip + turnBend;

        final sharkX = diveX + (u * cosD - lv * sinD) * diveScale;
        final sharkY = diveY + (u * sinD + lv * cosD) * diveScale;

        final localSpread = asciiSmoothstep(pt.delay, 1.0, spreadT);
        final burstArch = math.sin(localSpread * math.pi);
        final swirlAngle = pt.angle +
            pt.eddyDir * localSpread * 0.95 +
            pt.swirl * burstArch * 0.35;
        final swirlX = math.cos(swirlAngle) * burstArch * pt.eddyAmp;
        final swirlY = math.sin(swirlAngle) * burstArch * pt.eddyAmp;

        final px = asciiLerp(sharkX, pt.tx, localSpread) +
            swirlX +
            pt.driftX * postDriftT;
        final py = asciiLerp(sharkY, pt.ty, localSpread) +
            swirlY +
            pt.driftY * postDriftT;

        final gx = (px / cell).floor();
        final gy = (py / cell).floor();
        if (gx < 0 || gx >= cols || gy < 0 || gy >= rows) continue;

        final weight = pt.w * (1.0 + burstArch * 0.70) * splashFade;
        final idx = gy * cols + gx;
        fld[idx] += weight * 0.68;
        if (gx > 0 && gx < cols - 1 && gy > 0 && gy < rows - 1) {
          final halo = weight * (0.16 + 0.14 * burstArch);
          fld[idx - 1] += halo;
          fld[idx + 1] += halo;
          fld[idx - cols] += halo;
          fld[idx + cols] += halo;
        }
      }
    }

    // 2. Seamlessly materialize the LIVE gliding Chat Shark during Phase 3
    //    using the exact same autonomous pose math as InteractiveSharkCanvas.
    if (ambientIn > 0.01) {
      final live = sim.ambientShark;
      final aRot = live.heading + math.pi;
      final aCos = math.cos(aRot), aSin = math.sin(aRot);
      final aScale = math.min(size.width, size.height) * 0.37;
      final csX = live.x;
      final csY = live.y;
      final sPts = AsciiSculptureRegistry.shark;

      for (var j = 0; j < sPts.length; j++) {
        final sp2 = sPts[j];
        final u2 = sp2.u, v2 = sp2.v;
        final sn2 = asciiClamp((u2 + 0.96) / 2.28, 0.0, 1.0);
        final swv = math.sin(live.swimPhase - u2 * 2.9) *
            (0.015 + math.pow(sn2, 1.8).toDouble() * 0.25);
        final turnBend = -live.turnRate * 0.13 * (u2 * u2);
        final lv2 = v2 + swv + turnBend;
        final ax = csX + (u2 * aCos - lv2 * aSin) * aScale;
        final ay = csY + (u2 * aSin + lv2 * aCos) * aScale;
        final agx = (ax / cell).floor();
        final agy = (ay / cell).floor();
        if (agx < 1 || agx >= cols - 1 || agy < 1 || agy >= rows - 1) continue;
        final aIdx = agy * cols + agx;
        final aw = sp2.w * ambientIn;
        fld[aIdx] += aw * 0.62;
        fld[aIdx - 1] += aw * 0.14;
        fld[aIdx + 1] += aw * 0.14;
        fld[aIdx - cols] += aw * 0.14;
        fld[aIdx + cols] += aw * 0.14;
      }
    }

    final scramble = math.sin(spreadT * math.pi) * 0.80;
    compositor.beginBatch();
    compositor.buildFieldSprites(
      isDark: palette.isDark,
      rCol: 56,
      gCol: 189,
      bCol: 248,
      timeSec: sim.timeSec,
      morphScramble: scramble,
      globalFade: 1.0,
      voiceColorMix: 0.0,
      voicePalette: null,
      stageCX: size.width * 0.5,
      stageCY: size.height * 0.5,
      stageScale: 160.0,
    );

    // 3. Trailing hydrodynamic ASCII wake droplets
    for (final wk in sim.diveWake) {
      final wa = asciiClamp(wk.life, 0.0, 1.0) * splashFade;
      final col = palette.isDark
          ? const Color(0xFFBAE6FD).withValues(alpha: wa * 0.72)
          : const Color(0xFF111827).withValues(alpha: wa * 0.48);
      compositor.addWaterGlyph(
        waterGlyphIndex: wk.glyphIdx,
        x: wk.x,
        y: wk.y,
        size: 11.5,
        color: col,
      );
    }

    compositor.flushToCanvas(canvas, size);
  }

  @override
  bool shouldRepaint(covariant _OnboardingMoviePainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.sim != sim;
}
