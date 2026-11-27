import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Expressive shapes used for avatars, empty states and icon backdrops.
///
/// These are drawn here rather than taken from a package: the shapes package
/// the app used before is GPL-3.0, which cannot be combined with this app's
/// MIT licence. Change a shape here and every use follows.
enum AppShape { circle, gem, flower, softBurst, cookie }

/// The outline of [shape] fitted inside [size].
Path appShapePath(AppShape shape, Size size) {
  final center = Offset(size.width / 2, size.height / 2);
  final radius = math.min(size.width, size.height) / 2;
  switch (shape) {
    case AppShape.circle:
      return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    case AppShape.softBurst:
      // A circle with twelve gentle scallops.
      return _radial(center, radius, 360,
          (angle) => 1 + 0.045 * math.cos(12 * angle) - 0.045);
    case AppShape.flower:
      // Five rounded petals.
      return _radial(
          center, radius, 360, (angle) => 0.80 + 0.20 * math.cos(5 * angle));
    case AppShape.cookie:
      // A six-lobed rounded cookie.
      return _radial(
          center, radius, 360, (angle) => 0.88 + 0.12 * math.cos(6 * angle));
    case AppShape.gem:
      return _roundedPolygon(center, radius, 6, rotation: -math.pi / 2);
  }
}

Path _radial(
  Offset center,
  double radius,
  int steps,
  double Function(double angle) scale,
) {
  final path = Path();
  for (var i = 0; i <= steps; i++) {
    final angle = i / steps * 2 * math.pi;
    final r = radius * scale(angle);
    final point = Offset(
      center.dx + r * math.cos(angle),
      center.dy + r * math.sin(angle),
    );
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

/// A polygon with softly rounded corners.
Path _roundedPolygon(
  Offset center,
  double radius,
  int sides, {
  double rotation = 0,
  double rounding = 0.22,
}) {
  final corners = [
    for (var i = 0; i < sides; i++)
      Offset(
        center.dx + radius * math.cos(rotation + i * 2 * math.pi / sides),
        center.dy + radius * math.sin(rotation + i * 2 * math.pi / sides),
      ),
  ];
  final path = Path();
  for (var i = 0; i < sides; i++) {
    final previous = corners[(i - 1 + sides) % sides];
    final current = corners[i];
    final next = corners[(i + 1) % sides];
    final start = Offset.lerp(current, previous, rounding)!;
    final end = Offset.lerp(current, next, rounding)!;
    if (i == 0) {
      path.moveTo(start.dx, start.dy);
    } else {
      path.lineTo(start.dx, start.dy);
    }
    path.quadraticBezierTo(current.dx, current.dy, end.dx, end.dy);
  }
  return path..close();
}

class _AppShapeClipper extends CustomClipper<Path> {
  const _AppShapeClipper(this.shape);

  final AppShape shape;

  @override
  Path getClip(Size size) => appShapePath(shape, size);

  @override
  bool shouldReclip(_AppShapeClipper oldClipper) => oldClipper.shape != shape;
}

/// A coloured box in an expressive shape, with optional content.
class AppShapeContainer extends StatelessWidget {
  const AppShapeContainer(
    this.shape, {
    super.key,
    this.width,
    this.height,
    this.color,
    this.child,
  });

  final AppShape shape;
  final double? width;
  final double? height;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipPath(
        clipper: _AppShapeClipper(shape),
        child: ColoredBox(
          color: color ?? Theme.of(context).colorScheme.primaryContainer,
          child: Center(child: child),
        ),
      ),
    );
  }
}
