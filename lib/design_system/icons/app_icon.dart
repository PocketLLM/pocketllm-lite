import 'package:flutter/material.dart';

import '../../core/widgets/pulso/pulso_icon.dart';
import 'app_icon_spec.dart';

/// Whether icons that have a motion play it.
enum AppIconStyle {
  /// Icons with a PulsoIcon animate on hover and press.
  animated,

  /// Plain Material icons everywhere. Cheapest, and the choice for people who
  /// find motion distracting.
  classic,
}

/// App-wide icon style. A plain notifier (no provider) so icons work in any
/// widget tree, including tests. Settings sets it; `AppIcon` listens.
class AppIconStyleSetting {
  AppIconStyleSetting._();

  static final ValueNotifier<AppIconStyle> notifier =
      ValueNotifier(AppIconStyle.animated);

  static AppIconStyle get value => notifier.value;
  static set value(AppIconStyle style) => notifier.value = style;
}

/// The one widget the app uses to draw an icon.
///
/// It takes an [AppIconSpec] (see `AppIcons`) and draws either the animated
/// PulsoIcon or the Material icon, depending on [AppIconStyleSetting] and the
/// system reduced-motion setting. Size and colour follow the surrounding
/// `IconTheme` unless given.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.spec, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.pulsoController,
    this.playOnAppear = false,
    this.loop = false,
  });

  final AppIconSpec spec;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  /// Lets a parent play the animation (for example on tap).
  final PulsoIconController? pulsoController;
  final bool playOnAppear;
  final bool loop;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppIconStyle>(
      valueListenable: AppIconStyleSetting.notifier,
      builder: (context, style, _) {
        final key = spec.pulso;
        if (style == AppIconStyle.animated &&
            key != null &&
            PulsoIcon.exists(key)) {
          return PulsoIcon(
            key,
            size: size,
            color: color,
            semanticLabel: semanticLabel,
            controller: pulsoController,
            playOnAppear: playOnAppear,
            loop: loop,
          );
        }
        return Icon(
          spec.material,
          size: size,
          color: color,
          semanticLabel: semanticLabel,
        );
      },
    );
  }
}
