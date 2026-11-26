import 'package:flutter/material.dart';

import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';

/// The standard card. Filled by default; use [outlined] for a bordered card
/// on a filled background. Radius, padding and colours come from tokens and
/// the theme, so every card in the app changes together.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = AppSpacing.card,
    this.outlined = false,
    this.margin = EdgeInsets.zero,
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool outlined;
  final EdgeInsetsGeometry margin;

  /// Overrides the surface colour. Prefer a theme role such as
  /// `colorScheme.primaryContainer`.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadii.xlAll,
      side:
          outlined ? BorderSide(color: colors.outlineVariant) : BorderSide.none,
    );
    return Padding(
      padding: margin,
      child: Material(
        color: color ??
            (outlined ? Colors.transparent : colors.surfaceContainerHigh),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
