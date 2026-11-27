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

/// A yes/no question. Returns true when the person confirms. Mark
/// [destructive] for actions that cannot be undone.
Future<bool> showAppConfirm({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  AppIconSpec? icon,
}) async {
  final colors = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: icon == null
          ? null
          : AppIcon(
              icon,
              size: 28,
              color: destructive ? colors.error : colors.primary,
            ),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
