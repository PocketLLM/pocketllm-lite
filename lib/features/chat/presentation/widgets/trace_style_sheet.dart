import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/design_system.dart';
import '../providers/trace_style_provider.dart';

/// Lets the person choose how reasoning and tool use appear in chat.
Future<void> showTraceStyleSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => const _TraceStyleSheet(),
  );
}

class _TraceStyleSheet extends ConsumerWidget {
  const _TraceStyleSheet();

  static const _options = [
    (
      style: TraceStyle.auto,
      title: 'Automatic',
      body: 'Calm view for chat and web search. The detailed activity view '
          'when agent tools are on or a reply uses tools.',
      orb: AgentOrbState.base,
    ),
    (
      style: TraceStyle.simple,
      title: 'Simple',
      body: 'A short moving headline while the model thinks, then '
          '"Show thinking" with the steps.',
      orb: AgentOrbState.reasoning,
    ),
    (
      style: TraceStyle.detailed,
      title: 'Detailed',
      body: 'Every thought and tool call as a row on a rail, with what was '
          'asked and what came back.',
      orb: AgentOrbState.working,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = ref.watch(traceStyleProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Thinking & tools',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'How replies show their reasoning and tool use.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          for (final option in _options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _OptionTile(
                title: option.title,
                body: option.body,
                orb: option.orb,
                selected: current == option.style,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref.read(traceStyleProvider.notifier).set(option.style);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.title,
    required this.body,
    required this.orb,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String body;
  final AgentOrbState orb;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Semantics(
      selected: selected,
      button: true,
      label: '$title. $body',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected
              ? colors.surfaceBright.withValues(alpha: isDark ? 0.14 : 0.92)
              : colors.surfaceBright.withValues(alpha: isDark ? 0.05 : 0.34),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected
                ? colors.onSurface.withValues(alpha: isDark ? 0.32 : 0.16)
                : colors.outlineVariant.withValues(alpha: 0.28),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: AgentOrb(state: orb, size: 28, paused: !selected),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          body,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected
                        ? colors.onSurface
                        : colors.outline.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
