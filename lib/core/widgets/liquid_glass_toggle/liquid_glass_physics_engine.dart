import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import 'liquid_glass_toggle_config.dart';

/// Optional external controller to trigger toggle flights or glass pulses
/// programmatically (e.g., when a user taps an entire Settings row).
class LiquidGlassToggleController extends ChangeNotifier {
  VoidCallback? _onPulse;
  ValueChanged<bool>? _onAnimateTo;

  void attachCallbacks({
    required VoidCallback onPulse,
    required ValueChanged<bool> onAnimateTo,
  }) {
    _onPulse = onPulse;
    _onAnimateTo = onAnimateTo;
  }

  void detachCallbacks() {
    _onPulse = null;
    _onAnimateTo = null;
  }

  /// Triggers a tactile liquid bloom + wobble pulse in place.
  void pulse() => _onPulse?.call();

  /// Smoothly launches the droplet to [value] with full spring physics & bloom.
  void animateTo(bool value) => _onAnimateTo?.call(value);
}

/// Coupled 4-oscillator physics solver for [LiquidGlassToggle]:
/// 1. Position spring (with velocity inheritance & elastic edge resistance)
/// 2. Glass bloom spring (weighted pop-open and cushioned settle)
/// 3. Volume-preserving surface-tension wobble (liquid jelly settle)
/// 4. Internal caustic/glare slosh inertia + trailing luminous wake
class LiquidGlassPhysicsEngine extends ChangeNotifier {
  LiquidGlassPhysicsEngine({
    required bool initialValue,
    required this.physics,
  })  : _value = initialValue,
        pos = initialValue ? 1.0 : 0.0,
        targetPos = initialValue ? 1.0 : 0.0,
        wakeX = initialValue ? 1.0 : 0.0,
        crossedMidpoint = initialValue;

  LiquidGlassPhysicsConfig physics;

  bool _value;
  bool get value => _value;

  // Oscillator 1: Position
  double pos;
  double vel = 0.0;
  double targetPos;

  // Oscillator 2: Glass bloom (0 = crisp pill at rest, 1 = expanded crystal droplet)
  double glass = 0.0;
  double glassVel = 0.0;
  double targetGlass = 0.0;
  double bloomHoldSec = 0.0;

  // Oscillator 3: Surface-tension jelly wobble
  double wobble = 0.0;
  double wobbleVel = 0.0;

  // Oscillator 4: Internal liquid slosh inertia
  double slosh = 0.0;
  double sloshVel = 0.0;

  // Trailing luminous wake along the track
  double wakeX;
  double wakeEnergy = 0.0;

  // Smooth cursor/touch studio light position in normalized [0..1]
  double targetLightX = 0.5;
  double targetLightY = 0.30;
  double smoothLightX = 0.5;
  double smoothLightY = 0.30;

  // Interaction flags
  bool isPressed = false;
  bool isDragging = false;
  double dragVel = 0.0;
  bool crossedMidpoint;

  double get activeVelocity => isDragging ? dragVel : vel;

  /// True when all 4 oscillators, wake, and light smoothing have settled.
  /// Allows the widget's Ticker to stop completely (0% CPU/GPU idle).
  bool get isAtRest {
    if (isPressed || isDragging || bloomHoldSec > 0.0) return false;
    return (targetPos - pos).abs() < 0.0005 &&
        vel.abs() < 0.001 &&
        (targetGlass - glass).abs() < 0.0008 &&
        glassVel.abs() < 0.001 &&
        wobble.abs() < 0.0008 &&
        wobbleVel.abs() < 0.002 &&
        slosh.abs() < 0.002 &&
        sloshVel.abs() < 0.004 &&
        wakeEnergy < 0.004 &&
        (targetLightX - smoothLightX).abs() < 0.003 &&
        (targetLightY - smoothLightY).abs() < 0.003;
  }

  void snapImmediate(bool nextValue) {
    _value = nextValue;
    targetPos = nextValue ? 1.0 : 0.0;
    pos = targetPos;
    vel = 0.0;
    glass = 0.0;
    glassVel = 0.0;
    targetGlass = 0.0;
    bloomHoldSec = 0.0;
    wobble = 0.0;
    wobbleVel = 0.0;
    slosh = 0.0;
    sloshVel = 0.0;
    wakeX = pos;
    wakeEnergy = 0.0;
    crossedMidpoint = nextValue;
    notifyListeners();
  }

  void setPointerLight(double normX, double normY) {
    targetLightX = normX.clamp(0.0, 1.0);
    targetLightY = normY.clamp(0.0, 1.0);
    notifyListeners();
  }

