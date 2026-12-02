import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// How much of the page shows through a glass surface.
enum GlassDensity {
  /// Clearest: menus and small floating surfaces.
  thin,

  /// The default for sheets.
  regular,

  /// Most opaque: long reading surfaces.
  thick,
}

/// Lifts saturation a little so colours behind the glass glow through.
const List<double> _vibrancy = [
  1.28, -0.22, -0.06, 0, 0, //
  -0.08, 1.14, -0.06, 0, 0, //
  -0.08, -0.22, 1.30, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// A liquid-glass surface: a strong blur with lifted colour behind it, a
/// neutral frosted tint, a bright rim along the top edge and a soft shadow.
///
/// Used by every bottom sheet ([showGlassSheet]) and popup menu
/// ([showGlassMenu]) so they share one material.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 32,
    this.density = GlassDensity.regular,
    this.shadow = true,
  });

  final Widget child;
  final double radius;
  final GlassDensity density;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(radius);

    final (double top, double bottom) = switch (density) {
      GlassDensity.thin => isDark ? (0.52, 0.42) : (0.62, 0.50),
      GlassDensity.regular => isDark ? (0.66, 0.56) : (0.76, 0.64),
      GlassDensity.thick => isDark ? (0.82, 0.74) : (0.88, 0.80),
    };
    final tintTop = isDark ? colors.surfaceContainerHigh : colors.surfaceBright;
    final tintBottom =
        isDark ? colors.surfaceContainer : colors.surfaceContainerLow;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: isDark ? 0.5 : 0.16),
                  blurRadius: 44,
                  offset: const Offset(0, 16),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.compose(
            outer: ImageFilter.blur(sigmaX: 32, sigmaY: 32),
            inner: const ColorFilter.matrix(_vibrancy),
          ),
          child: CustomPaint(
            foregroundPainter: _GlassRimPainter(
              highlight: isDark ? colors.onSurface : colors.surfaceBright,
              edge: colors.outlineVariant,
              isDark: isDark,
              radius: radius,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tintTop.withValues(alpha: top),
                    tintBottom.withValues(alpha: bottom),
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the glass rim: a bright specular line along the top edge that fades
/// down the sides, plus a faint hairline all round.
class _GlassRimPainter extends CustomPainter {
  _GlassRimPainter({
    required this.highlight,
    required this.edge,
    required this.isDark,
    required this.radius,
  });

  final Color highlight;
  final Color edge;
  final bool isDark;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.6),
      Radius.circular(radius),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = edge.withValues(alpha: isDark ? 0.32 : 0.26),
    );
    final fade = (radius * 1.6 / size.height).clamp(0.05, 0.4);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            highlight.withValues(alpha: isDark ? 0.28 : 0.95),
            highlight.withValues(alpha: 0),
          ],
          stops: [0, fade],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_GlassRimPainter oldDelegate) =>
      oldDelegate.highlight != highlight ||
      oldDelegate.edge != edge ||
      oldDelegate.isDark != isDark ||
      oldDelegate.radius != radius;
}

/// Solid high-contrast circular close button matching the modal sheet header
/// control (`onSurface` circle with crisp `surface` cross glyph).
class GlassCloseCircleButton extends StatelessWidget {
  const GlassCloseCircleButton({
    super.key,
    required this.onTap,
    this.tooltip = 'Close',
    this.size = 38.0,
  });

  final VoidCallback onTap;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.onSurface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              Icons.close_rounded,
              size: size * 0.5,
              color: colors.surface,
            ),
          ),
        ),
      ),
    );
  }
}

