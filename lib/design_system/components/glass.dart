import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    return SafeArea(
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
