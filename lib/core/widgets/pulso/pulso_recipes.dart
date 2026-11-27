import 'package:flutter/animation.dart';

import 'pulso_icon_model.dart';

/// Values a recipe can animate.
enum PulsoProp {
  pathLength,
  pathOffset,
  opacity,
  x,
  y,
  rotate,
  scale,
  scaleX,
  scaleY,
  skewY,
}

/// Value of each property when the icon is at rest.
double pulsoRestValue(PulsoProp prop) {
  switch (prop) {
    case PulsoProp.pathLength:
    case PulsoProp.opacity:
    case PulsoProp.scale:
    case PulsoProp.scaleX:
    case PulsoProp.scaleY:
      return 1;
    case PulsoProp.pathOffset:
    case PulsoProp.x:
    case PulsoProp.y:
    case PulsoProp.rotate:
    case PulsoProp.skewY:
      return 0;
  }
}

/// Timing of one group of keyframes.
class PulsoTiming {
  const PulsoTiming(
    this.duration, {
    this.delay = 0,
    this.ease = Curves.easeInOut,
    this.times,
  });

  final double duration;
  final double delay;
  final Curve ease;

  /// Keyframe positions in 0..1. Evenly spaced when null.
  final List<double>? times;

  double get end => delay + duration;
}

/// The "playing" state of a recipe: keyframes per property plus timing.
class PulsoRecipeState {
  const PulsoRecipeState(this.values, this.timing, {this.opacityTiming});

  final Map<PulsoProp, List<double>> values;
  final PulsoTiming timing;

  /// Own timing for the opacity keyframes (the quick fade-in of a stroke that
  /// draws itself on).
  final PulsoTiming? opacityTiming;

  double get totalSeconds {
    var end = timing.end;
    final opacity = opacityTiming;
    if (opacity != null && opacity.end > end) end = opacity.end;
    return end;
  }

  PulsoTiming timingFor(PulsoProp prop) =>
      prop == PulsoProp.opacity && opacityTiming != null
          ? opacityTiming!
          : timing;

  /// Value of [prop] at [seconds] since the icon started playing. Before the
  /// delay the property sits at its resting value; after the end it holds the
  /// last keyframe (every recipe ends at rest).
  double sample(PulsoProp prop, double seconds) {
    final track = values[prop];
    if (track == null) return pulsoRestValue(prop);
    final t = timingFor(prop);
    if (seconds < t.delay) return pulsoRestValue(prop);
    final progress = ((seconds - t.delay) / t.duration).clamp(0.0, 1.0);
    return _interpolate(track, t.times, t.ease, progress);
  }
}

double _interpolate(
  List<double> keyframes,
  List<double>? times,
  Curve ease,
  double progress,
) {
  if (keyframes.length == 1) return keyframes.first;
  final stops = times ??
      List<double>.generate(
        keyframes.length,
        (i) => i / (keyframes.length - 1),
      );
  if (progress <= stops.first) return keyframes.first;
  if (progress >= stops.last) return keyframes.last;
  for (var i = 0; i < stops.length - 1; i++) {
    if (progress <= stops[i + 1]) {
      final span = stops[i + 1] - stops[i];
      final local = span <= 0 ? 1.0 : (progress - stops[i]) / span;
      final eased = ease.transform(local.clamp(0.0, 1.0));
      return keyframes[i] + (keyframes[i + 1] - keyframes[i]) * eased;
    }
  }
  return keyframes.last;
}

const _bounceIn = Cubic(0.34, 1.56, 0.64, 1);
const _riseOut = Cubic(0.22, 1, 0.36, 1);

