import 'package:flutter/material.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../tokens/app_spacing.dart';

/// The standard modal bottom sheet: drag handle, safe area, keyboard aware,
/// scrollable when the content is tall.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showGlassSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        MediaQuery.viewInsetsOf(sheetContext).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(child: builder(sheetContext)),
    ),
  );
}

/// A yes/no question rendered in the unified Liquid Glass dialog surface.
/// Returns true when the person confirms. Mark [destructive] for actions that
/// cannot be undone.
Future<bool> showAppConfirm({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  AppIconSpec? icon,
}) {
  final colors = Theme.of(context).colorScheme;
  return showGlassConfirmDialog(
    context: context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    destructive: destructive,
    iconWidget: icon == null
        ? null
        : Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: (destructive ? colors.error : colors.onSurface)
                  .withValues(alpha: 0.12),
              border: Border.all(
                color: (destructive ? colors.error : colors.outlineVariant)
                    .withValues(alpha: 0.30),
              ),
            ),
            alignment: Alignment.center,
            child: AppIcon(
              icon,
              size: 22,
              color: destructive ? colors.error : colors.onSurface,
            ),
          ),
  );
}
