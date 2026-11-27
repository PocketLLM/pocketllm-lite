import 'dart:async';

import 'package:flutter/services.dart';

/// Something the user asked for from outside the app: a launcher shortcut
/// (long-press the app icon) or the Quick Settings tile.
enum LauncherAction { newChat, modelStore }

LauncherAction? parseLauncherAction(String? name) {
  switch (name) {
    case 'new_chat':
      return LauncherAction.newChat;
    case 'model_store':
      return LauncherAction.modelStore;
    default:
      return null;
  }
}

class LauncherActionService {
  LauncherActionService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('pocketllm_lite/launcher') {
    _channel.setMethodCallHandler(_onCall);
  }

  final MethodChannel _channel;
  final StreamController<LauncherAction> _actions =
      StreamController<LauncherAction>.broadcast();

  /// Actions that arrive while the app is already running.
  Stream<LauncherAction> get actions => _actions.stream;

  /// The action that launched the app, if any. Returns it once.
  Future<LauncherAction?> takeInitialAction() async {
    try {
      return parseLauncherAction(
        await _channel.invokeMethod<String>('takeAction'),
      );
    } on MissingPluginException {
      return null; // not Android, or a test without the channel
    } on PlatformException {
      return null;
    }
  }

  Future<dynamic> _onCall(MethodCall call) async {
    if (call.method == 'onAction') {
      final action = parseLauncherAction(call.arguments as String?);
      if (action != null) _actions.add(action);
    }
    return null;
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_actions.close());
  }
}
