import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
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
  final file = File('${directory.path}/pocketllm-skills.json');
  await file.writeAsString(SkillPack.encode(skills));
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: 'PocketLLM skill pack',
    ),
  );
}

/// Reads a skill pack file, shows what is in it, and saves only the skills the
/// person ticks. Imported skills are saved switched off.
Future<void> importSkillPack(BuildContext context, WidgetRef ref) async {
  final picked = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['json'],
    withData: true,
  );
  final bytes = picked?.files.single.bytes;
  if (bytes == null) return;
  if (!context.mounted) return;

  final storage = ref.read(storageServiceProvider);
  final existing = storage.getSkills().map((s) => s.id).toSet();
  final result = SkillPack.decode(
    utf8.decode(bytes, allowMalformed: true),
    existingIds: existing,
  );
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
          ? 'The pack has no skills.'
          : 'No skill in this pack passed the safety checks:\n'
              '${result.rejected.join('\n')}',
      confirmLabel: 'OK',
      cancelLabel: 'Close',
    );
    return;
  }

  final chosen = await showAppSheet<List<Skill>>(
    context: context,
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Import skills', style: theme.textTheme.titleLarge),
        AppSpacing.gapSm,
        const AppBanner(
          kind: AppBannerKind.warning,
          message: 'A skill is text that steers the model. Read what each one '
              'says before you turn it on. They are saved switched off.',
        ),
        AppSpacing.gapMd,
        for (final skill in widget.result.skills)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _selected.contains(skill.id),
            onChanged: (value) => setState(() {
              value == true
                  ? _selected.add(skill.id)
                  : _selected.remove(skill.id);
            }),
            title: Text(skill.title),
            subtitle: Text(
              skill.description.isEmpty ? skill.body : skill.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (widget.result.rejected.isNotEmpty) ...[
          AppSpacing.gapSm,
          Text(
            '${widget.result.rejected.length} skipped:\n'
            '${widget.result.rejected.join('\n')}',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
        ],
        AppSpacing.gapLg,
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
            AppSpacing.gapMd,
            Expanded(
              child: FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.pop(context, [
                          for (final skill in widget.result.skills)
                            if (_selected.contains(skill.id)) skill,
                        ]),
                child: Text('Import ${_selected.length}'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
