import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'glass.dart';

/// A detached Liquid Glass top bar: a floating frosted pill inset from the
/// screen edges, with the glass back circle, a title and optional actions.
///
/// Use it as a [Scaffold.appBar]. Pair it with
/// `extendBodyBehindAppBar: true` and [LiquidGlassDetachedAppBar.bodyInset]
/// so content scrolls beneath the glass.
class LiquidGlassDetachedAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const LiquidGlassDetachedAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.showBack = true,
    this.actions = const [],
  });

  final String title;

  /// Optional second line under the title.
  final String? subtitle;
  final VoidCallback? onBack;
  final bool showBack;
  final List<Widget> actions;

  static const double _barHeight = 58;
  static const double _verticalGap = 8;

  /// Space the body should leave at the top when it extends behind the bar.
  static double bodyInset(BuildContext context) =>
      MediaQuery.paddingOf(context).top + _barHeight + _verticalGap * 2;

  @override
  Size get preferredSize =>
      const Size.fromHeight(_barHeight + _verticalGap * 2);

  void _back(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, _verticalGap, 12, _verticalGap),
        child: SizedBox(
          height: _barHeight,
          child: GlassPanel(
            radius: _barHeight / 2,
            density: GlassDensity.thin,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  if (showBack) ...[
                    LiquidGlassBackCircle(onTap: () => _back(context)),
                    const SizedBox(width: 12),
                  ] else
                    const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty)
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
