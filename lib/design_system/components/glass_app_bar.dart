import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'glass.dart';

/// A detached Liquid Glass top bar in the style of the chat screen: separate
/// floating glass pieces (a square back button, a title capsule and one glass
/// tile per action) rather than one long bar.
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

  static const double _barHeight = LiquidGlassSquareButton.size;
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

  static bool _isEmptySpacer(Widget widget) =>
      (widget is SizedBox && widget.child == null) || widget is Spacer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleActions = [
      for (final action in actions)
        if (!_isEmptySpacer(action)) action,
    ];

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: _verticalGap,
        ),
        child: SizedBox(
          height: _barHeight,
          child: NavigationToolbar(
            centerMiddle: true,
            middleSpacing: 8,
            leading: showBack
                ? LiquidGlassSquareButton(
                    icon: LucideIcons.chevronLeft,
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    onTap: () => _back(context),
                  )
                : null,
            middle: SizedBox(
              height: _barHeight,
              child: GlassPanel(
                radius: 999,
                density: GlassDensity.thin,
                shadow: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Center(
                    widthFactor: 1,
                    child: Semantics(
                      header: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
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
                                fontSize: 10.5,
                                height: 1.1,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            trailing: visibleActions.isEmpty
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < visibleActions.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        _GlassActionSlot(child: visibleActions[i]),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A floating rounded-square glass button, as used in the chat top bar.
class LiquidGlassSquareButton extends StatelessWidget {
  const LiquidGlassSquareButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  static const double size = 42;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: size,
        height: size,
        child: GlassPanel(
          radius: 14,
          density: GlassDensity.thin,
          shadow: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Center(
                child: Icon(icon, size: 19, color: colors.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gives a screen's own action widget (an [IconButton], a menu, a text
/// button) the same floating glass tile as [LiquidGlassSquareButton].
class _GlassActionSlot extends StatelessWidget {
  const _GlassActionSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: LiquidGlassSquareButton.size,
        minHeight: LiquidGlassSquareButton.size,
        maxHeight: LiquidGlassSquareButton.size,
      ),
      child: GlassPanel(
        radius: 14,
        density: GlassDensity.thin,
        shadow: true,
        child: IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              minimumSize: const Size.square(LiquidGlassSquareButton.size),
              maximumSize: const Size.square(LiquidGlassSquareButton.size),
              padding: EdgeInsets.zero,
              iconSize: 19,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          child: TextButtonTheme(
            data: TextButtonThemeData(
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  LiquidGlassSquareButton.size,
                  LiquidGlassSquareButton.size,
                ),
                maximumSize: const Size(
                  double.infinity,
                  LiquidGlassSquareButton.size,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            child: Center(widthFactor: 1, child: child),
          ),
        ),
      ),
    );
  }
}
