import 'package:flutter/material.dart';

/// Text styles that are not part of the Material text theme.
abstract final class AppTypography {
  /// The serif face used for greetings and other warm, human headlines. It is
  /// the phone's own serif font, so nothing is downloaded or bundled.
  static const String serifFamily = 'serif';

  /// A large, light serif line such as "Good morning".
  static TextStyle greeting(ThemeData theme) =>
      theme.textTheme.headlineMedium!.copyWith(
        fontFamily: serifFamily,
        fontWeight: FontWeight.w400,
        fontSize: 28,
        height: 1.25,
        letterSpacing: -0.3,
      );
}
