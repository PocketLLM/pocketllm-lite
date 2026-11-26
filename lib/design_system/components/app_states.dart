import 'package:flutter/material.dart';

import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../tokens/app_spacing.dart';

/// Centered progress indicator with an optional label, for screens that are
/// loading.
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (label != null) ...[
            AppSpacing.gapLg,
            Text(label!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

/// A calm error screen with a retry button.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.title = 'Something went wrong',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.errorOutlineRounded,
                size: 40, color: colors.error),
            AppSpacing.gapLg,
            Text(title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            AppSpacing.gapSm,
            Text(message,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center),
            if (onRetry != null) ...[
              AppSpacing.gapLg,
              FilledButton.tonal(
                  onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}

/// A card showing the progress of a long task (a download, an import) with
/// an optional cancel button.
class AppProgressCard extends StatelessWidget {
  const AppProgressCard({
    super.key,
    required this.title,
    required this.status,
    this.progress,
    this.onCancel,
    this.cancelLabel = 'Cancel',
  });

  final String title;
  final String status;

  /// 0 to 1, or null when the progress is unknown.
  final double? progress;
  final VoidCallback? onCancel;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(
                  AppIcons.downloadRounded,
                  color: theme.colorScheme.primary,
                  loop: true,
                ),
                AppSpacing.gapMd,
                Expanded(
                    child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
            AppSpacing.gapMd,
            LinearProgressIndicator(value: progress),
            AppSpacing.gapSm,
            Text(status, style: theme.textTheme.bodySmall),
            if (onCancel != null) ...[
              AppSpacing.gapMd,
              OutlinedButton(onPressed: onCancel, child: Text(cancelLabel)),
            ],
          ],
        ),
      ),
    );
  }
}
