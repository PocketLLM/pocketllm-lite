import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_sizes.dart';

enum AppChipTone { neutral, accent }

/// A small read-only label with an icon, such as "On this phone".
class AppInfoChip extends StatelessWidget {
  const AppInfoChip({
    super.key,
    required this.label,
    this.icon,
    this.tone = AppChipTone.neutral,
    this.maxWidth = 240,
  });

  final String label;
  final AppIconSpec? icon;
  final AppChipTone tone;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = tone == AppChipTone.accent
        ? colors.secondaryContainer
        : colors.surfaceContainerHigh;
    final foreground = tone == AppChipTone.accent
        ? colors.onSecondaryContainer
        : colors.onSurfaceVariant;
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.fullAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: AppSizes.iconSm, color: foreground),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
