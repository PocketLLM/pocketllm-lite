import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design_system/design_system.dart';
import '../../services/device_model_fit_service.dart';

/// User's choice from [showModelFitDialog].
sealed class ModelFitDialogAction {
  const ModelFitDialogAction();
}

/// User dismissed or cancelled without running/downloading the oversized model.
class ModelFitCancelled extends ModelFitDialogAction {
  const ModelFitCancelled();
}

/// User explicitly chose to proceed despite a non-blocking warning (e.g.
/// downloading a tight/risky model).
class ModelFitProceedAnyway extends ModelFitDialogAction {
  const ModelFitProceedAnyway();
}

/// User tapped one of the dynamically suggested device-compatible models.
class ModelFitPickSuggestion extends ModelFitDialogAction {
  final DynamicModelSuggestion suggestion;
  const ModelFitPickSuggestion(this.suggestion);
}

/// User asked to open Model Store to browse smaller/compatible models.
class ModelFitOpenStore extends ModelFitDialogAction {
  const ModelFitOpenStore();
}

/// Unified Liquid Glass popup explaining why a model is too large or
/// incompatible for this device's RAM & processor, and offering dynamic
/// device-tailored model suggestions.
Future<ModelFitDialogAction> showModelFitDialog({
  required BuildContext context,
  required ModelFitAssessment assessment,
  bool allowProceedAnyway = false,
  String proceedLabel = 'Download Anyway',
}) async {
  final result = await showGlassDialog<ModelFitDialogAction>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final colors = theme.colorScheme;
      final isDark = theme.brightness == Brightness.dark;
      final isBlock = assessment.isBlocked;

      return GlassDialog(
        icon: isBlock ? LucideIcons.shieldAlert : LucideIcons.triangleAlert,
        iconTone: isBlock ? GlassIconTone.destructive : GlassIconTone.neutral,
        title: assessment.headline,
        showCloseButton: true,
        onClose: () =>
            Navigator.of(dialogContext).pop(const ModelFitCancelled()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Dynamic hardware badge (live RAM + processor)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? colors.onSurface.withValues(alpha: 0.08)
                    : colors.surfaceBright.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.34),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.cpu,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      assessment.deviceSummary,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              assessment.explanation,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            if (assessment.suggestions.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Recommended for your device',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              for (final suggestion in assessment.suggestions)
                LiquidGlassSheetTile(
                  icon: suggestion.isInstalled
                      ? LucideIcons.circleCheck
                      : LucideIcons.sparkles,
                  iconTone: GlassIconTone.neutral,
                  title: suggestion.name,
                  subtitle:
                      '${suggestion.formattedSize} · ${suggestion.fitNote}',
                  badge: suggestion.isInstalled
                      ? 'Switch'
                      : suggestion.formatLabel,
                  badgeTone: GlassIconTone.neutral,
                  onTap: () => Navigator.of(dialogContext).pop(
                    ModelFitPickSuggestion(suggestion),
                  ),
                ),
            ],
          ],
        ),
        actions: [
          if (allowProceedAnyway && !assessment.isIncompatibleFormat)
            Row(
              children: [
                Expanded(
                  child: LiquidGlassPrimaryButton(
                    label: 'Cancel',
                    secondary: true,
                    height: 46,
                    onPressed: () => Navigator.of(dialogContext)
                        .pop(const ModelFitCancelled()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LiquidGlassPrimaryButton(
                    label: proceedLabel,
                    height: 46,
                    onPressed: () => Navigator.of(dialogContext)
                        .pop(const ModelFitProceedAnyway()),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: LiquidGlassPrimaryButton(
                    label: 'Close',
                    secondary: true,
                    height: 46,
                    onPressed: () => Navigator.of(dialogContext)
                        .pop(const ModelFitCancelled()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LiquidGlassPrimaryButton(
                    label: 'Model Store',
                    icon: LucideIcons.store,
                    height: 46,
                    onPressed: () => Navigator.of(dialogContext)
                        .pop(const ModelFitOpenStore()),
                  ),
                ),
              ],
            ),
        ],
      );
    },
  );
  return result ?? const ModelFitCancelled();
}
