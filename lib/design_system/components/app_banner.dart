import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../icons/app_icons.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';

enum AppBannerKind { info, success, warning, error }

/// A short message with an icon, used for notices, hints and inline errors.
/// Colours come from the theme's container roles, so it follows light, dark
/// and dynamic colour.
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.title,
    this.kind = AppBannerKind.info,
    this.icon,
    this.action,
    this.liveRegion = false,
  });

  final String message;
  final String? title;
  final AppBannerKind kind;

  /// Defaults to an icon that matches [kind].
  final AppIconSpec? icon;

  /// Optional trailing action, usually a `TextButton`.
  final Widget? action;

  /// Announce changes to screen readers (for notices that appear on their own).
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final (background, foreground, defaultIcon) = switch (kind) {
      AppBannerKind.info => (
          colors.surfaceContainerHighest,
          colors.onSurface,
          AppIcons.infoOutline,
        ),
      AppBannerKind.success => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
          AppIcons.checkCircleRounded,
        ),
      AppBannerKind.warning => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
          AppIcons.warningAmberRounded,
        ),
      AppBannerKind.error => (
          colors.errorContainer,
          colors.onErrorContainer,
          AppIcons.errorOutlineRounded,
        ),
    };
    return Semantics(
      liveRegion: liveRegion,
      container: true,
      child: Material(
        color: background,
        borderRadius: AppRadii.lgAll,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(icon ?? defaultIcon, color: foreground, size: 22),
              AppSpacing.gapMd,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: text.titleSmall?.copyWith(color: foreground),
                      ),
                    if (title != null) const SizedBox(height: AppSpacing.xs),
                    Text(
                      message,
                      style: text.bodyMedium?.copyWith(color: foreground),
                    ),
                  ],
                ),
              ),
              if (action != null) ...[AppSpacing.gapSm, action!],
            ],
          ),
        ),
      ),
    );
  }
}
