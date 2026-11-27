import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/services/interrupted_reply_store.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _MemoryStorage extends StorageService {
  final Map<String, dynamic> settings = {};
  final Map<String, ChatSession> sessions = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      settings[key] = value;

  @override
  Future<void> deleteSetting(String key) async => settings.remove(key);

  @override
  ChatSession? getChatSession(String id) => sessions[id];

  @override
  Future<void> saveChatSession(ChatSession session, {bool log = true}) async =>
      sessions[session.id] = session;
}

ChatSession _session() => ChatSession(
      id: 's1',
      title: 'Sky question',
      model: 'qwen3',
      createdAt: DateTime(2026),
      messages: [
        ChatMessage(
            role: 'user',
            content: 'Why is the sky blue?',
            timestamp: DateTime(2026)),
      ],
    );

void main() {
  late _MemoryStorage storage;
  var now = DateTime(2026, 11, 26, 12);

  setUp(() {
    storage = _MemoryStorage()..sessions['s1'] = _session();
    now = DateTime(2026, 11, 26, 12);
  });

  InterruptedReplyStore store() =>
      InterruptedReplyStore(storage, clock: () => now);

  test('a cut-off reply is added to its chat with a note', () async {
    final s = store();
    await s.save(sessionId: 's1', partial: 'Because light scatt', force: true);
    // The app dies here. On the next start:
    final title = await store().recover();

    expect(title, 'Sky question');
    final messages = storage.sessions['s1']!.messages;
    expect(messages, hasLength(2));
    expect(messages.last.role, 'assistant');
    expect(messages.last.content, contains('Because light scatt'));
    expect(messages.last.content, contains('cut off'));
    expect(storage.settings.containsKey(InterruptedReplyStore.settingKey),
        isFalse);
  });

  test('a reply that finished leaves nothing to recover', () async {
    final s = store();
    await s.save(sessionId: 's1', partial: 'done', force: true);
    await s.clear();
    expect(await store().recover(), isNull);
    expect(storage.sessions['s1']!.messages, hasLength(1));
  });

  test('saves are throttled', () async {
    final s = store();
    await s.save(sessionId: 's1', partial: 'a');
    await s.save(sessionId: 's1', partial: 'ab'); // too soon
    expect(
        (storage.settings[InterruptedReplyStore.settingKey] as Map)['partial'],
        'a');
    now = now.add(const Duration(seconds: 3));
    await s.save(sessionId: 's1', partial: 'abc');
    expect(
        (storage.settings[InterruptedReplyStore.settingKey] as Map)['partial'],
        'abc');
  });

  test('a record for a deleted chat or with nothing written is dropped',
      () async {
    await store().save(sessionId: 'gone', partial: 'text', force: true);
    expect(await store().recover(), isNull);
    expect(storage.settings, isEmpty);

    await store().save(sessionId: 's1', partial: '   ', force: true);
    expect(await store().recover(), isNull);
    expect(storage.sessions['s1']!.messages, hasLength(1));
  });

  test('a corrupt record is ignored safely', () async {
    storage.settings[InterruptedReplyStore.settingKey] = {'sessionId': 5};
    expect(await store().recover(), isNull);
    expect(storage.settings, isEmpty);
  });
}
