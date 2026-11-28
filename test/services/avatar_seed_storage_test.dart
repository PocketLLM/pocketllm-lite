import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/avatar/avatar_identity_service.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_seed.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

void main() {
  late Directory dir;
  late StorageService storage;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('pllm_avatar_');
    storage = StorageService();
    await storage.init(testPath: dir.path);
  });

  tearDownAll(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  ChatPersona byId(String id) =>
      storage.getPersonas().firstWhere((p) => p.id == id);

  test('the seeded personas get stable, valid seeds', () {
    expect(byId('general_assistant').avatarSeed, 'av1_2307e864');
    expect(byId('python_coder').avatarSeed, 'av1_36ab2523');
    for (final p in storage.getPersonas()) {
      expect(PixelOrbSeedGenerator.isValidSeed(p.avatarSeed), isTrue);
    }
  });

  test('a new persona is saved with a minted seed that edits never change',
      () async {
    await storage.savePersona(
      ChatPersona(id: 'new-one', name: 'First name', systemPrompt: 'p'),
    );
    final seed = byId('new-one').avatarSeed;
    expect(PixelOrbSeedGenerator.isValidSeed(seed), isTrue);

    // Renaming (a copy without a seed) keeps the stored seed.
    await storage.savePersona(
      ChatPersona(id: 'new-one', name: 'Second name', systemPrompt: 'p'),
    );
    expect(byId('new-one').name, 'Second name');
    expect(byId('new-one').avatarSeed, seed);

    // An explicit seed (a Reroll) replaces it.
    const rerolled = 'av1_0badcafe';
    await storage.savePersona(
      byId('new-one').copyWith(avatarSeed: rerolled),
    );
    expect(byId('new-one').avatarSeed, rerolled);
  });

  test('a new persona is spaced in hue from existing ones', () async {
    final minted = <String>[];
    for (var i = 0; i < 4; i++) {
      await storage.savePersona(
        ChatPersona(id: 'spaced-$i', name: 'S$i', systemPrompt: 'p'),
      );
      minted.add(byId('spaced-$i').avatarSeed!);
    }
    expect(minted.toSet(), hasLength(4));
  });

  test('export carries the seed and restore returns it', () async {
    final seed = byId('new-one').avatarSeed;
    final exported = storage.exportBackupData();
    final persona = (exported['personas'] as List)
        .cast<Map>()
        .firstWhere((p) => p['id'] == 'new-one');
    expect(persona['avatarSeed'], seed);

    await storage.restoreBackupDataAtomically(exported);
    expect(byId('new-one').avatarSeed, seed);
  });

  test('a backup from before avatars restores with the stable legacy seed',
      () async {
    final data = {
      'personas': [
        {
          'id': 'old-persona',
          'name': 'Old',
          'systemPrompt': 'p',
          'temperature': 0.5,
          'avatarIcon': '🧙',
        },
      ],
    };
    await storage.restoreBackupDataAtomically(data);
    expect(byId('old-persona').avatarSeed,
        const AvatarIdentityService().legacySeed('old-persona'));
  });

  test('a damaged seed in a backup is replaced, not stored', () async {
    final data = {
      'personas': [
        {
          'id': 'bad-seed',
          'name': 'Bad',
          'systemPrompt': 'p',
          'avatarSeed': 'DROP TABLE',
        },
      ],
    };
    await storage.restoreBackupDataAtomically(data);
    expect(
        PixelOrbSeedGenerator.isValidSeed(byId('bad-seed').avatarSeed), isTrue);
    expect(byId('bad-seed').avatarSeed,
        PixelOrbSeedGenerator.fromLegacyKey('bad-seed'));
  });

  test('a reply keeps the seed of the persona that wrote it', () async {
    await storage.saveChatSession(
      ChatSession(
        id: 'seeded-chat',
        title: 'T',
        model: 'm',
        createdAt: DateTime(2026),
        messages: [
          ChatMessage(
            role: 'assistant',
            content: 'hi',
            timestamp: DateTime(2026),
            avatarSeed: 'av1_36ab2523',
          ),
          ChatMessage(role: 'user', content: 'x', timestamp: DateTime(2026)),
        ],
      ),
      log: false,
    );
    final exported = storage.exportData(chatIds: ['seeded-chat']);
    await storage.deleteChatSession('seeded-chat');
    await storage.importData(exported);

    final back =
        storage.getChatSessions().firstWhere((s) => s.id == 'seeded-chat');
    expect(back.messages.first.avatarSeed, 'av1_36ab2523');
    expect(back.messages.last.avatarSeed, isNull);
  });

  test('a message with a damaged seed imports without it', () async {
    await storage.importData({
      'chats': [
        {
          'id': 'damaged-seed-chat',
          'title': 'T',
          'model': 'm',
          'createdAt': DateTime(2026).toIso8601String(),
          'messages': [
            {
              'role': 'assistant',
              'content': 'x',
              'timestamp': DateTime(2026).toIso8601String(),
              'avatarSeed': '<script>',
            },
          ],
        },
      ],
    });
    final m = storage
        .getChatSessions()
        .firstWhere((s) => s.id == 'damaged-seed-chat')
        .messages
        .single;
    expect(m.avatarSeed, isNull);
  });

  test('messages and personas with different seeds are not equal', () {
    final a =
        ChatMessage(role: 'assistant', content: 'x', timestamp: DateTime(1));
    final b = a.copyWith(avatarSeed: 'av1_00000001');
    expect(a == b, isFalse);
    expect(a.hashCode == b.hashCode, isFalse);
  });
}