  void resetPointerLight() {
    targetLightX = 0.5;
    targetLightY = 0.30;
    notifyListeners();
  }

  void triggerPulse() {
    targetGlass = 1.0;
    glassVel += 3.8;
    wobbleVel += 1.8 * physics.wobbleGain;
    bloomHoldSec = physics.tapBloomHoldSec * 0.85;
    notifyListeners();
  }

  void beginPress() {
    isPressed = true;
    isDragging = false;
    dragVel = 0.0;
    crossedMidpoint = pos >= 0.5;
    targetGlass = 1.0;
    glassVel += 4.2;
    wobbleVel += 1.45 * physics.wobbleGain;
    bloomHoldSec = 0.0;
    notifyListeners();
  }

  void beginDrag() {
    isDragging = true;
    vel = 0.0;
    dragVel = 0.0;
    crossedMidpoint = pos >= 0.5;
    targetGlass = 1.0;
    bloomHoldSec = 0.0;
    notifyListeners();
  }

  /// Updates drag position from normalized delta. Returns `true` if the midpoint
  /// threshold was just crossed (used to fire a crisp midpoint haptic click).
  bool updateDrag({
    required double rawNormalizedPos,
    required double instantNormVel,
    required double dtSec,
  }) {
    final prevDragVel = dragVel;
    final clampedVel = instantNormVel.clamp(-14.0, 14.0);
    dragVel = dragVel * 0.58 + clampedVel * 0.42;

    final accel = (dragVel - prevDragVel) / math.max(0.008, dtSec);
    sloshVel += (-accel * 0.004).clamp(-2.5, 2.5);
    wobbleVel += (dragVel.abs() * 0.09).clamp(0.0, 1.2) * physics.wobbleGain;

    // Smooth hyperbolic rubber-banding past 0.0 and 1.0
    double nextPos = rawNormalizedPos;
    if (rawNormalizedPos < 0.0) {
      nextPos = -_tanh(-rawNormalizedPos * 1.4) * physics.maxRubberBand;
      wobbleVel += 0.25 * physics.wobbleGain;
    } else if (rawNormalizedPos > 1.0) {
      nextPos =
          1.0 + _tanh((rawNormalizedPos - 1.0) * 1.4) * physics.maxRubberBand;
      wobbleVel += 0.25 * physics.wobbleGain;
    }

    pos = nextPos;
    vel = 0.0;
    wakeEnergy = math.min(1.0, wakeEnergy + dragVel.abs() * 0.045);

    final nowMid = pos >= 0.5;
    final didCross = nowMid != crossedMidpoint;
    if (didCross) {
      crossedMidpoint = nowMid;
      wobbleVel += 1.6 * physics.wobbleGain;
    }
    notifyListeners();
    return didCross;
  }

  /// Completes a tap gesture and launches the droplet toward [nextValue].
  void completeTap(bool nextValue, {bool reducedMotion = false}) {
    isPressed = false;
    isDragging = false;
    if (reducedMotion) {
      snapImmediate(nextValue);
      return;
    }
    _value = nextValue;
    targetPos = nextValue ? 1.0 : 0.0;
    vel += nextValue ? 2.6 : -2.6;
    targetGlass = 1.0;
    glassVel += 3.2;
    bloomHoldSec = physics.tapBloomHoldSec;
    wobbleVel += 2.2 * physics.wobbleGain;
    wakeEnergy = 0.95;
    crossedMidpoint = nextValue;
    notifyListeners();
  }

  /// Completes a drag/flick gesture, returning the resolved target boolean state.
  bool completeDrag({
    required double releaseNormVelocity,
    bool reducedMotion = false,
  }) {
    isPressed = false;
    isDragging = false;

    final effectiveVel = releaseNormVelocity.abs() > dragVel.abs()
        ? releaseNormVelocity
        : dragVel;

    final bool nextValue;
    if (effectiveVel.abs() > physics.flickVelocityThreshold) {
      nextValue = effectiveVel > 0.0;
    } else {
      nextValue = pos >= 0.5;
    }

    if (reducedMotion) {
      snapImmediate(nextValue);
      return nextValue;
    }

    _value = nextValue;
    targetPos = nextValue ? 1.0 : 0.0;
    vel = effectiveVel.clamp(-11.0, 11.0);
    bloomHoldSec = physics.dragBloomHoldSec;
    wobbleVel -= 1.8 * physics.wobbleGain;
    crossedMidpoint = nextValue;
    notifyListeners();
    return nextValue;
  }

