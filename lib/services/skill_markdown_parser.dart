import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import '../features/chat/domain/models/skill.dart';
import 'skill_pack.dart';

/// Interop parser & encoder for portable `SKILL.md` files and zipped skill
/// folders (`<skill-name>/SKILL.md`) with YAML frontmatter (`name`,
/// `description`, optional `title`).
///
/// Mirrors the safety invariants of [SkillPack]: size caps, control-char
/// scrubbing, safe kebab-case slugs, no overwrite of existing IDs, and
/// imported skills start **disabled** until reviewed.
class SkillMarkdownParser {
  static const int maxZipBytes = 2 * 1024 * 1024;

  const SkillMarkdownParser();

  /// Encodes [skill] into a portable `SKILL.md` document with YAML frontmatter.
  static String encode(Skill skill) {
    final safeDesc = skill.description.replaceAll('"', r'\"');
    final safeTitle = skill.title.replaceAll('"', r'\"');
    return '---\n'
        'name: ${skill.id}\n'
        'title: "$safeTitle"\n'
        'description: "$safeDesc"\n'
        '---\n\n'
        '${skill.body.trim()}\n';
  }

  /// Parses a single `SKILL.md` document into a [SkillPackResult].
  static SkillPackResult parseMarkdown(
    String content, {
    String? fallbackSlug,
    String? sourceUrl,
    Set<String> existingIds = const {},
    bool startEnabled = false,
  }) {
    if (utf8.encode(content).length > SkillPack.maxPackBytes) {
      return const SkillPackResult.failure(
        'This SKILL.md file is too large to import.',
      );
    }

    final normalized = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');
    final metadata = <String, String>{};
    var bodyStartIndex = 0;

    if (lines.isNotEmpty && lines.first.trim() == '---') {
      var endIdx = -1;
      for (var i = 1; i < lines.length; i++) {
        if (lines[i].trim() == '---') {
          endIdx = i;
          break;
        }
      }
      if (endIdx != -1) {
        bodyStartIndex = endIdx + 1;
        _parseYamlFrontmatter(lines.sublist(1, endIdx), metadata);
      }
    }

    final rawBody = _clean(
      lines.sublist(bodyStartIndex).join('\n'),
      keepNewlines: true,
    );
    if (rawBody.isEmpty || rawBody.length > SkillPack.maxBody) {
      return const SkillPackResult.failure(
        'SKILL.md instructions are empty or exceed the 20,000-character limit.',
      );
    }

    final rawName = metadata['name'] ?? fallbackSlug ?? 'imported-skill';
    final baseSlug = _toSlug(rawName);
    final finalId = _dedupeId(baseSlug, existingIds);

    final rawTitle = metadata['title']?.trim();
    final title = _clean(
      (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : _titleFromSlug(baseSlug),
    );
    final clippedTitle = title.length > SkillPack.maxTitle
        ? title.substring(0, SkillPack.maxTitle).trim()
        : title;

    final rawDesc = _clean(metadata['description'] ?? '');
    final description = rawDesc.isEmpty
        ? 'Imported SKILL.md instructions.'
        : (rawDesc.length > SkillPack.maxDescription
            ? '${rawDesc.substring(0, SkillPack.maxDescription - 1).trim()}…'
            : rawDesc);

    return SkillPackResult(
      skills: [
        Skill(
          id: finalId,
          title: clippedTitle.isEmpty ? finalId : clippedTitle,
          description: description,
          body: rawBody,
          githubUrl: sourceUrl,
          isEnabled: startEnabled,
        ),
      ],
    );
  }

  /// Parses a `.zip` archive containing one or more `SKILL.md` files (either
  /// at archive root or inside `<folder>/SKILL.md` directories).
  static SkillPackResult parseZipArchive(
    Uint8List zipBytes, {
    Set<String> existingIds = const {},
  }) {
    if (zipBytes.length > maxZipBytes) {
      return const SkillPackResult.failure(
        'This skill archive exceeds the 2 MB safety limit.',
      );
    }
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      return const SkillPackResult.failure(
        'Could not open this ZIP archive.',
      );
    }

    final skills = <Skill>[];
    final rejected = <String>[];
    final usedIds = {...existingIds};

    for (final entry in archive.files) {
      if (!entry.isFile) continue;
      final normalizedPath = entry.name.replaceAll('\\', '/');
      if (normalizedPath.contains('__MACOSX/') ||
          p.basename(normalizedPath).startsWith('._')) {
        continue;
      }
      if (p.basename(normalizedPath).toLowerCase() != 'skill.md') continue;
      if (skills.length >= SkillPack.maxSkills) {
        rejected.add(
          '$normalizedPath: exceeded max ${SkillPack.maxSkills} skills per import',
        );
        continue;
      }
      final rawBytes = entry.content;
      final folderName = p.basename(p.dirname(normalizedPath));
      final fallbackSlug =
          (folderName.isEmpty || folderName == '.') ? null : folderName;
      final parsed = parseMarkdown(
        utf8.decode(rawBytes, allowMalformed: true),
        fallbackSlug: fallbackSlug,
        existingIds: usedIds,
      );
      if (parsed.isOk && parsed.skills.isNotEmpty) {
        for (final skill in parsed.skills) {
          usedIds.add(skill.id);
          skills.add(skill);
        }
      } else {
        rejected.add('$normalizedPath: ${parsed.error ?? 'invalid SKILL.md'}');
      }
    }

    if (skills.isEmpty && rejected.isEmpty) {
      return const SkillPackResult.failure(
        'No SKILL.md files were found in this archive.',
      );
    }
    return SkillPackResult(skills: skills, rejected: rejected);
  }