/// The one drag handle a glass sheet shows.
class GlassSheetHandle extends StatelessWidget {
  const GlassSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Center(
        child: Container(
          width: 38,
          height: 5,
          decoration: BoxDecoration(
            color: colors.onSurface.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}

/// A floating glass frame for sheet content: inset from the screen edges, one
/// drag handle, rounded on every corner.
class GlassSheetFrame extends StatelessWidget {
  const GlassSheetFrame({
    super.key,
    required this.child,
    this.showHandle = true,
    this.density = GlassDensity.regular,
  });

  final Widget child;
  final bool showHandle;
  final GlassDensity density;

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: GlassPanel(
            density: density,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showHandle) const GlassSheetHandle(),
                  Flexible(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The app's bottom sheet: a floating liquid-glass card with one handle.
///
/// Takes the same arguments as [showModalBottomSheet] so call sites can swap
/// over directly. Styling arguments (`backgroundColor`, `shape`, `elevation`,
/// `clipBehavior`) are accepted and ignored, because the glass owns the look.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  Color? backgroundColor,
  Color? barrierColor,
  ShapeBorder? shape,
  double? elevation,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  bool useRootNavigator = false,
  RouteSettings? routeSettings,
  AnimationController? transitionAnimationController,
  GlassDensity density = GlassDensity.regular,
}) {
  final colors = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: barrierColor ?? colors.scrim.withValues(alpha: 0.26),
    constraints: constraints,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    transitionAnimationController: transitionAnimationController,
    builder: (sheetContext) => GlassSheetFrame(
      showHandle: showDragHandle ?? true,
      density: density,
      child: Builder(builder: builder),
    ),
  );
}

/// One row of a glass menu.
class GlassMenuItem<T> {
  const GlassMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.leading,
    this.destructive = false,
    this.enabled = true,
  }) : divider = false;

  /// A thin separator between groups of rows.
  const GlassMenuItem.divider()
      : value = null,
        label = '',
        icon = null,
        leading = null,
        destructive = false,
        enabled = false,
        divider = true;

  final T? value;
  final String label;
  final IconData? icon;

  /// A custom leading widget, used instead of [icon].
  final Widget? leading;
  final bool destructive;
  final bool enabled;
  final bool divider;
}

/// Opens a glass popup menu next to [anchor] (in global coordinates) and
/// returns the chosen value.
Future<T?> showGlassMenu<T>({
  required BuildContext context,
  required Rect anchor,
  required List<GlassMenuItem<T>> items,
  double width = 248,
}) {
  HapticFeedback.selectionClick();
  return Navigator.of(context).push<T>(
    _GlassMenuRoute<T>(
      anchor: anchor,
      items: items,
      width: width,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: Navigator.of(context).context,
      ),
    ),
  );
}

/// An icon button that opens a [showGlassMenu]. A glass stand-in for
/// [PopupMenuButton].
class GlassMenuButton<T> extends StatelessWidget {
  const GlassMenuButton({
    super.key,
    required this.itemBuilder,
    required this.onSelected,
    this.icon,
    this.child,
    this.tooltip,
    this.enabled = true,
    this.width = 248,
  });

  final List<GlassMenuItem<T>> Function(BuildContext context) itemBuilder;
  final ValueChanged<T> onSelected;
  final Widget? icon;

  /// Tappable content used instead of an icon button.
  final Widget? child;
  final String? tooltip;
  final bool enabled;
  final double width;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final value = await showGlassMenu<T>(
      context: context,
      anchor: anchor,
      items: itemBuilder(context),
      width: width,
    );
    if (value != null) onSelected(value);
  }

  @override
  Widget build(BuildContext context) {
    if (child != null) {
      return Builder(
        builder: (inner) => InkWell(
          onTap: enabled ? () => _open(inner) : null,
          borderRadius: BorderRadius.circular(20),
          child: child,
        ),
      );
    }
    return Builder(
      builder: (inner) => IconButton(
        tooltip: tooltip,
        onPressed: enabled ? () => _open(inner) : null,
        icon: icon ?? const Icon(Icons.more_vert_rounded),
      ),
    );
  }
}

class _GlassMenuRoute<T> extends PopupRoute<T> {
  _GlassMenuRoute({
    required this.anchor,
    required this.items,
    required this.width,
    required this.barrierLabel,
    required this.capturedThemes,
  });

  final Rect anchor;
  final List<GlassMenuItem<T>> items;
  final double width;
  final CapturedThemes capturedThemes;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 240);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return capturedThemes.wrap(
      _GlassMenuLayout<T>(
        anchor: anchor,
        items: items,
        width: width,
        animation: animation,
      ),
    );
  }
}

class _GlassMenuLayout<T> extends StatelessWidget {
  const _GlassMenuLayout({
    required this.anchor,
    required this.items,
    required this.width,
    required this.animation,
  });

  final Rect anchor;
  final List<GlassMenuItem<T>> items;
  final double width;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final padding = media.padding;
    const gap = 6.0, margin = 10.0;

