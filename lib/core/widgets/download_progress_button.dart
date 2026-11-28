import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Primary action button that morphs cleanly into an inline animated progress
/// bar while a download or install is running.
///
/// Used across the Model Store detail page, Local Model sheet, and OTA Update
/// dialog so tapping Download shows immediate progress inside the button itself.
class DownloadProgressButton extends StatelessWidget {
  const DownloadProgressButton({
    super.key,
    required this.isDownloading,
    required this.idleLabel,
    this.progress,
    this.downloadingLabel,
    this.idleIcon = LucideIcons.download,
    this.onPressed,
    this.onCancel,
    this.height = 54.0,
    this.borderRadius = 18.0,
  });

  final bool isDownloading;

  /// Normalized progress in `[0.0, 1.0]`, or `null` when indeterminate.
  final double? progress;
  final String idleLabel;
  final String? downloadingLabel;
  final IconData idleIcon;
  final VoidCallback? onPressed;
  final VoidCallback? onCancel;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(borderRadius);

    if (!isDownloading) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: FilledButton.icon(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
          icon: Icon(idleIcon, size: 18),
          label: Text(idleLabel),
        ),
      );
    }

    final clamped = progress?.clamp(0.0, 1.0);
    final pctText = clamped != null ? '${(clamped * 100).round()}%' : null;
    final statusText = downloadingLabel ??
        (pctText != null ? 'Downloading… $pctText' : 'Starting download…');

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Material(
        color: colors.primaryContainer,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Smooth animated fill bar sweeping across the button background
            if (clamped != null)
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(end: clamped),
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: value.clamp(0.0, 1.0),
                    child: ColoredBox(color: colors.primary),
                  );
                },
              )
            else
              Align(
                alignment: Alignment.bottomCenter,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  backgroundColor: Colors.transparent,
                  color: colors.primary,
                ),
              ),

            // Subtle crisp border so the track edge reads cleanly on light/dark
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.35),
                  width: 1.0,
                ),
              ),
            ),

            // Foreground label + live percentage + optional inline cancel button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      value: clamped,
                      color: (clamped ?? 0) > 0.48
                          ? colors.onPrimary
                          : colors.onPrimaryContainer,
                      backgroundColor:
                          colors.onPrimaryContainer.withValues(alpha: 0.16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: (clamped ?? 0) > 0.48
                            ? colors.onPrimary
                            : colors.onPrimaryContainer,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (pctText != null &&
                      !(downloadingLabel?.contains('%') ?? false))
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          pctText,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  if (onCancel != null) ...[
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Cancel download',
                      child: InkWell(
                        onTap: onCancel,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: colors.surface.withValues(alpha: 0.88),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            LucideIcons.x,
                            size: 16,
                            color: colors.error,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
