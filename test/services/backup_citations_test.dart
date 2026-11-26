import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/domain/models/message_citation.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

void main() {
  late Directory dir;
  late StorageService storage;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('pllm_backup_');
    storage = StorageService();
    await storage.init(testPath: dir.path);
  });

  tearDownAll(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  test('citations and thinking survive export then import', () async {
    const citation = MessageCitation(
      filename: 'a.pdf',
      excerpt: 'passage',
      page: 2,
    );
    await storage.saveChatSession(
      ChatSession(
        id: 'with-citations',
        title: 'T',
        model: 'm',
        createdAt: DateTime(2026),
        messages: [
          ChatMessage(
            role: 'assistant',
            content: 'answer',
            timestamp: DateTime(2026),
            thinkingContent: 'reasoning',
            citations: [citation.encode()],
          ),
        ],
      ),
      log: false,
    );

    final exported = storage.exportData(chatIds: ['with-citations']);
    await storage.deleteChatSession('with-citations');
    await storage.importData(exported);

    final back = storage
        .getChatSessions()
        .firstWhere((s) => s.id == 'with-citations')
        .messages
        .single;
    expect(back.thinkingContent, 'reasoning');
    expect(back.decodedCitations, [citation]);
  });

  test('a backup with damaged citations imports without them', () async {
    final data = {
      'chats': [
        {
          'id': 'damaged',
          'title': 'T',
          'model': 'm',
          'createdAt': DateTime(2026).toIso8601String(),
          'messages': [
            {
              'role': 'assistant',
              'content': 'x',
              'timestamp': DateTime(2026).toIso8601String(),
              'citations': ['junk', 5, '{"filename":"ok.md","excerpt":"e"}'],
            },
          ],
        },
      ],
    };
    await storage.importData(data);
    final message = storage
        .getChatSessions()
        .firstWhere((s) => s.id == 'damaged')
        .messages
        .single;
    expect(message.citations, hasLength(1));
    expect(message.decodedCitations.single.filename, 'ok.md');
  });
}
