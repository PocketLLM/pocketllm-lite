import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../tokens/app_radii.dart';

/// The big, full-width call to action: a dark pill with a soft gradient, used
/// once per screen for the one thing the person should do next.
///
/// [AppPillButton.light] is the quieter version for a second choice.
class AppPillButton extends StatelessWidget {
  const AppPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.light = false,
  });

  /// A light, outlined pill for the secondary choice.
  const AppPillButton.light({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  }) : light = true;

  final String label;
  final VoidCallback? onPressed;
  final AppIconSpec? icon;
  final bool loading;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null && !loading;
    final foreground = light ? scheme.onSurface : scheme.onInverseSurface;
    final decoration = BoxDecoration(
      borderRadius: AppRadii.fullAll,
      color: light ? scheme.surfaceContainerLowest : null,
      gradient: light
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.inverseSurface,
                Color.lerp(scheme.inverseSurface, scheme.primary, 0.28)!,
              ],
            ),
      border: light ? Border.all(color: scheme.outlineVariant) : null,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled || loading ? 1 : 0.5,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            height: 56,
            decoration: decoration,
            child: InkWell(
              borderRadius: AppRadii.fullAll,
              onTap: enabled
                  ? () {
                      HapticFeedback.lightImpact();
                      onPressed!();
                    }
                  : null,
              child: Center(
                child: loading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: foreground,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            AppIcon(icon!, size: 20, color: foreground),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: foreground,
                                  letterSpacing: 0.4,
                                ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
