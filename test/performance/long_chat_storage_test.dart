// ignore_for_file: avoid_print
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

/// Measures how the chat store behaves with a very long conversation and many
/// conversations. The limits are deliberately loose (they guard against an
/// accidental quadratic slowdown, not against a slower laptop); the measured
/// numbers are printed so they can be copied into docs.
void main() {
  late Directory dir;
  late StorageService storage;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('pllm_scale_');
    storage = StorageService();
    await storage.init(testPath: dir.path);
  });

  tearDownAll(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  ChatMessage message(int i) => ChatMessage(
        role: i.isEven ? 'user' : 'assistant',
        content: 'Message $i. ${'lorem ipsum dolor sit amet ' * 20}',
        timestamp: DateTime(2026, 1, 1).add(Duration(seconds: i)),
      );

  test('a 3000 message chat saves and reloads quickly', () async {
    final session = ChatSession(
      id: 'long',
      title: 'Long chat',
      model: 'm',
      messages: [for (var i = 0; i < 3000; i++) message(i)],
      createdAt: DateTime(2026, 1, 1),
    );

    final save = Stopwatch()..start();
    await storage.saveChatSession(session, log: false);
    save.stop();

    final load = Stopwatch()..start();
    final back = storage.getChatSessions().firstWhere((s) => s.id == 'long');
    load.stop();

    print('3000 messages: save ${save.elapsedMilliseconds} ms, '
        'read ${load.elapsedMilliseconds} ms');
    expect(back.messages.length, 3000);
    expect(save.elapsedMilliseconds, lessThan(5000));
    expect(load.elapsedMilliseconds, lessThan(500));
  });

  test('appending to a long chat repeatedly stays linear', () async {
    var session = storage.getChatSessions().firstWhere((s) => s.id == 'long');
    final times = <int>[];
    for (var i = 0; i < 20; i++) {
      session =
          session.copyWith(messages: [...session.messages, message(3000 + i)]);
      final sw = Stopwatch()..start();
      await storage.saveChatSession(session, log: false);
      sw.stop();
      times.add(sw.elapsedMilliseconds);
    }
    final avg = times.reduce((a, b) => a + b) / times.length;
    print('20 appends to a long chat: average ${avg.toStringAsFixed(1)} ms, '
        'worst ${times.reduce((a, b) => a > b ? a : b)} ms');
    expect(avg, lessThan(1500));
  });

  test('1000 chats list and sort quickly', () async {
    for (var i = 0; i < 1000; i++) {
      await storage.saveChatSession(
        ChatSession(
          id: 'c$i',
          title: 'Chat $i',
          model: 'm',
          messages: [message(0), message(1)],
          createdAt: DateTime(2026, 1, 1).add(Duration(minutes: i)),
        ),
        log: false,
      );
    }
    final sw = Stopwatch()..start();
    final list = storage.getChatSessions();
    sw.stop();
    print('1001 chats: list ${sw.elapsedMilliseconds} ms');
    expect(list.length, greaterThanOrEqualTo(1001));
    expect(sw.elapsedMilliseconds, lessThan(500));
  });
}
