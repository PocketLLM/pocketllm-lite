import 'intent_action_service.dart';
import 'storage_service.dart';

/// Which optional tools the person has allowed the model to call.
///
/// Everything that opens another app is off by default. Turning a tool on only
/// lets the model *propose* it: each use still shows the exact values and waits
/// for a tap on Confirm.
class ToolPermissionStore {
  ToolPermissionStore(this._storage);

  static const settingKey = 'tool_permissions';

  final StorageService _storage;

  Map<String, bool> _read() {
    final raw = _storage.getSetting(settingKey);
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        if (entry.key is String && entry.value is bool)
          entry.key as String: entry.value as bool,
    };
  }

  bool isEnabled(String tool) => _read()[tool] ?? false;

  Future<void> setEnabled(String tool, bool enabled) async {
    if (!IntentToolCatalog.names.contains(tool)) {
      throw ArgumentError('Unknown optional tool: $tool');
    }
    final next = _read()..[tool] = enabled;
    await _storage.saveSetting(settingKey, next);
  }

  /// The optional tools the model may be offered right now.
  Set<String> enabledIntentTools() => {
        for (final name in IntentToolCatalog.names)
          if (isEnabled(name)) name,
      };
}
