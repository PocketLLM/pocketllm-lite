import 'package:flutter/material.dart';

import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';

/// A rounded block that groups related rows (settings rows, list items) and
/// draws thin dividers between them.
class AppGroup extends StatelessWidget {
  const AppGroup({
    super.key,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    this.color,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  /// Card colour. Defaults to the high surface container.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: margin,
      child: Material(
        color: color ?? colors.surfaceContainerHigh,
        borderRadius: AppRadii.xlAll,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(
                  height: 1,
                  indent: AppSpacing.lg,
                  endIndent: AppSpacing.lg,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
