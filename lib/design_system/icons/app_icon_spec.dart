import 'package:flutter/widgets.dart';

/// One icon the app can draw: always a Material icon, optionally with an
/// animated PulsoIcon key. See `AppIcons` for the list.
@immutable
class AppIconSpec {
  const AppIconSpec(this.material, {this.pulso});

  /// Always available. Used when animated icons are off or [pulso] is null.
  final IconData material;

  /// Key into the bundled PulsoIcon set (`PulsoIcons.send`), or null.
  final String? pulso;
}
