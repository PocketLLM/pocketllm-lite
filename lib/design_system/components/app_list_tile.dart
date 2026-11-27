import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../icons/app_icons.dart';
import '../tokens/app_sizes.dart';

/// A settings-style row: an icon in a tonal circle, a title, an optional
/// subtitle and an optional trailing widget. At least 56 dp tall, so it is
/// always an easy touch target.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final AppIconSpec? icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Styles the row as a dangerous action such as delete.
  final bool destructive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = destructive ? colors.error : colors.onSurface;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: ListTile(
        enabled: enabled,
        onTap: onTap,
        minTileHeight: AppSizes.touchTarget,
        leading: icon == null
            ? null
            : CircleAvatar(
                radius: 20,
                backgroundColor: destructive
                    ? colors.errorContainer
                    : colors.secondaryContainer,
                child: AppIcon(
                  icon!,
                  size: AppSizes.iconMd,
                  color: destructive
                      ? colors.onErrorContainer
                      : colors.onSecondaryContainer,
                ),
              ),
        title: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(color: foreground),
        ),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: trailing ??
            (onTap == null
                ? null
                : AppIcon(
                    AppIcons.chevronRight,
                    color: colors.onSurfaceVariant,
                    size: AppSizes.iconMd,
                  )),
      ),
    );
  }
}
