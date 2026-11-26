import 'package:flutter/material.dart';

/// Fades and lifts its child in, staggered by [index]. Shows the child at
/// once when the system asks for reduced motion.
class AppEntrance extends StatelessWidget {
  const AppEntrance({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? 1 : 0, end: 1),
      duration:
          reduce ? Duration.zero : Duration(milliseconds: 320 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 16),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