    final alignRight = anchor.center.dx > screen.width / 2;
    final left = alignRight
        ? (anchor.right - width).clamp(margin, screen.width - width - margin)
        : anchor.left.clamp(margin, screen.width - width - margin);
    final spaceBelow = screen.height - anchor.bottom - padding.bottom - margin;
    final spaceAbove = anchor.top - padding.top - margin;
    final openUp = spaceBelow < 220 && spaceAbove > spaceBelow;
    final maxHeight = (openUp ? spaceAbove : spaceBelow) - gap;

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final origin = Alignment(
      alignRight ? 1 : -1,
      openUp ? 1 : -1,
    );

    final menu = FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
        alignment: origin,
        child: SizedBox(
          width: width,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: GlassPanel(
              radius: 24,
              density: GlassDensity.thin,
              child: Material(
                type: MaterialType.transparency,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final item in items) _row(context, item),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Stack(
      children: [
        Positioned(
          left: left.toDouble(),
          top: openUp ? null : anchor.bottom + gap,
          bottom: openUp ? screen.height - anchor.top + gap : null,
          child: menu,
        ),
      ],
    );
  }

  Widget _row(BuildContext context, GlassMenuItem<T> item) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (item.divider) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Divider(
          height: 1,
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      );
    }
    final color = !item.enabled
        ? colors.onSurface.withValues(alpha: 0.38)
        : item.destructive
            ? colors.error
            : colors.onSurface;
    final leading = item.leading ??
        (item.icon == null ? null : Icon(item.icon, size: 21, color: color));
    return InkWell(
      onTap: item.enabled
          ? () {
              HapticFeedback.selectionClick();
              Navigator.of(context).pop(item.value);
            }
          : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(
            children: [
              if (leading != null) ...[
                IconTheme.merge(
                  data: IconThemeData(color: color, size: 21),
                  child: leading,
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Text(
                  item.label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Semantic accent tone for [LiquidGlassIconBadge] and badges inside
/// [LiquidGlassSheetTile], strictly mapped to Material 3 [ColorScheme] tokens.
enum GlassIconTone {
  primary,
  secondary,
  tertiary,
  neutral,
  destructive,
}

Color _resolveToneColor(ColorScheme colors, GlassIconTone tone) {
  return switch (tone) {
    GlassIconTone.primary => colors.primary,
    GlassIconTone.secondary => colors.secondary,
    GlassIconTone.tertiary => colors.tertiary,
    GlassIconTone.neutral => colors.onSurface,
    GlassIconTone.destructive => colors.error,
  };
}

/// Dimensional frosted squircle icon container with subtle specular top sheen
/// and theme-derived accent tint.
class LiquidGlassIconBadge extends StatelessWidget {
  const LiquidGlassIconBadge({
    super.key,
    required this.icon,
    this.tone = GlassIconTone.primary,
    this.size = 44,
    this.iconSize,
  });

  final IconData icon;
  final GlassIconTone tone;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = _resolveToneColor(colors, tone);
    final fgColor = tone == GlassIconTone.neutral ? colors.onSurface : accent;
    final radius = BorderRadius.circular(size * 0.34);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: isDark ? 0.24 : 0.17),
            accent.withValues(alpha: isDark ? 0.10 : 0.07),
          ],
        ),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.34 : 0.24),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: size * 0.48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (isDark ? colors.onSurface : colors.surfaceBright)
                          .withValues(alpha: isDark ? 0.16 : 0.55),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Icon(
              icon,
              size: iconSize ?? size * 0.48,
              color: fgColor,
            ),
          ],
        ),
      ),
    );
  }
}

/// Frosted circular back button matching [GlassCloseCircleButton] dimensions
/// for multi-step liquid-glass sheets.
class LiquidGlassBackCircle extends StatelessWidget {
  const LiquidGlassBackCircle({
    super.key,
    required this.onTap,
    this.tooltip = 'Back',
    this.size = 38.0,
  });

