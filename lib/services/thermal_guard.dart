import 'dart:async';

/// How warm the phone is, reduced to what the chat screen needs to decide.
///
/// On-device inference is limited by heat before it is limited by compute: a
/// phone that throttles after a minute feels worse than a slower, steadier one.
enum ThermalLevel {
  /// Normal. Nothing to show.
  cool,

  /// Android reports moderate thermal stress. Replies may slow down.
  warm,

  /// Android reports severe stress or worse. Generation should pause.
  hot,
}

/// Maps the thermal state string reported by the Android device channel
/// (`none`, `light`, `moderate`, `severe`, `critical`, `emergency`,
/// `shutdown`) to a [ThermalLevel]. Unknown or missing values count as cool, so
/// a device that does not report a state is never blocked.
ThermalLevel thermalLevelFor(String? state) {
  switch (state) {
    case 'moderate':
      return ThermalLevel.warm;
    case 'severe':
    case 'critical':
    case 'emergency':
    case 'shutdown':
      return ThermalLevel.hot;
    default:
      return ThermalLevel.cool;
  }
}

const thermalWarmNotice =
    'Your phone is getting warm. Replies may slow down to protect the battery.';

const thermalStopMessage = 'Paused to let your phone cool down.\n\n'
    'Heavy models make phones hot. Give it a minute, or switch to a smaller '
    'model such as Qwen3 0.6B, then try again.';

/// Polls the thermal state while a generation runs.
///
/// [onLevel] is called whenever the level changes. [onHot] is called once when
/// it first reaches [ThermalLevel.hot], so the caller can stop the work.
class ThermalWatcher {
  ThermalWatcher({
    required this.readState,
    required this.onLevel,
    this.onHot,
    this.interval = const Duration(seconds: 8),
  });

  final Future<String?> Function() readState;
  final void Function(ThermalLevel level) onLevel;
  final void Function()? onHot;
  final Duration interval;

  Timer? _timer;
  ThermalLevel _level = ThermalLevel.cool;
  bool _hotReported = false;
  bool _reading = false;

  ThermalLevel get level => _level;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => unawaited(tick()));
    unawaited(tick());
  }

  /// Reads the state once. Public so tests can drive it without timers.
  Future<void> tick() async {
    if (_reading) return;
    _reading = true;
    try {
      final next = thermalLevelFor(await readState());
      if (next != _level) {
        _level = next;
        onLevel(next);
      }
      if (next == ThermalLevel.hot && !_hotReported) {
        _hotReported = true;
        onHot?.call();
      }
    } catch (_) {
      // A failed read must never interrupt a reply.
    } finally {
      _reading = false;
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    if (_level != ThermalLevel.cool) {
      _level = ThermalLevel.cool;
      onLevel(ThermalLevel.cool);
    }
  }
}
