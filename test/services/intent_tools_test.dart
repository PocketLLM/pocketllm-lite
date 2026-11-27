import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/intent_action_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';
import 'package:pocketllm_lite/services/tool_permission_store.dart';

class _FakeIntents implements IntentActionService {
  final List<String> calls = [];
  bool handled = true;

  @override
  Future<bool> setTimer({required int seconds, String label = ''}) async {
    calls.add('timer:$seconds:$label');
    return handled;
  }

  @override
  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String label = '',
  }) async {
    calls.add('alarm:$hour:$minute');
    return handled;
  }

  @override
  Future<bool> openMap(String query) async {
    calls.add('map:$query');
    return handled;
  }

  @override
  Future<bool> dial(String number) async {
    calls.add('dial:$number');
    return handled;
  }
}

class _MemoryStorage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      values[key] = value;
}

ParsedToolCall _call(String name, Map<String, dynamic> args) =>
    ParsedToolCall(id: 't', name: name, arguments: args);

void main() {
  late _FakeIntents intents;
  late ToolCallingService tools;

  setUp(() {
    intents = _FakeIntents();
    tools = ToolCallingService(intents: intents);
  });

  test('every intent tool asks for confirmation before opening anything',
      () async {
    for (final name in IntentToolCatalog.names) {
      expect(tools.getTool(name)!.requiresConfirmation, isTrue, reason: name);
    }
    final result = await tools.execute(
      _call('set_timer', {'seconds': 300, 'label': 'tea'}),
      confirm: (tool, call) async => false,
    );
    expect(result.success, isFalse);
    expect(intents.calls, isEmpty, reason: 'declined means nothing opened');
  });

  test('a confirmed call opens the other app with the exact values', () async {
    var shown = '';
    final result = await tools.execute(
      _call('set_alarm', {'hour': 7, 'minute': 30, 'label': 'gym'}),
      confirm: (tool, call) async {
        shown = call.arguments.toString();
        return true;
      },
    );
    expect(result.success, isTrue);
    expect(intents.calls, ['alarm:7:30']);
    expect(shown, contains('7'));
  });

  test('arguments outside the schema never reach the intent', () async {
    final cases = <ParsedToolCall>[
      _call('set_timer', {'seconds': 0}),
      _call('set_timer', {'seconds': 999999}),
      _call('set_alarm', {'hour': 25, 'minute': 0}),
      _call('dial_number', {'number': 'rm -rf /'}),
      _call('dial_number', {'number': '123', 'extra': true}),
      _call('search_maps', {'query': ''}),
    ];
    for (final call in cases) {
      final result = await tools.execute(call, confirm: (_, __) async => true);
      expect(result.success, isFalse, reason: '${call.name} ${call.arguments}');
    }
    expect(intents.calls, isEmpty);
  });

  test('a valid phone number only opens the dialer', () async {
    final result = await tools.execute(
      _call('dial_number', {'number': '+1 (555) 010-0100'}),
      confirm: (_, __) async => true,
    );
    expect(result.success, isTrue);
    expect(intents.calls, ['dial:+1 (555) 010-0100']);
  });

  test('a phone with no handler reports it instead of pretending', () async {
    intents.handled = false;
    final result = await tools.execute(
      _call('search_maps', {'query': 'coffee'}),
      confirm: (_, __) async => true,
    );
    expect(result.success, isFalse);
    expect(result.error, contains('No app'));
  });

  test('the tool schemas expose the new tools to llama.cpp', () {
    final names = tools.toolSchemas().map((t) => t.name);
    expect(names, containsAll(IntentToolCatalog.names));
    final only = tools.toolSchemas(allowedTools: {'calculator'});
    expect(only.map((t) => t.name), ['calculator']);
  });

  group('ToolPermissionStore', () {
    test('everything that opens another app starts off', () {
      final store = ToolPermissionStore(_MemoryStorage());
      expect(store.enabledIntentTools(), isEmpty);
    });

    test('a tool is offered only after it is switched on', () async {
      final storage = _MemoryStorage();
      final store = ToolPermissionStore(storage);
      await store.setEnabled('set_timer', true);
      expect(ToolPermissionStore(storage).enabledIntentTools(), {'set_timer'});
      await store.setEnabled('set_timer', false);
      expect(store.enabledIntentTools(), isEmpty);
    });

    test('unknown tools cannot be enabled', () async {
      final store = ToolPermissionStore(_MemoryStorage());
      expect(() => store.setEnabled('delete_everything', true),
          throwsArgumentError);
    });

    test('corrupt stored data is ignored', () {
      final storage = _MemoryStorage()
        ..values[ToolPermissionStore.settingKey] = {
          'set_timer': 'yes',
          5: true
        };
      expect(ToolPermissionStore(storage).enabledIntentTools(), isEmpty);
    });
  });
}
