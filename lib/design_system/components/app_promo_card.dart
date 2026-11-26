import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../icons/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';

/// A highlighted banner card at the top of a screen: an icon, a short title
/// and line of text, and one action. It is the "Upgrade to Pro" card from many
/// settings screens, used here to point at the one thing worth doing next.
class AppPromoCard extends StatelessWidget {
  const AppPromoCard({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.icon = AppIcons.sparkles,
    this.margin = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final AppIconSpec icon;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: margin,
      child: Semantics(
        button: true,
        label: '$title. $message $actionLabel',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: AppRadii.xlAll,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.inverseSurface,
                  Color.lerp(scheme.inverseSurface, scheme.primary, 0.35)!,
                ],
              ),
            ),
            child: InkWell(
              borderRadius: AppRadii.xlAll,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    AppIcon(icon, size: 32, color: scheme.inversePrimary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: text.titleSmall?.copyWith(
                              color: scheme.onInverseSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            message,
                            style: text.bodySmall?.copyWith(
                              color: scheme.onInverseSurface
                                  .withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.fullAll,
                        border: Border.all(
                          color: scheme.onInverseSurface.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        actionLabel,
                        style: text.labelMedium?.copyWith(
                          color: scheme.onInverseSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
