import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../icons/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_sizes.dart';
import '../tokens/app_spacing.dart';

/// A row for settings lists: the icon sits in a soft rounded square on the
/// left, the title (and an optional one-line hint) in the middle, and a small
/// round arrow on the right. Put several inside an [AppGroup].
///
/// Pass [trailing] to replace the arrow, for example with a Switch.
class AppNavTile extends StatelessWidget {
  const AppNavTile({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final AppIconSpec icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tone = destructive ? scheme.error : scheme.onSurface;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: destructive
                    ? scheme.errorContainer
                    : scheme.surfaceContainerHigh,
                borderRadius: AppRadii.mdAll,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                icon,
                size: AppSizes.iconMd,
                color: destructive ? scheme.onErrorContainer : scheme.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: text.titleSmall?.copyWith(color: tone)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            trailing ??
                (onTap == null
                    ? const SizedBox.shrink()
                    : Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.surfaceContainerLowest,
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        alignment: Alignment.center,
                        child: AppIcon(
                          AppIcons.arrowForwardRounded,
                          size: AppSizes.iconSm,
                          color: scheme.onSurfaceVariant,
                        ),
                      )),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
