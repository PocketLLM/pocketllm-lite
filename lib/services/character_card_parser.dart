import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../core/avatar/avatar_identity_service.dart';
import '../features/chat/domain/models/chat_persona.dart';

/// Parsed result of a Character Card V1/V2 (PNG `chara` chunk or JSON file).
class ParsedCharacterCard {
  final String name;
  final String systemPrompt;
  final String? creator;
  final String? description;
  final String? firstMessage;
  final List<String> tags;

  const ParsedCharacterCard({
    required this.name,
    required this.systemPrompt,
    this.creator,
    this.description,
    this.firstMessage,
    this.tags = const [],
  });

  /// Converts into a [ChatPersona] with a freshly minted PixelOrb seed via
  /// [AvatarIdentityService] (never derived from the name).
  ChatPersona toPersona({
    double temperature = 0.75,
    Iterable<String> existingSeeds = const [],
    AvatarIdentityService avatars = const AvatarIdentityService(),
  }) {
    final seed = avatars.mintSeed(existingSeeds: existingSeeds);
    return ChatPersona(
      id: 'card_${const Uuid().v4().substring(0, 8)}',
      name: name,
      systemPrompt: systemPrompt,
      avatarIcon: '🤖',
      temperature: temperature,
      avatarSeed: seed,
    );
  }
}

/// Parses Character Card V1 and V2 specifications from PNG images (embedded
/// base64 `chara` / `ccv3` `tEXt` chunks) or plain JSON files.
class CharacterCardParser {
  static const int maxCardBytes = 8 * 1024 * 1024;
  static const int maxPromptChars = 16000;

  const CharacterCardParser();

  /// Auto-detects PNG vs JSON from [bytes].
  ParsedCharacterCard? parseBytes(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxCardBytes) return null;
    if (_isPng(bytes)) {
      final jsonText = extractPngCharaJson(bytes);
      if (jsonText == null) return null;
      return parseJson(jsonText);
    }
    return parseJson(utf8.decode(bytes, allowMalformed: true));
  }

  /// Extracts and base64-decodes the `chara` or `ccv3` PNG `tEXt` chunk.
  static String? extractPngCharaJson(Uint8List bytes) {
    if (!_isPng(bytes)) return null;
    final view = ByteData.sublistView(bytes);
    var offset = 8; // Skip 8-byte PNG signature
    String? v2Fallback;

    while (offset + 12 <= bytes.length) {
      final length = view.getUint32(offset, Endian.big);
      final type = String.fromCharCodes(bytes.sublist(offset + 4, offset + 8));
      final dataStart = offset + 8;
      final dataEnd = dataStart + length;
      if (dataEnd + 4 > bytes.length) break;

      if (type == 'tEXt' && length > 0) {
        final chunk = bytes.sublist(dataStart, dataEnd);
        final nullIdx = chunk.indexOf(0);
        if (nullIdx > 0 && nullIdx < chunk.length - 1) {
          final keyword =
              latin1.decode(chunk.sublist(0, nullIdx)).trim().toLowerCase();
          if (keyword == 'ccv3' || keyword == 'chara') {
            final b64 = latin1
                .decode(chunk.sublist(nullIdx + 1))
                .replaceAll(RegExp(r'\s+'), '');
            try {
              final decoded = utf8.decode(
                base64Decode(b64),
                allowMalformed: true,
              );
              if (keyword == 'ccv3') return decoded;
              v2Fallback ??= decoded;
            } catch (_) {
              // Ignore malformed chunk and continue scanning.
            }
          }
        }
      }

      if (type == 'IEND') break;
      offset = dataEnd + 4; // Skip CRC
    }
    return v2Fallback;
  }

  /// Parses Character Card V1 or V2 JSON into a [ParsedCharacterCard].
  ParsedCharacterCard? parseJson(String rawJson) {
    Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;

    // V2/V3 nests fields inside `data`; V1 puts them at top-level.
    final data = decoded['data'] is Map
        ? Map<String, dynamic>.from(decoded['data'] as Map)
        : Map<String, dynamic>.from(decoded);

    final name = _clean(data['name']);
    if (name.isEmpty) return null;

    final systemPromptField = _clean(data['system_prompt'], keepNewlines: true);
    final description = _clean(data['description'], keepNewlines: true);
    final personality = _clean(data['personality'], keepNewlines: true);
    final scenario = _clean(data['scenario'], keepNewlines: true);
    final firstMes = _clean(data['first_mes'], keepNewlines: true);
    final creator = _clean(data['creator']);
    final rawTags = data['tags'];
    final tags = rawTags is List
        ? rawTags
            .whereType<String>()
            .map((t) => _clean(t))
            .where((t) => t.isNotEmpty)
            .take(10)
            .toList(growable: false)
        : const <String>[];

    final parts = <String>[];
    if (systemPromptField.isNotEmpty) {
      parts.add(systemPromptField);
    } else {
      parts.add('You are $name.');
    }
    if (description.isNotEmpty) {
      parts.add('Character description:\n$description');
    }
    if (personality.isNotEmpty) {
      parts.add('Personality:\n$personality');
    }
    if (scenario.isNotEmpty) {
      parts.add('Scenario:\n$scenario');
    }

    var combined = parts.join('\n\n').trim();
    if (combined.isEmpty) return null;
    if (combined.length > maxPromptChars) {
      combined = combined.substring(0, maxPromptChars).trim();
    }

    // Replace SillyTavern {{char}} macro with the character's name.
    combined = combined.replaceAll('{{char}}', name);

    return ParsedCharacterCard(
      name: name.length > 60 ? name.substring(0, 60).trim() : name,
      systemPrompt: combined,
      creator: creator.isEmpty ? null : creator,
      description: description.isEmpty ? null : description,
      firstMessage:
          firstMes.isEmpty ? null : firstMes.replaceAll('{{char}}', name),
      tags: tags,
    );
  }

  static bool _isPng(Uint8List bytes) =>
      bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A;

  static String _clean(Object? raw, {bool keepNewlines = false}) {
    if (raw is! String) return '';
    final pattern = keepNewlines
        ? RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]')
        : RegExp(r'[\u0000-\u001F\u007F]');
    return raw.replaceAll(pattern, keepNewlines ? '' : ' ').trim();
  }
}
