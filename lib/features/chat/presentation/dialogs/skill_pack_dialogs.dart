import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/skill_markdown_parser.dart';
import '../../../../services/skill_pack.dart';
import '../../domain/models/skill.dart';

/// Shares all skills as one JSON pack file through the system share sheet.
Future<void> exportSkillPack(BuildContext context, WidgetRef ref) async {
  final skills = ref.read(storageServiceProvider).getSkills();
  if (skills.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('There are no skills to export yet.')),
    );
    return;
  }
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/blorple-skills.json');
  await file.writeAsString(SkillPack.encode(skills));
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: 'Blorple skill pack',
    ),
  );
}

/// Shares a single [skill] as a portable `SKILL.md` file with YAML frontmatter.
Future<void> exportSkillMarkdown(BuildContext context, Skill skill) async {
  final directory = await getTemporaryDirectory();
  final folder = Directory(p.join(directory.path, skill.id));
  await folder.create(recursive: true);
  final file = File(p.join(folder.path, 'SKILL.md'));
  await file.writeAsString(SkillMarkdownParser.encode(skill));
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/markdown')],
      subject: '${skill.title} (SKILL.md)',
    ),
  );
}

/// Reads a skill pack (`.json`), a portable `SKILL.md` file, or a `.zip`
/// skill folder archive, previews everything in a Liquid Glass sheet, and
/// saves only the selected skills (starting disabled for safety).
Future<void> importSkillPack(BuildContext context, WidgetRef ref) async {
  final picked = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['json', 'md', 'zip'],
    withData: true,
  );
  final file = picked?.files.single;
  if (file == null) return;
  final bytes = file.bytes ??
      (file.path != null ? await File(file.path!).readAsBytes() : null);
  if (bytes == null) return;
  if (!context.mounted) return;

  final storage = ref.read(storageServiceProvider);
  final existing = storage.getSkills().map((s) => s.id).toSet();
  final ext = p.extension(file.name).toLowerCase();

  final SkillPackResult result;
  if (ext == '.zip') {
    result = SkillMarkdownParser.parseZipArchive(
      bytes,
      existingIds: existing,
    );
  } else if (ext == '.md') {
    final fallbackSlug = p.basenameWithoutExtension(file.name);
    result = SkillMarkdownParser.parseMarkdown(
      utf8.decode(bytes, allowMalformed: true),
      fallbackSlug: fallbackSlug.toLowerCase() == 'skill' ? null : fallbackSlug,
      existingIds: existing,
    );
  } else {
    result = SkillPack.decode(
      utf8.decode(bytes, allowMalformed: true),
      existingIds: existing,
    );
  }

  if (!result.isOk) {
    await showAppConfirm(
      context: context,
      title: 'Cannot import',
      message: result.error!,
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
    return;
  }
  if (result.skills.isEmpty) {
    await showAppConfirm(
      context: context,
      title: 'Nothing to import',
      message: result.rejected.isEmpty
          ? 'The file has no skills.'
          : 'No skill passed the safety checks:\n'
              '${result.rejected.join('\n')}',
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
    return;
  }

  final chosen = await showGlassSheet<List<Skill>>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SkillPackPreview(result: result),
  );
  if (chosen == null || chosen.isEmpty) return;
  for (final skill in chosen) {
    await storage.saveSkill(skill);
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Imported ${chosen.length} skill${chosen.length == 1 ? '' : 's'}, '
          'switched off. Review each one, then turn it on.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _SkillPackPreview extends StatefulWidget {
  const _SkillPackPreview({required this.result});

  final SkillPackResult result;

  @override
  State<_SkillPackPreview> createState() => _SkillPackPreviewState();
}

class _SkillPackPreviewState extends State<_SkillPackPreview> {
  late final Set<String> _selected = {
    for (final skill in widget.result.skills) skill.id,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LiquidGlassSheetBody(
      title: 'Import skills',
      subtitle:
          'Imported skills start switched off so you can review them first.',
      footer: Row(
        children: [
          Expanded(
            child: LiquidGlassPrimaryButton(
              label: 'Cancel',
              secondary: true,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: LiquidGlassPrimaryButton(
              label: 'Import ${_selected.length}',
              icon: LucideIcons.download,
              onPressed: _selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, [
                        for (final skill in widget.result.skills)
                          if (_selected.contains(skill.id)) skill,
                      ]),
            ),
          ),
        ],
      ),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: AppBanner(
            kind: AppBannerKind.warning,
            message:
                'Skills steer the model via progressive disclosure (load_skill). '
                'Review instructions before enabling.',
          ),
        ),
        for (final skill in widget.result.skills)
          LiquidGlassSheetTile(
            title: skill.title,
            subtitle:
                skill.description.isEmpty ? skill.body : skill.description,
            icon: LucideIcons.sparkles,
            iconTone: GlassIconTone.primary,
            badge: '/${skill.id}',
            selected: _selected.contains(skill.id),
            showChevron: false,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (!_selected.remove(skill.id)) {
                  _selected.add(skill.id);
                }
              });
            },
          ),
        if (widget.result.rejected.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '${widget.result.rejected.length} skipped:\n'
            '${widget.result.rejected.join('\n')}',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
          ),
        ],
      ],
    );
  }
}
