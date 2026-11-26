import 'package:flutter/material.dart';

import '../../../../design_system/design_system.dart';
import '../../domain/models/message_citation.dart';

/// Chips under a reply that list the document passages the model was given.
/// Tapping one opens the exact passage, with its file and page or section.
class CitationChips extends StatelessWidget {
  const CitationChips({
    super.key,
    required this.citations,
    required this.textColor,
    this.fontSize = 14,
  });

  final List<MessageCitation> citations;
  final Color textColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (citations.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            citations.length == 1
                ? 'Source passage'
                : '${citations.length} source passages',
            style: theme.textTheme.labelSmall?.copyWith(
              color: textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < citations.length; i++)
                Semantics(
                  button: true,
                  label: 'Source ${i + 1}: ${citations[i].label}. '
                      'Opens the passage.',
                  excludeSemantics: true,
                  child: ActionChip(
                    avatar: AppIcon(
                      AppIcons.descriptionOutlined,
                      size: 16,
                      color: textColor.withValues(alpha: 0.8),
                    ),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        citations[i].label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontSize: fontSize * 0.85,
                        ),
                      ),
                    ),
                    backgroundColor: textColor.withValues(alpha: 0.1),
                    side: BorderSide(color: textColor.withValues(alpha: 0.2)),
                    onPressed: () => showCitationSheet(context, citations[i]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows one cited passage in a bottom sheet.
Future<void> showCitationSheet(BuildContext context, MessageCitation citation) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(citation.filename, style: theme.textTheme.titleMedium),
                if (citation.page != null || citation.section != null)
                  Text(
                    citation.page != null
                        ? 'Page ${citation.page}'
                        : 'Section ${citation.section}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: SelectableText(
                      citation.excerpt,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'This is the passage the app gave the model. The model may '
                  'not have used it, so check the reply against it.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