  final VoidCallback onTap;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark
              ? colors.onSurface.withValues(alpha: 0.10)
              : colors.surfaceBright.withValues(alpha: 0.78),
          border: Border.all(
            color:
                colors.outlineVariant.withValues(alpha: isDark ? 0.30 : 0.36),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                LucideIcons.chevronLeft,
                size: size * 0.5,
                color: colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tactile frosted action row with an embedded [LiquidGlassIconBadge],
/// optional monospace pill badge, and selection/chevron affordance.
class LiquidGlassSheetTile extends StatefulWidget {
  const LiquidGlassSheetTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconTone = GlassIconTone.primary,
    this.leading,
    this.badge,
    this.badgeTone,
    this.selected,
    this.showChevron = true,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final GlassIconTone iconTone;
  final Widget? leading;
  final String? badge;
  final GlassIconTone? badgeTone;
  final bool? selected;
  final bool showChevron;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  State<LiquidGlassSheetTile> createState() => _LiquidGlassSheetTileState();
}

class _LiquidGlassSheetTileState extends State<LiquidGlassSheetTile> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final isSelected = widget.selected ?? false;
    final badgeAccent =
        _resolveToneColor(colors, widget.badgeTone ?? widget.iconTone);

    final leadingWidget = widget.leading ??
        (widget.icon != null
            ? LiquidGlassIconBadge(icon: widget.icon!, tone: widget.iconTone)
            : null);

    Widget? trailingWidget = widget.trailing;
    if (trailingWidget == null) {
      if (widget.selected != null) {
        trailingWidget = _GlassSelectionIndicator(selected: isSelected);
      } else if (widget.showChevron) {
        trailingWidget = Icon(
          LucideIcons.chevronRight,
          size: 18,
          color: colors.onSurfaceVariant,
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapDown: widget.onTap != null ? (_) => _setPressed(true) : null,
          onTapUp: widget.onTap != null ? (_) => _setPressed(false) : null,
          onTapCancel: widget.onTap != null ? () => _setPressed(false) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: isSelected
                  ? (isDark
                      ? colors.onSurface.withValues(alpha: 0.13)
                      : colors.surfaceBright.withValues(alpha: 0.92))
                  : (isDark
                      ? colors.surfaceBright.withValues(alpha: 0.06)
                      : colors.surfaceBright.withValues(alpha: 0.56)),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isSelected
                    ? colors.onSurface.withValues(alpha: isDark ? 0.30 : 0.16)
                    : colors.outlineVariant.withValues(
                        alpha: isDark ? 0.24 : 0.30,
                      ),
              ),
              boxShadow: isSelected && !isDark
                  ? [
                      BoxShadow(
                        color: colors.shadow.withValues(alpha: 0.06),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(22),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onTap == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        widget.onTap!();
                      },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 62),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                    child: Row(
                      children: [
                        if (leadingWidget != null) ...[
                          leadingWidget,
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      widget.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (widget.badge != null) ...[
                                    const SizedBox(width: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badgeAccent.withValues(
                                          alpha: isDark ? 0.18 : 0.12,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: badgeAccent.withValues(
                                            alpha: isDark ? 0.30 : 0.20,
                                          ),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Text(
                                        widget.badge!,
                                        style: TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: badgeAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (widget.subtitle != null &&
                                  widget.subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  widget.subtitle!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    height: 1.32,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (trailingWidget != null) ...[
                          const SizedBox(width: 10),
                          trailingWidget,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassSelectionIndicator extends StatelessWidget {
  const _GlassSelectionIndicator({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: selected ? colors.onSurface : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? colors.onSurface
              : colors.outline.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: Icon(Icons.check_rounded, size: 15, color: colors.surface),
      ),
    );
  }
}

/// High-contrast stadium CTA pill for Liquid Glass bottom sheets and dialogs.
class LiquidGlassPrimaryButton extends StatelessWidget {
  const LiquidGlassPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.secondary = false,
    this.destructive = false,
    this.height = 50,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;
  final bool destructive;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = destructive
        ? colors.error
        : secondary
            ? (isDark
                ? colors.onSurface.withValues(alpha: 0.10)
                : colors.surfaceBright.withValues(alpha: 0.78))
            : colors.onSurface;
    final fgColor = destructive
        ? colors.onError
        : secondary
            ? colors.onSurface
            : colors.surface;
    final side = secondary && !destructive
        ? BorderSide(color: colors.outlineVariant.withValues(alpha: 0.38))
        : BorderSide.none;

    final style = FilledButton.styleFrom(
      backgroundColor: bgColor,
      foregroundColor: fgColor,
      disabledBackgroundColor: bgColor.withValues(alpha: 0.45),
      disabledForegroundColor: fgColor.withValues(alpha: 0.55),
      minimumSize: Size(0, height),
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      shape: StadiumBorder(side: side),
      textStyle: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );

    final handleTap = onPressed == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            onPressed!();
          };

    return SizedBox(
      width: double.infinity,
      child: icon != null
          ? FilledButton.icon(
              onPressed: handleTap,
              style: style,
              icon: Icon(icon, size: 18),
              label: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            )
          : FilledButton(
              onPressed: handleTap,
              style: style,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
    );
  }
}

/// Complete Liquid Glass sheet layout with header, staggered animated body,
/// and optional pinned footer.
class LiquidGlassSheetBody extends StatefulWidget {
  const LiquidGlassSheetBody({
    super.key,
    required this.title,
    this.subtitle,
    this.leadingAction,
    this.onClose,
    required this.children,
    this.footer,
    this.maxHeightFraction = 0.82,
    this.animateItems = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leadingAction;
  final VoidCallback? onClose;
  final List<Widget> children;
  final Widget? footer;
  final double maxHeightFraction;
  final bool animateItems;

  @override
  State<LiquidGlassSheetBody> createState() => _LiquidGlassSheetBodyState();
}

class _LiquidGlassSheetBodyState extends State<LiquidGlassSheetBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || !widget.animateItems) {
      _intro.value = 1;
    } else if (_intro.value == 0 && !_intro.isAnimating) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Widget _stagger(int index, Widget child) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || !widget.animateItems) return child;
    final start = (0.05 + index * 0.06).clamp(0.0, 0.55);
    final anim = CurvedAnimation(
      parent: _intro,
      curve: Interval(
        start,
        (start + 0.45).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.14),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * widget.maxHeightFraction,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 14, 8),
            child: Row(
              children: [
                if (widget.leadingAction != null) ...[
                  widget.leadingAction!,
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          widget.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.35,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      if (widget.subtitle != null &&
                          widget.subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GlassCloseCircleButton(
                  tooltip: 'Close',
                  size: 38,
                  onTap: widget.onClose ?? () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < widget.children.length; i++)
                    _stagger(i, widget.children[i]),
                ],
              ),
            ),
          ),
          if (widget.footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: widget.footer!,
            ),
        ],
      ),
    );
  }
}

/// Opens a floating Liquid Glass bottom sheet structured with
/// [LiquidGlassSheetBody].
Future<T?> showLiquidGlassSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  Widget? leadingAction,
  required List<Widget> Function(BuildContext sheetContext) builder,
  Widget Function(BuildContext sheetContext)? footerBuilder,
  GlassDensity density = GlassDensity.regular,
  bool showDragHandle = true,
  double maxHeightFraction = 0.82,
}) {
  return showGlassSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: showDragHandle,
    density: density,
    builder: (sheetCtx) => LiquidGlassSheetBody(
      title: title,
      subtitle: subtitle,
      leadingAction: leadingAction,
      maxHeightFraction: maxHeightFraction,
      footer: footerBuilder?.call(sheetCtx),
      children: builder(sheetCtx),
    ),
  );
}

/// The app's standard Liquid Glass dialog surface: frosted [GlassPanel] with
/// specular top rim, neutral Material 3 tokens, optional header icon badge,
/// scrollable body, and symmetric pill actions. Replaces raw [AlertDialog].
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    this.icon,
    this.iconWidget,
    this.iconTone = GlassIconTone.neutral,
    this.title,
    this.titleWidget,
    this.content,
    this.actions,
    this.maxWidth = 420,
    this.showCloseButton = false,
    this.onClose,
    this.density = GlassDensity.regular,
    this.contentPadding = const EdgeInsets.fromLTRB(22, 18, 22, 18),
  });

