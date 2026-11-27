import 'package:flutter/widgets.dart';

/// Spacing scale (4 dp grid). Use these instead of raw numbers so spacing can
/// be tuned in one place.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 48;

  /// Horizontal gutter of a normal screen.
  static const double screenGutter = 16;

  static const EdgeInsets screen =
      EdgeInsets.symmetric(horizontal: screenGutter);
  static const EdgeInsets card = EdgeInsets.all(lg);
  static const EdgeInsets listRow =
      EdgeInsets.symmetric(horizontal: lg, vertical: sm);

  static const SizedBox gapXs = SizedBox(width: xs, height: xs);
  static const SizedBox gapSm = SizedBox(width: sm, height: sm);
  static const SizedBox gapMd = SizedBox(width: md, height: md);
  static const SizedBox gapLg = SizedBox(width: lg, height: lg);
  static const SizedBox gapXl = SizedBox(width: xl, height: xl);
}