/// Builds the playing state for [m]. Ported from the PulsoIcon recipe table.
/// In the original, `a || default` means "use the default when the amplitude
/// is 0", which the local `or` helper reproduces.
PulsoRecipeState pulsoRecipeFor(PulsoMotion m) {
  double or(double value, double fallback) => value != 0 ? value : fallback;
  PulsoTiming at(
    double duration, {
    Curve ease = Curves.easeInOut,
    List<double>? times,
  }) =>
      PulsoTiming(duration, delay: m.d, ease: ease, times: times);
  PulsoTiming fadeIn() => PulsoTiming(0.1, delay: m.d);

  switch (m.recipe) {
    case 'draw':
      return PulsoRecipeState(
        {
          PulsoProp.pathLength: [0, 1],
          PulsoProp.opacity: [0, 1],
        },
        at(0.55),
        opacityTiming: fadeIn(),
      );
    case 'drawBack':
      return PulsoRecipeState(
        {
          PulsoProp.pathLength: [0, 1],
          PulsoProp.pathOffset: [1, 0],
          PulsoProp.opacity: [0, 1],
        },
        at(0.55),
        opacityTiming: fadeIn(),
      );
    case 'drawOut':
      return PulsoRecipeState(
        {
          PulsoProp.pathLength: [0, 1],
          PulsoProp.pathOffset: [0.5, 0],
          PulsoProp.opacity: [0, 1],
        },
        at(0.55),
        opacityTiming: fadeIn(),
      );
    case 'redraw':
      return PulsoRecipeState(
        {
          PulsoProp.pathLength: [1, 0, 1],
          PulsoProp.pathOffset: [0, 1, 0],
        },
        at(0.7),
      );
    case 'pop':
      return PulsoRecipeState(
        {
          PulsoProp.scale: [0, 1 + or(m.a, 0.25), 1],
          PulsoProp.opacity: [0, 1, 1],
        },
        at(0.45),
      );
    case 'press':
      return PulsoRecipeState(
        {
          PulsoProp.scale: [1, 1 - or(m.a, 0.15), 1.05, 1],
        },
        at(0.4),
      );
    case 'spin':
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, or(m.a, 360)],
        },
        at(0.8),
      );
    case 'turn':
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, or(m.a, 90), 0],
        },
        at(0.7),
      );
    case 'ring':
      final a = or(m.a, 14);
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, -a, a * 0.85, -a * 0.55, a * 0.3, 0],
        },
        at(0.7),
      );
    case 'beat':
      final a = or(m.a, 0.16);
      return PulsoRecipeState(
        {
          PulsoProp.scale: [1, 1 + a, 1 - a * 0.3, 1 + a * 0.6, 1],
        },
        at(0.65),
      );
    case 'pulse':
      return PulsoRecipeState(
        {
          PulsoProp.scale: [1, 1 + or(m.a, 0.08), 1],
        },
        at(0.6),
      );
    case 'slide':
      final a = or(m.a, 2.5);
      return PulsoRecipeState(
        {
          PulsoProp.x: [0, m.x * a, 0],
          PulsoProp.y: [0, m.y * a, 0],
        },
        at(0.5),
      );
    case 'shoot':
      final a = or(m.a, 7);
      return PulsoRecipeState(
        {
          PulsoProp.x: [0, m.x * a, -m.x * a, 0],
          PulsoProp.y: [0, m.y * a, -m.y * a, 0],
          PulsoProp.opacity: [1, 0, 0, 1],
        },
        at(0.6, times: const [0, 0.4, 0.41, 1]),
      );
    case 'bounce':
      final a = or(m.a, 3);
      return PulsoRecipeState(
        {
          PulsoProp.x: [0, m.x * a, 0, m.x * a * 0.4, 0],
          PulsoProp.y: [0, m.y * a, 0, m.y * a * 0.4, 0],
        },
        at(0.6),
      );
    case 'shake':
      final a = or(m.a, 1.5);
      return PulsoRecipeState(
        {
          PulsoProp.x: [0, -a, a, -a * 0.6, a * 0.6, 0],
        },
        at(0.5),
      );
    case 'tilt':
      final a = or(m.a, 12);
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, -a, a * 0.6, -a * 0.3, 0],
        },
        at(0.7),
      );
    case 'swing':
      final a = or(m.a, 10);
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, a, -a * 0.75, a * 0.4, 0],
        },
        at(0.8),
      );
    case 'lift':
      return PulsoRecipeState(
        {
          PulsoProp.x: [0, m.x * 2.5, 0],
          PulsoProp.y: [0, or(m.y, -1) * 2.5, 0],
          PulsoProp.rotate: [0, m.a, 0],
        },
        at(0.55),
      );
    case 'blink':
      return PulsoRecipeState(
        {
          PulsoProp.scaleY: [1, 0.1, 1],
        },
        at(0.35),
      );
    case 'flip':
      return PulsoRecipeState(
        {
          PulsoProp.scaleX: [1, -1, 1],
        },
        at(0.6),
      );
    case 'open':
      return PulsoRecipeState(
        {
          PulsoProp.scaleX: [1, 1 - or(m.a, 0.35), 1],
          PulsoProp.skewY: [0, -or(m.y, 6), 0],
        },
        at(0.6),
      );
    case 'fold':
      return PulsoRecipeState(
        {
          PulsoProp.scaleY: [1, -1, 1],
        },
        at(0.6),
      );
    case 'fade':
      return PulsoRecipeState(
        {
          PulsoProp.opacity: [1, 0.15, 1],
        },
        at(0.5),
      );
    case 'twinkle':
      final a = or(m.a, 18);
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, -a, a, 0],
          PulsoProp.scale: [1, 0.85, 1.1, 1],
        },
        at(0.7),
      );
    case 'float':
      return PulsoRecipeState(
        {
          PulsoProp.y: [0, -or(m.a, 1.5), 0],
        },
        at(0.6),
      );
    case 'grow':
      return PulsoRecipeState(
        {
          PulsoProp.scaleY: [0, 1],
        },
        at(0.45),
      );
    case 'drop':
      final a = or(m.a, 6);
      return PulsoRecipeState(
        {
          PulsoProp.x: [m.x * a, 0],
          PulsoProp.y: [or(m.y, -1) * a, 0],
          PulsoProp.opacity: [0, 1],
        },
        at(0.45, ease: _bounceIn),
      );
    case 'rise':
      return PulsoRecipeState(
        {
          PulsoProp.y: [or(m.a, 3), 0],
          PulsoProp.opacity: [0, 1],
        },
        at(0.5, ease: _riseOut),
      );
    case 'stamp':
      return PulsoRecipeState(
        {
          PulsoProp.scale: [1 + or(m.a, 0.6), 0.92, 1],
          PulsoProp.opacity: [0, 1, 1],
        },
        at(0.45),
      );
    case 'jelly':
      final a = or(m.a, 0.18);
      return PulsoRecipeState(
        {
          PulsoProp.scaleX: [1, 1 + a, 1 - a * 0.6, 1 + a * 0.3, 1],
          PulsoProp.scaleY: [1, 1 - a, 1 + a * 0.6, 1 - a * 0.3, 1],
        },
        at(0.7),
      );
    case 'roll':
      final a = or(m.a, 3);
      final dir = or(m.x, 1);
      return PulsoRecipeState(
        {
          PulsoProp.x: [0, dir * a, 0],
          PulsoProp.rotate: [0, dir * 180, 360 * dir],
        },
        at(0.8),
      );
    case 'sway':
      final a = or(m.a, 6);
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, a, -a, a * 0.5, 0],
        },
        at(1),
      );
    case 'flicker':
      return PulsoRecipeState(
        {
          PulsoProp.opacity: [1, 0.3, 1, 0.5, 1],
        },
        at(0.6, times: const [0, 0.2, 0.4, 0.6, 1]),
      );
    case 'wobble':
      final a = or(m.a, 8);
      return PulsoRecipeState(
        {
          PulsoProp.rotate: [0, -a, a, 0],
          PulsoProp.scale: [1, 1.08, 1.08, 1],
        },
        at(0.6),
      );
    case 'growX':
      return PulsoRecipeState(
        {
          PulsoProp.scaleX: [0, 1],
        },
        at(0.45),
      );
    default:
      // Unknown recipe: stay still instead of failing.
      return PulsoRecipeState(const {}, at(0.01));
  }
}