  static void _parseYamlFrontmatter(
    List<String> lines,
    Map<String, String> out,
  ) {
    String? currentBlockKey;
    final blockBuffer = <String>[];

    void flushBlock() {
      if (currentBlockKey != null) {
        out[currentBlockKey!] = blockBuffer.join(' ').trim();
        currentBlockKey = null;
        blockBuffer.clear();
      }
    }

    for (final rawLine in lines) {
      if (currentBlockKey != null) {
        if (rawLine.startsWith(' ') || rawLine.startsWith('\t')) {
          final part = rawLine.trim();
          if (part.isNotEmpty) blockBuffer.add(part);
          continue;
        }
        flushBlock();
      }
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final colonIdx = trimmed.indexOf(':');
      if (colonIdx <= 0) continue;
      final key = trimmed.substring(0, colonIdx).trim().toLowerCase();
      final val = trimmed.substring(colonIdx + 1).trim();
      if (val == '|' || val == '>' || val == '|-' || val == '>-') {
        currentBlockKey = key;
        continue;
      }
      out[key] = _unquote(val);
    }
    flushBlock();
  }

  static String _unquote(String val) {
    if (val.length >= 2) {
      if ((val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))) {
        return val.substring(1, val.length - 1).replaceAll(r'\"', '"');
      }
    }
    return val;
  }

  static String _toSlug(String raw) {
    final slug = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    if (slug.length < 2) return 'imported-skill';
    return slug.length > 40 ? slug.substring(0, 40) : slug;
  }

  static String _dedupeId(String base, Set<String> existing) {
    var candidate = base;
    var counter = 2;
    while (existing.contains(candidate)) {
      final suffix = '-$counter';
      candidate =
          '${base.substring(0, base.length.clamp(0, 40 - suffix.length))}$suffix';
      counter++;
    }
    return candidate;
  }

  static String _titleFromSlug(String slug) {
    return slug
        .split('-')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  static String _clean(String value, {bool keepNewlines = false}) {
    final pattern = keepNewlines
        ? RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]')
        : RegExp(r'[\u0000-\u001F\u007F]');
    return value.replaceAll(pattern, keepNewlines ? '' : ' ').trim();
  }
}