  /// Drop-in Liquid Glass replacement for Material [AlertDialog] that accepts
  /// widget [icon] and [title] slots directly.
  const GlassDialog.alert({
    super.key,
    Widget? icon,
    Widget? title,
    this.content,
    this.actions,
    this.maxWidth = 420,
    this.showCloseButton = false,
    this.onClose,
    this.density = GlassDensity.regular,
    EdgeInsetsGeometry? contentPadding,
    bool? scrollable,
    ShapeBorder? shape,
    Color? backgroundColor,
  })  : icon = null,
        iconWidget = icon,
        iconTone = GlassIconTone.neutral,
        title = null,
        titleWidget = title,
        contentPadding =
            contentPadding ?? const EdgeInsets.fromLTRB(22, 18, 22, 18);

  final IconData? icon;
  final Widget? iconWidget;
  final GlassIconTone iconTone;
  final String? title;
  final Widget? titleWidget;
  final Widget? content;
  final List<Widget>? actions;
  final double maxWidth;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final GlassDensity density;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    final Widget? resolvedIcon = iconWidget ??
        (icon != null
            ? LiquidGlassIconBadge(icon: icon!, tone: iconTone, size: 42)
            : null);

    return AnimatedPadding(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        viewInsets.bottom > 0 ? viewInsets.bottom + 16 : 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: GlassPanel(
            radius: 28,
            density: density,
            shadow: true,
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: contentPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (resolvedIcon != null ||
                        title != null ||
                        titleWidget != null ||
                        showCloseButton)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (resolvedIcon != null) ...[
                            resolvedIcon,
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: titleWidget != null
                                ? DefaultTextStyle.merge(
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.35,
                                      color: colors.onSurface,
                                    ),
                                    child: titleWidget!,
                                  )
                                : (title != null
                                    ? Text(
                                        title!,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.35,
                                          color: colors.onSurface,
                                        ),
                                      )
                                    : const SizedBox.shrink()),
                          ),
                          if (showCloseButton) ...[
                            const SizedBox(width: 8),
                            GlassCloseCircleButton(
                              size: 34,
                              onTap:
                                  onClose ?? () => Navigator.of(context).pop(),
                            ),
                          ],
                        ],
                      ),
                    if (content != null) ...[
                      if (resolvedIcon != null ||
                          title != null ||
                          titleWidget != null ||
                          showCloseButton)
                        const SizedBox(height: 14),
                      Flexible(
                        child: SingleChildScrollView(
                          child: DefaultTextStyle.merge(
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.45,
                            ),
                            child: content!,
                          ),
                        ),
                      ),
                    ],
                    if (actions != null && actions!.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _GlassDialogActionBar(actions: actions!),
                    ],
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

