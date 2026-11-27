import 'dart:convert';

import '../features/chat/domain/models/skill.dart';

/// Share and import skills as a single JSON file.
///
/// A pack can come from anyone, so reading one is defensive: size and count
/// limits, a strict id format, control characters removed, web links dropped,
/// and every imported skill starts **disabled** until the person reviews it
/// and switches it on. Importing never runs anything; a skill is only text
/// instructions that shape a prompt.
class SkillPack {
  static const format = 'pocketllm-skillpack';
  static const version = 1;

  static const maxPackBytes = 256 * 1024;
  static const maxSkills = 50;
  static const maxTitle = 80;
  static const maxDescription = 400;
  static const maxBody = 20000;
  static final idPattern = RegExp(r'^[a-z0-9][a-z0-9-]{1,39}$');

  /// Writes [skills] as a pack. Web links are not exported, so a pack never
  /// carries someone's install source.
  static String encode(Iterable<Skill> skills) {
    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': version,
      'skills': [
        for (final skill in skills)
          {
            'id': skill.id,
            'title': skill.title,
            'description': skill.description,
            'body': skill.body,
          },
      ],
    });
  }

  /// Reads a pack. Problems with single skills are reported in
  /// [SkillPackResult.rejected] and do not stop the others.
  static SkillPackResult decode(
    String text, {
    Set<String> existingIds = const {},
  }) {
    if (utf8.encode(text).length > maxPackBytes) {
      return const SkillPackResult.failure(
          'This file is too large to be a skill pack.');
    }
    Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException {
      return const SkillPackResult.failure(
          'This is not a valid skill pack file.');
    }
    if (data is! Map || data['format'] != format) {
      return const SkillPackResult.failure(
          'This file is not a PocketLLM skill pack.');
    }
    if (data['version'] is! int || (data['version'] as int) > version) {
      return const SkillPackResult.failure(
        'This pack was made by a newer version of the app.',
      );
    }
    final raw = data['skills'];
    if (raw is! List) {
      return const SkillPackResult.failure('The pack has no skills list.');
    }
    if (raw.length > maxSkills) {
      return SkillPackResult.failure(
          'A pack may hold at most $maxSkills skills.');
    }

    final skills = <Skill>[];
    final rejected = <String>[];
    final used = {...existingIds};
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! Map) {
        rejected.add('Item ${i + 1}: not a skill');
        continue;
      }
      final id = _clean(item['id']).toLowerCase();
      final title = _clean(item['title']);
      final description = _clean(item['description']);
      final body = _clean(item['body'], keepNewlines: true);
      if (!idPattern.hasMatch(id)) {
        rejected.add('Item ${i + 1}: invalid id "$id"');
        continue;
      }
      if (title.isEmpty || title.length > maxTitle) {
        rejected
            .add('$id: the title is empty or longer than $maxTitle characters');
        continue;
      }
      if (description.length > maxDescription) {
        rejected.add(
            '$id: the description is longer than $maxDescription characters');
        continue;
      }
      if (body.isEmpty || body.length > maxBody) {
        rejected.add(
            '$id: the instructions are empty or longer than $maxBody characters');
        continue;
      }
      // Never overwrite a skill the person already has: pick a free id.
      var finalId = id;
      var counter = 2;
      while (used.contains(finalId)) {
        final suffix = '-$counter';
        finalId =
            '${id.substring(0, id.length.clamp(0, 40 - suffix.length))}$suffix';
        counter++;
      }
      used.add(finalId);
      skills.add(
        Skill(
          id: finalId,
          title: title,
          description: description,
          body: body,
          isEnabled: false,
        ),
      );
    }
    return SkillPackResult(skills: skills, rejected: rejected);
  }

  /// Trims text and removes control characters (and, unless [keepNewlines],
  /// line breaks), so pasted text cannot smuggle in terminal or markup tricks.
  static String _clean(Object? value, {bool keepNewlines = false}) {
    if (value is! String) return '';
    final pattern = keepNewlines
        ? RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]')
        : RegExp(r'[\u0000-\u001F\u007F]');
    return value.replaceAll(pattern, keepNewlines ? '' : ' ').trim();
  }
}

class SkillPackResult {
  const SkillPackResult({required this.skills, this.rejected = const []})
      : error = null;
  const SkillPackResult.failure(this.error)
      : skills = const [],
        rejected = const [];

  final List<Skill> skills;
  final List<String> rejected;

  /// Set when the whole file could not be read.
  final String? error;

  bool get isOk => error == null;
}
