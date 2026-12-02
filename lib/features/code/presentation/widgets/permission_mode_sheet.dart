import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../design_system/design_system.dart';
import '../../domain/code_models.dart';

IconData permissionModeIcon(CodePermissionMode mode) => switch (mode) {
      CodePermissionMode.manual => LucideIcons.hand,
      CodePermissionMode.acceptEdits => LucideIcons.codeXml,
      CodePermissionMode.plan => LucideIcons.clipboardList,
      CodePermissionMode.build => LucideIcons.zap,
      CodePermissionMode.bypassAll => LucideIcons.shieldAlert,
    };

/// Opens the Liquid Glass 5-mode permission sheet (Manual, Accept edits, Plan,
/// Build, and red Bypass all with mandatory warning confirmation dialog).
Future<CodePermissionMode?> showPermissionModeSheet(
  BuildContext context, {
  required CodePermissionMode currentMode,
}) async {
  final picked = await showGlassSheet<CodePermissionMode>(
    context: context,
    isScrollControlled: true,
    builder: (sheetCtx) => _PermissionModeSheet(currentMode: currentMode),
  );
  if (picked == null || !context.mounted) return null;

  if (picked == CodePermissionMode.bypassAll &&
      currentMode != CodePermissionMode.bypassAll) {
    final confirmed = await showGlassDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        final colors = Theme.of(dialogCtx).colorScheme;
        return GlassDialog(
          icon: LucideIcons.shieldAlert,
          iconTone: GlassIconTone.destructive,
          title: 'Enable Bypass all?',
          content: const Text(
            'This dangerously skips all permission prompts. The model can run shell commands and edit files automatically. Catastrophic OS/data-wiping commands remain held for your approval.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogCtx, true),
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              child: const Text('Bypass all'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return null;
  }

  return picked;
}

class _PermissionModeSheet extends StatelessWidget {
  const _PermissionModeSheet({required this.currentMode});

  final CodePermissionMode currentMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 0, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Select mode',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                GlassCloseCircleButton(
                  tooltip: 'Close',
                  size: 38,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          for (final mode in CodePermissionMode.values) ...[
            _ModeRow(
              mode: mode,
              selected: mode == currentMode,
              isDark: isDark,
              colors: colors,
              theme: theme,
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.pop(context, mode);
              },
            ),
            if (mode != CodePermissionMode.values.last)
              const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.mode,
    required this.selected,
    required this.isDark,
    required this.colors,
    required this.theme,
    required this.onTap,
  });

  final CodePermissionMode mode;
  final bool selected;
  final bool isDark;
  final ColorScheme colors;
  final ThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDanger = mode.isDangerous;
    final accent = isDanger ? colors.error : colors.onSurface;
    final bg = isDanger
        ? colors.errorContainer.withValues(alpha: selected ? 0.42 : 0.22)
        : selected
            ? (isDark
                ? colors.onSurface.withValues(alpha: 0.13)
                : colors.surfaceBright.withValues(alpha: 0.92))
            : colors.surfaceBright.withValues(alpha: isDark ? 0.06 : 0.36);

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDanger
              ? colors.error.withValues(alpha: 0.45)
              : selected
                  ? colors.onSurface.withValues(alpha: isDark ? 0.32 : 0.18)
                  : colors.outlineVariant.withValues(alpha: 0.28),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Icon(
                permissionModeIcon(mode),
                size: 20,
                color: accent,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mode.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDanger
                            ? colors.error.withValues(alpha: 0.85)
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: accent,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
