import 'dart:async';

import 'package:flutter/services.dart';

/// Talks to the Android foreground service that keeps the app process alive
/// during a model download or a long generation.
abstract class KeepAliveGateway {
  Future<void> start(String title, String text, int progress);
  Future<void> stop();
}

class MethodChannelKeepAliveGateway implements KeepAliveGateway {
  static const _channel = MethodChannel('pocketllm_lite/keepalive');

  @override
  Future<void> start(String title, String text, int progress) =>
      _channel.invokeMethod<void>('start', {
        'title': title,
        'text': text,
        'progress': progress,
      });

  @override
  Future<void> stop() => _channel.invokeMethod<void>('stop');
}

/// One running task that wants the process kept alive.
class KeepAliveLease {
  KeepAliveLease._(this._owner, this._id, this._title);

  final ProcessKeepAlive _owner;
  final int _id;
  final String _title;
  bool _released = false;

  /// Updates the notification text and progress (0 to 100, or null when the
  /// progress is unknown). Calls are throttled, so it is cheap to call often.
  void update(String text, {int? progress}) {
    if (_released) return;
    _owner._update(_id, _title, text, progress ?? -1);
  }

  /// Ends this task. The service stops when the last lease is released.
  Future<void> release() async {
    if (_released) return;
    _released = true;
    await _owner._release(_id);
  }
}

/// Reference-counted wrapper around [KeepAliveGateway].
///
/// Failure to start the service (an old Android version, background limits, a
/// platform without the channel) never fails the task it protects: the work
/// simply runs unprotected.
class ProcessKeepAlive {
  ProcessKeepAlive({
    KeepAliveGateway? gateway,
    Duration minInterval = const Duration(seconds: 1),
    DateTime Function()? clock,
  })  : _gateway = gateway ?? MethodChannelKeepAliveGateway(),
        _minInterval = minInterval,
        _clock = clock ?? DateTime.now;

  static final ProcessKeepAlive instance = ProcessKeepAlive();

  final KeepAliveGateway _gateway;
  final Duration _minInterval;
  final DateTime Function() _clock;
  final Map<int, String> _titles = {};
  int _nextId = 0;
  DateTime? _lastSent;
  int _lastProgress = -2;
  String _lastText = '';

  int get activeLeases => _titles.length;

  Future<KeepAliveLease> acquire(String title, String text) async {
    final id = _nextId++;
    _titles[id] = title;
    await _send(title, text, -1, force: true);
    return KeepAliveLease._(this, id, title);
  }

  void _update(int id, String title, String text, int progress) {
    if (!_titles.containsKey(id)) return;
    unawaited(_send(title, text, progress));
  }

  Future<void> _release(int id) async {
    _titles.remove(id);
    if (_titles.isNotEmpty) return;
    _lastSent = null;
    _lastProgress = -2;
    _lastText = '';
    try {
      await _gateway.stop();
    } catch (_) {
      // Nothing to stop, or not running on Android. Never fail the task.
    }
  }

  Future<void> _send(
    String title,
    String text,
    int progress, {
    bool force = false,
  }) async {
    final now = _clock();
    final last = _lastSent;
    final changedEnough = progress != _lastProgress || text != _lastText;
    if (!force &&
        (!changedEnough ||
            (last != null && now.difference(last) < _minInterval))) {
      return;
    }
    _lastSent = now;
    _lastProgress = progress;
    _lastText = text;
    try {
      await _gateway.start(title, text, progress);
    } catch (_) {
      // Refused by the system, no channel (not Android) or no Flutter binding
      // (plain Dart tests). The protected task continues unprotected.
    }
  }
}
