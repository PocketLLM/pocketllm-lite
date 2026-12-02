import 'package:flutter/material.dart';

/// Dissolves scrolling content into the page as it passes under a floating app
/// bar or composer.
///
/// This masks the content's own opacity instead of painting a blurred band on
/// top, so there is no rectangle and therefore no visible edge. The glass pills
/// and composer still blur the faint content that passes behind them.
class EdgeFade extends StatelessWidget {
  const EdgeFade({
    super.key,
    required this.child,
    this.top = 0,
    this.bottom = 0,
  });

  final Widget child;

  /// Height of the fading zone at the top, in logical pixels.
  final double top;

  /// Height of the fading zone at the bottom, in logical pixels.
  final double bottom;

  /// Eased opacity curve from the screen edge (0) to full content (1). Several
  /// stops avoid the banding a two-colour gradient shows.
  static const List<(double, double)> _curve = [
    (0.00, 0.00),
    (0.35, 0.05),
    (0.60, 0.14),
    (0.78, 0.38),
    (0.90, 0.72),
    (1.00, 1.00),
  ];

  @override
  Widget build(BuildContext context) {
    // Only the alpha channel of the mask matters.
    final ink = Theme.of(context).colorScheme.onSurface;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final height = bounds.height <= 0 ? 1.0 : bounds.height;
        final topZone = (top / height).clamp(0.0, 0.48);
        final bottomZone = (bottom / height).clamp(0.0, 0.48);
        final stops = <double>[];
        final colors = <Color>[];
        void add(double stop, double alpha) {
          stops.add(stop);
          colors.add(ink.withValues(alpha: alpha));
        }

        if (topZone > 0) {
          for (final (at, alpha) in _curve) {
            add(at * topZone, alpha);
          }
        } else {
          add(0, 1);
        }
        if (bottomZone > 0) {
          for (final (at, alpha) in _curve.reversed) {
            add(1 - at * bottomZone, alpha);
          }
        } else {
          add(1, 1);
        }
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: stops,
        ).createShader(bounds);
      },
      child: child,
    );
  }
}
