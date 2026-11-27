import 'package:flutter/material.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';

import 'thinking_trace.dart';

/// Opens the "Steps" sheet that walks through the model's reasoning.
Future<void> showThinkingStepsSheet(BuildContext context, String thinking) {
  final steps = parseThinkingSteps(thinking);
  if (steps.isEmpty) return Future.value();

  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (sheetContext) => ThinkingStepsSheet(steps: steps),
  );
}

/// The sheet body. Public so tests and the design gallery can show it.
class ThinkingStepsSheet extends StatefulWidget {
  const ThinkingStepsSheet({super.key, required this.steps});

  final List<ThinkingStep> steps;

  @override
  State<ThinkingStepsSheet> createState() => _ThinkingStepsSheetState();
}

class _ThinkingStepsSheetState extends State<ThinkingStepsSheet>
    with SingleTickerProviderStateMixin {
  static const _firstDelayMs = 90;
  static const _staggerMs = 65;
  static const _rowMs = 360;
  static const _maxStaggered = 8;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: _firstDelayMs +
          _staggerMs * widget.steps.length.clamp(0, _maxStaggered) +
          _rowMs,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _intro.value = 1;
    } else if (_intro.value == 0 && !_intro.isAnimating) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Animation<double> _rowAnimation(int index) {
    final total = _intro.duration!.inMilliseconds;
    final start =
        (_firstDelayMs + _staggerMs * index.clamp(0, _maxStaggered)) / total;
    final end = (start + _rowMs / total).clamp(0.0, 1.0);
    return CurvedAnimation(
      parent: _intro,
      curve: Interval(start.clamp(0.0, 1.0), end, curve: Curves.easeOutCubic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final steps = widget.steps;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 8),
            child: Semantics(
              header: true,
              child: Text(
                'Steps',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  color: colors.onSurface,
                ),
              ),
            ),
          ),
          Flexible(
            child: SelectionArea(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(28, 18, 28, 12),
                itemCount: steps.length + 1,
                itemBuilder: (context, index) {
                  final animation = _rowAnimation(index);
                  final row = index == steps.length
                      ? const _DoneRow()
                      : _StepRow(step: steps[index]);
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.12),
                        end: Offset.zero,
                      ).animate(animation),
                      child: row,
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

const double _gutter = 28;

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final ThinkingStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.onSurface.withValues(alpha: 0.72),
      height: 1.35,
    );
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 15,
      color: colors.onSurfaceVariant,
      height: 1.5,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: _gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.title, style: titleStyle),
                if (step.body.isNotEmpty && step.body != step.title) ...[
                  const SizedBox(height: 2),
                  Text(step.body, style: bodyStyle),
                ],
              ],
            ),
          ),
          // Bullet on the headline, with a thin line down the text.
          Positioned(
            left: 2,
            top: 9,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.onSurfaceVariant,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: 4.5,
            top: 22,
            bottom: 2,
            child: Container(width: 1, color: colors.outlineVariant),
          ),
        ],
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Transform.translate(
            offset: const Offset(-6, 0),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 20,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: _gutter - 20),
          Text(
            'Done',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.onSurface.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}