  void cancelInteraction() {
    isPressed = false;
    isDragging = false;
    dragVel = 0.0;
    targetPos = _value ? 1.0 : 0.0;
    targetGlass = 0.0;
    bloomHoldSec = 0.0;
    notifyListeners();
  }

  /// Syncs an external state change (e.g. `didUpdateWidget` or `controller.animateTo`).
  void syncExternalValue(bool nextValue, {bool reducedMotion = false}) {
    if (isDragging) return;
    if (reducedMotion) {
      snapImmediate(nextValue);
      return;
    }
    final changed = nextValue != _value;
    _value = nextValue;
    targetPos = nextValue ? 1.0 : 0.0;
    crossedMidpoint = nextValue;
    if (changed) {
      vel += nextValue ? 2.4 : -2.4;
      targetGlass = 1.0;
      glassVel += 3.6;
      bloomHoldSec = physics.tapBloomHoldSec;
      wobbleVel += 2.0 * physics.wobbleGain;
      wakeEnergy = 0.90;
    }
    notifyListeners();
  }

  /// Advances all 4 oscillators by [dtSec] using fixed sub-steps.
  void step(double dtSec) {
    final clampedDt = dtSec.clamp(0.001, 0.04);

    if (bloomHoldSec > 0.0) {
      bloomHoldSec -= clampedDt;
      if (bloomHoldSec <= 0.0 && !isPressed) {
        bloomHoldSec = 0.0;
        targetGlass = 0.0;
      }
    } else if (!isPressed) {
      targetGlass = 0.0;
    }

    final lightEase = 1.0 - math.exp(-8.5 * clampedDt);
    smoothLightX += (targetLightX - smoothLightX) * lightEase;
    smoothLightY += (targetLightY - smoothLightY) * lightEase;

    final steps = math.max(1, physics.subSteps);
    final dt = math.min(clampedDt, 0.032) / steps;

    for (int i = 0; i < steps; i++) {
      // 1. Horizontal position spring
      if (!isDragging) {
        final prevV = vel;
        final disp = targetPos - pos;
        final force = disp * physics.stiffness - vel * physics.damping;
        vel += force * dt;
        pos += vel * dt;

        final accel = (vel - prevV) / math.max(0.0005, dt);
        sloshVel += (-accel * 0.022).clamp(-4.0, 4.0) * dt * 14.0;

        if (vel.abs() > 0.3) {
          wakeEnergy = math.min(1.0, wakeEnergy + vel.abs() * dt * 0.9);
        }

        // End-stop impact excites authentic liquid jelly settle wobble
        if ((prevV > 0.8 && vel <= 0.8 && pos > 0.96) ||
            (prevV < -0.8 && vel >= -0.8 && pos < 0.04)) {
          wobbleVel -= prevV.abs() * 0.42 * physics.wobbleGain;
        }
      }

      // 2. Glass bloom spring
      final gStiff = targetGlass > 0.5
          ? physics.bloomOpenStiffness
          : physics.bloomCloseStiffness;
      final gDamp = targetGlass > 0.5
          ? physics.bloomOpenDamping
          : physics.bloomCloseDamping;
      final gForce = (targetGlass - glass) * gStiff - glassVel * gDamp;
      glassVel += gForce * dt;
      glass = (glass + glassVel * dt).clamp(0.0, 1.18);

      // 3. Volume-preserving surface-tension wobble
      final wForce =
          -wobble * physics.wobbleStiffness - wobbleVel * physics.wobbleDamping;
      wobbleVel += wForce * dt;
      wobble = (wobble + wobbleVel * dt).clamp(-0.18, 0.18);

      // 4. Internal liquid caustic slosh
      final sForce =
          -slosh * physics.sloshStiffness - sloshVel * physics.sloshDamping;
      sloshVel += sForce * dt;
      slosh = (slosh + sloshVel * dt).clamp(-1.0, 1.0);

      // 5. Trailing luminous wake
      wakeX += (pos - wakeX) * math.min(1.0, dt * 8.0);
      wakeEnergy = math.max(0.0, wakeEnergy - dt * 2.1);
    }

    if (isAtRest) {
      pos = targetPos;
      vel = 0.0;
      glass = targetGlass;
      glassVel = 0.0;
      wobble = 0.0;
      wobbleVel = 0.0;
      slosh = 0.0;
      sloshVel = 0.0;
      wakeEnergy = 0.0;
    }

    notifyListeners();
  }

  static double _tanh(double x) {
    if (x > 20.0) return 1.0;
    if (x < -20.0) return -1.0;
    final e2x = math.exp(2.0 * x);
    return (e2x - 1.0) / (e2x + 1.0);
  }
}
