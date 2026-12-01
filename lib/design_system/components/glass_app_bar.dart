import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'glass.dart';

/// A single, adaptive, customizable detached Liquid Glass top bar shared across
/// screens: a floating glass leading tile (back button or custom [leading]), a
/// centered or expanded glass title capsule ([title], [subtitle], or custom
/// [titleWidget]), and adaptive trailing [actions] (a single tile for one
/// action, or one unified glass capsule when two or more actions are shown).
///
/// Use it as a [Scaffold.appBar]. Pair it with
/// `extendBodyBehindAppBar: true` and [LiquidGlassDetachedAppBar.bodyInset]
/// so content scrolls beneath the glass.
class LiquidGlassDetachedAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const LiquidGlassDetachedAppBar({
    super.key,
    this.title = '',
    this.subtitle,
    this.titleWidget,
    this.leading,
    this.onBack,
    this.showBack = true,
    this.backIcon = LucideIcons.chevronLeft,
    this.backTooltip,
    this.actions = const [],
    this.centerTitle = true,
    this.expandTitle = false,
    this.groupActions,
    this.density = GlassDensity.thin,
    this.bottom,
  });

  final String title;

  /// Optional second line under the title.
  final String? subtitle;

  /// Optional custom widget rendered inside the title glass capsule instead of
  /// [title] / [subtitle] (e.g. a search [TextField] or a title with a badge).
  final Widget? titleWidget;

  /// Optional custom leading widget placed in the leading glass tile.
  final Widget? leading;
  final VoidCallback? onBack;
  final bool showBack;
  final IconData backIcon;
  final String? backTooltip;
  final List<Widget> actions;

  /// Whether the title capsule centers between leading and trailing controls.
  final bool centerTitle;

  /// Whether the title capsule expands to fill the space between leading and
  /// trailing controls (useful for inline search fields).
  final bool expandTitle;

  /// Whether multiple [actions] are grouped into a single glass capsule.
  /// Defaults to `true` when two or more visible actions are present.
  final bool? groupActions;

  /// Glass translucency for all bar pieces.
  final GlassDensity density;

  /// Optional widget placed directly below the floating bar row.
  final PreferredSizeWidget? bottom;

  static const double _barHeight = LiquidGlassSquareButton.size;
  static const double _verticalGap = 8;

  /// Space the body should leave at the top when it extends behind the bar.
  static double bodyInset(
    BuildContext context, {
    PreferredSizeWidget? bottom,
  }) =>
      MediaQuery.paddingOf(context).top +
      _barHeight +
      _verticalGap * 2 +
      (bottom?.preferredSize.height ?? 0);

  @override
  Size get preferredSize => Size.fromHeight(
        _barHeight + _verticalGap * 2 + (bottom?.preferredSize.height ?? 0),
      );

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

    Widget? leadingSlot;
    if (leading != null) {
      leadingSlot = _GlassActionSlot(density: density, child: leading!);
    } else if (showBack) {
      leadingSlot = LiquidGlassSquareButton(
        icon: backIcon,
        tooltip:
            backTooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
        density: density,
        onTap: () => _back(context),
      );
    }

    Widget? trailingSlot;
    if (visibleActions.length == 1 && groupActions != true) {
      trailingSlot =
          _GlassActionSlot(density: density, child: visibleActions.first);
    } else if (visibleActions.isNotEmpty) {
      final useGroup = groupActions ?? visibleActions.length >= 2;
      if (useGroup) {
        trailingSlot = _GlassActionGroup(
          density: density,
          children: visibleActions,
        );
      } else {
        trailingSlot = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < visibleActions.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              _GlassActionSlot(density: density, child: visibleActions[i]),
            ],
          ],
        );
      }
    }

    final Widget titleInner = titleWidget ??
        Semantics(
          header: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: centerTitle
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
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
        );

    final Widget middleCapsule = SizedBox(
      width: expandTitle ? double.infinity : null,
      height: _barHeight,
      child: GlassPanel(
        radius: 999,
        density: density,
        shadow: true,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: expandTitle ? 16 : 18),
          child: expandTitle
              ? Align(alignment: Alignment.centerLeft, child: titleInner)
              : Center(widthFactor: 1, child: titleInner),
        ),
      ),
    );

    final Widget barRow = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: _verticalGap,
      ),
      child: SizedBox(
        height: _barHeight,
        child: NavigationToolbar(
          centerMiddle: !expandTitle && centerTitle,
          middleSpacing: 8,
          leading: leadingSlot,
          middle: middleCapsule,
          trailing: trailingSlot,
        ),
      ),
    );

    return SafeArea(
      bottom: false,
      child: bottom == null
          ? barRow
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                barRow,
                bottom!,
              ],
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
    this.density = GlassDensity.thin,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final GlassDensity density;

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
          density: density,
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
  const _GlassActionSlot({
    required this.child,
    this.density = GlassDensity.thin,
  });

  final Widget child;
  final GlassDensity density;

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
        density: density,
        shadow: true,
        child: _ActionButtonThemes(
          buttonWidth: LiquidGlassSquareButton.size,
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// Groups two or more trailing actions inside a single compact glass capsule
/// so multi-action toolbars stay balanced and leave room for the title.
class _GlassActionGroup extends StatelessWidget {
  const _GlassActionGroup({
    required this.children,
    this.density = GlassDensity.thin,
  });

  final List<Widget> children;
  final GlassDensity density;

  @override
  Widget build(BuildContext context) {
    final double slotWidth = children.length >= 3 ? 38 : 40;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LiquidGlassSquareButton.size,
        maxHeight: LiquidGlassSquareButton.size,
      ),
      child: GlassPanel(
        radius: 14,
        density: density,
        shadow: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: _ActionButtonThemes(
            buttonWidth: slotWidth,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButtonThemes extends StatelessWidget {
  const _ActionButtonThemes({
    required this.buttonWidth,
    required this.child,
  });

  final double buttonWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: Size(buttonWidth, LiquidGlassSquareButton.size),
          maximumSize: Size(buttonWidth, LiquidGlassSquareButton.size),
          padding: EdgeInsets.zero,
          iconSize: 19,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      child: TextButtonTheme(
        data: TextButtonThemeData(
          style: TextButton.styleFrom(
            minimumSize: Size(buttonWidth, LiquidGlassSquareButton.size),
            maximumSize: const Size(
              double.infinity,
              LiquidGlassSquareButton.size,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        child: child,
      ),
    );
  }
}
