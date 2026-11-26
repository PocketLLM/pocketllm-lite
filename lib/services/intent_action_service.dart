import 'package:flutter/services.dart';

/// Opens another app's own screen for something the model asked for. Every
/// method only opens that screen with the values filled in; the person still
/// finishes the action there (presses call, saves the alarm).
abstract class IntentActionService {
  /// Opens the clock app's timer screen. Returns false when no app handles it.
  Future<bool> setTimer({required int seconds, String label = ''});

  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String label = '',
  });

  Future<bool> openMap(String query);

  /// Opens the dialer with [number] typed in. It never places the call.
  Future<bool> dial(String number);
}

class PlatformIntentActionService implements IntentActionService {
  static const _channel = MethodChannel('pocketllm_lite/intents');

  Future<bool> _call(String method, Map<String, Object?> args) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on MissingPluginException {
      return false; // not Android
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> setTimer({required int seconds, String label = ''}) =>
      _call('setTimer', {'seconds': seconds, 'label': label});

  @override
  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String label = '',
  }) =>
      _call('setAlarm', {'hour': hour, 'minute': minute, 'label': label});

  @override
  Future<bool> openMap(String query) => _call('openMap', {'query': query});

  @override
  Future<bool> dial(String number) => _call('dial', {'number': number});
}

/// Which model-callable tools open other apps. They are off until the person
/// turns each one on in Settings, and each use still asks for confirmation.
class IntentToolCatalog {
  static const setTimer = 'set_timer';
  static const setAlarm = 'set_alarm';
  static const searchMaps = 'search_maps';
  static const dialNumber = 'dial_number';

  static const names = {setTimer, setAlarm, searchMaps, dialNumber};

  static const descriptions = {
    setTimer: 'Open the clock app with a timer ready to start.',
    setAlarm: 'Open the clock app with an alarm ready to save.',
    searchMaps: 'Open your maps app searching for a place.',
    dialNumber: 'Open the phone dialer with a number typed in. It never '
        'places the call.',
  };

  static const titles = {
    setTimer: 'Set a timer',
    setAlarm: 'Set an alarm',
    searchMaps: 'Search maps',
    dialNumber: 'Dial a number',
  };
}