class _GlassDialogActionBar extends StatelessWidget {
  const _GlassDialogActionBar({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    // Style legacy TextButton / FilledButton / OutlinedButton actions inside
    // GlassDialog consistently with neutral Liquid Glass pills so migrated
    // call sites automatically adopt the exact glass button look.
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: colors.onSurface,
            foregroundColor: colors.surface,
            elevation: 0,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: const StadiumBorder(),
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.onSurface,
            backgroundColor: isDark
                ? colors.onSurface.withValues(alpha: 0.08)
                : colors.surfaceBright.withValues(alpha: 0.72),
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.42),
            ),
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: const StadiumBorder(),
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: colors.onSurfaceVariant,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: const StadiumBorder(),
            textStyle: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: actions,
      ),
    );
  }
}

/// Opens a centered Liquid Glass modal dialog with frosted backdrop blur and
/// smooth scale+fade motion. Drop-in replacement for [showDialog].
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  Color? barrierColor,
  RouteSettings? routeSettings,
}) {
  final colors = Theme.of(context).colorScheme;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: barrierColor ?? colors.scrim.withValues(alpha: 0.34),
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, __) => builder(dialogContext),
    transitionBuilder: (dialogContext, animation, _, child) {
      final reduce =
          MediaQuery.maybeOf(dialogContext)?.disableAnimations ?? false;
      if (reduce) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Standard Liquid Glass confirmation popup. Returns true only when confirmed.
Future<bool> showGlassConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  IconData? icon,
  Widget? iconWidget,
}) async {
  final result = await showGlassDialog<bool>(
    context: context,
    builder: (dialogContext) => GlassDialog(
      icon: icon,
      iconWidget: iconWidget,
      iconTone: destructive ? GlassIconTone.destructive : GlassIconTone.neutral,
      title: title,
      content: Text(message),
      actions: [
        Row(
          children: [
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: cancelLabel,
                secondary: true,
                height: 46,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: confirmLabel,
                destructive: destructive,
                height: 46,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return result ?? false;
}
