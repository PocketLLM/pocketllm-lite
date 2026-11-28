import 'package:flutter/material.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_toggle/liquid_glass_toggle.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers.dart';
import '../../../../services/response_report.dart';

/// Lets the user report a harmful, offensive or wrong AI response.
///
/// Nothing leaves the device unless the user taps "Share report" and picks a
/// destination in the system share sheet. "Save on this device" only writes a
/// content-free line to the local activity log.
Future<void> showReportResponseDialog(
  BuildContext context,
  WidgetRef ref, {
  required String response,
  required String modelName,
  String? prompt,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => _ReportSheet(
      response: response,
      modelName: modelName,
      prompt: prompt,
      onSave: (report) {
        ref
            .read(storageServiceProvider)
            .logActivity('AI response report', report.toLogSummary());
      },
    ),
  );
}

class _ReportSheet extends StatefulWidget {
  final String response;
  final String modelName;
  final String? prompt;
  final void Function(ResponseReport report) onSave;

  const _ReportSheet({
    required this.response,
    required this.modelName,
    required this.prompt,
    required this.onSave,
  });

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  ResponseReportReason _reason = ResponseReportReason.harmful;
  bool _includePrompt = false;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  ResponseReport _build() => ResponseReport(
        reason: _reason,
        note: _note.text,
        modelName: widget.modelName,
        response: widget.response,
        createdAt: DateTime.now(),
        prompt: _includePrompt ? widget.prompt : null,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasPrompt = widget.prompt != null && widget.prompt!.trim().isNotEmpty;
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text('Report this response',
                  style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 8),
            Text(
              'Reports stay on your phone unless you choose to share them. '
              'Nothing is sent automatically.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in ResponseReportReason.values)
                  ChoiceChip(
                    label: Text(reason.label),
                    selected: _reason == reason,
                    onSelected: (_) => setState(() => _reason = reason),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              maxLines: 3,
              minLines: 2,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'What was wrong? (optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            if (hasPrompt)
              LiquidGlassToggleListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include my message'),
                subtitle: const Text('The message that led to this response.'),
                value: _includePrompt,
                onChanged: (value) => setState(() => _includePrompt = value),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      widget.onSave(_build());
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Saved on this device only'),
                        ),
                      );
                    },
                    child: const Text('Save on this device'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final report = _build();
                      widget.onSave(report);
                      Navigator.pop(context);
                      SharePlus.instance.share(
                        ShareParams(
                          text: report.toShareText(),
                          subject: 'PocketLLM Lite response report',
                        ),
                      );
                    },
                    child: const Text('Share report'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
