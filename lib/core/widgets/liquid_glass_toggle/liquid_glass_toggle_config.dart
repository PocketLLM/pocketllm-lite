import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Preset profiles for quick setup across PocketLLM Lite.
enum LiquidGlassTogglePreset {
  /// Balanced iOS-style liquid crystal feel.
  standard,

  /// Extra-soft diffused glow and gentle cushioned spring for calm settings pages.
  silky,

  /// Faster, tighter spring with crisp settle for high-frequency tool toggles.
  snappy,

  /// Amplified subsurface glow, caustic beam, and chromatic rim dispersion.
  vivid,

  /// Minimal glass bloom and restrained wobble for dense lists.
  subtle,
}

/// Controls the 4 coupled spring oscillators and drag/flick feel.
@immutable
class LiquidGlassPhysicsConfig {
  const LiquidGlassPhysicsConfig({
    this.stiffness = 340.0,
    this.damping = 21.0,
    this.wobbleGain = 1.0,
    this.wobbleStiffness = 560.0,
    this.wobbleDamping = 14.5,
    this.bloomOpenStiffness = 420.0,
    this.bloomOpenDamping = 24.0,
    this.bloomCloseStiffness = 210.0,
    this.bloomCloseDamping = 21.0,
    this.sloshStiffness = 220.0,
    this.sloshDamping = 13.0,
    this.tapBloomHoldSec = 0.23,
    this.dragBloomHoldSec = 0.10,
    this.flickVelocityThreshold = 2.0,
    this.maxRubberBand = 0.14,
    this.subSteps = 4,
  });

  final double stiffness;
  final double damping;
  final double wobbleGain;
  final double wobbleStiffness;
  final double wobbleDamping;
  final double bloomOpenStiffness;
  final double bloomOpenDamping;
  final double bloomCloseStiffness;
  final double bloomCloseDamping;
  final double sloshStiffness;
  final double sloshDamping;
  final double tapBloomHoldSec;
  final double dragBloomHoldSec;
  final double flickVelocityThreshold;
  final double maxRubberBand;
  final int subSteps;

  static const LiquidGlassPhysicsConfig standard = LiquidGlassPhysicsConfig();

  static const LiquidGlassPhysicsConfig silky = LiquidGlassPhysicsConfig(
    stiffness: 270.0,
    damping: 20.0,
    wobbleGain: 1.15,
    tapBloomHoldSec: 0.26,
  );

  static const LiquidGlassPhysicsConfig snappy = LiquidGlassPhysicsConfig(
    stiffness: 480.0,
    damping: 28.0,
    wobbleGain: 0.72,
    tapBloomHoldSec: 0.17,
  );

  static const LiquidGlassPhysicsConfig subtle = LiquidGlassPhysicsConfig(
    stiffness: 380.0,
    damping: 26.0,
    wobbleGain: 0.45,
    tapBloomHoldSec: 0.16,
  );

  LiquidGlassPhysicsConfig copyWith({
    double? stiffness,
    double? damping,
    double? wobbleGain,
    double? wobbleStiffness,
    double? wobbleDamping,
    double? bloomOpenStiffness,
    double? bloomOpenDamping,
    double? bloomCloseStiffness,
    double? bloomCloseDamping,
    double? sloshStiffness,
    double? sloshDamping,
    double? tapBloomHoldSec,
    double? dragBloomHoldSec,
    double? flickVelocityThreshold,
    double? maxRubberBand,
    int? subSteps,
  }) {
    return LiquidGlassPhysicsConfig(
      stiffness: stiffness ?? this.stiffness,
      damping: damping ?? this.damping,
      wobbleGain: wobbleGain ?? this.wobbleGain,
      wobbleStiffness: wobbleStiffness ?? this.wobbleStiffness,
      wobbleDamping: wobbleDamping ?? this.wobbleDamping,
      bloomOpenStiffness: bloomOpenStiffness ?? this.bloomOpenStiffness,
      bloomOpenDamping: bloomOpenDamping ?? this.bloomOpenDamping,
      bloomCloseStiffness: bloomCloseStiffness ?? this.bloomCloseStiffness,
      bloomCloseDamping: bloomCloseDamping ?? this.bloomCloseDamping,
      sloshStiffness: sloshStiffness ?? this.sloshStiffness,
      sloshDamping: sloshDamping ?? this.sloshDamping,
      tapBloomHoldSec: tapBloomHoldSec ?? this.tapBloomHoldSec,
      dragBloomHoldSec: dragBloomHoldSec ?? this.dragBloomHoldSec,
      flickVelocityThreshold:
          flickVelocityThreshold ?? this.flickVelocityThreshold,
      maxRubberBand: maxRubberBand ?? this.maxRubberBand,
      subSteps: subSteps ?? this.subSteps,
    );
  }
}

/// Controls glass transparency, diffused dome light, refraction, caustics, and glow.
@immutable
class LiquidGlassOpticsConfig {
  const LiquidGlassOpticsConfig({
    this.glowSoftness = 1.0,
    this.glowGain = 1.0,
    this.chromaIntensity = 0.65,
    this.lensMagnification = 1.16,
    this.backdropBlurSigma = 3.6,
    this.refractBlurSigma = 2.2,
    this.glassCoreOpacityDark = 0.02,
    this.glassCoreOpacityLight = 0.08,
    this.showTrackGlyphs = true,
    this.showFloorGlow = true,
    this.showCausticSpot = true,
    this.showLiquidWake = true,
    this.enableBackdropBlur = true,
    this.enablePointerLightTracking = true,
  });

  /// Multiplier for Gaussian diffusion on the top light dome & Fresnel rim (0.4..1.8).
  final double glowSoftness;

  /// Multiplier for floor glow, subsurface bounce, track bloom, and caustic spot (0.0..1.6).
  final double glowGain;

  /// Chromatic prism dispersion intensity along the droplet edge (0.0..1.0).
  final double chromaIntensity;

  /// Convex lens magnification applied to the track & glyphs inside the droplet (1.0..1.35).
  final double lensMagnification;

  /// Live backdrop blur sigma applied ONLY while the droplet is expanded (`glass > 0.01`).
  final double backdropBlurSigma;

  /// Soft optical blur applied to the refracted inner track inside the glass.
  final double refractBlurSigma;

  /// Residual frosted core opacity while fully bloomed in dark mode (near-0 = crystal clear).
  final double glassCoreOpacityDark;

  /// Residual frosted core opacity while fully bloomed in light mode.
  final double glassCoreOpacityLight;

  final bool showTrackGlyphs;
  final bool showFloorGlow;
  final bool showCausticSpot;
  final bool showLiquidWake;
  final bool enableBackdropBlur;
  final bool enablePointerLightTracking;

  static const LiquidGlassOpticsConfig standard = LiquidGlassOpticsConfig();

  static const LiquidGlassOpticsConfig silky = LiquidGlassOpticsConfig(
    glowSoftness: 1.35,
    glowGain: 1.05,
    chromaIntensity: 0.55,
    backdropBlurSigma: 4.5,
  );

  static const LiquidGlassOpticsConfig vivid = LiquidGlassOpticsConfig(
    glowSoftness: 1.15,
    glowGain: 1.38,
    chromaIntensity: 0.90,
    lensMagnification: 1.22,
  );

  static const LiquidGlassOpticsConfig subtle = LiquidGlassOpticsConfig(
    glowSoftness: 1.20,
    glowGain: 0.65,
    chromaIntensity: 0.35,
    showFloorGlow: false,
    showCausticSpot: false,
  );

  LiquidGlassOpticsConfig copyWith({
    double? glowSoftness,
    double? glowGain,
    double? chromaIntensity,
    double? lensMagnification,
    double? backdropBlurSigma,
    double? refractBlurSigma,
    double? glassCoreOpacityDark,
    double? glassCoreOpacityLight,
    bool? showTrackGlyphs,
    bool? showFloorGlow,
    bool? showCausticSpot,
    bool? showLiquidWake,
    bool? enableBackdropBlur,
    bool? enablePointerLightTracking,
  }) {
    return LiquidGlassOpticsConfig(
      glowSoftness: glowSoftness ?? this.glowSoftness,
      glowGain: glowGain ?? this.glowGain,
      chromaIntensity: chromaIntensity ?? this.chromaIntensity,
      lensMagnification: lensMagnification ?? this.lensMagnification,
      backdropBlurSigma: backdropBlurSigma ?? this.backdropBlurSigma,
      refractBlurSigma: refractBlurSigma ?? this.refractBlurSigma,
      glassCoreOpacityDark: glassCoreOpacityDark ?? this.glassCoreOpacityDark,
      glassCoreOpacityLight:
          glassCoreOpacityLight ?? this.glassCoreOpacityLight,
      showTrackGlyphs: showTrackGlyphs ?? this.showTrackGlyphs,
      showFloorGlow: showFloorGlow ?? this.showFloorGlow,
      showCausticSpot: showCausticSpot ?? this.showCausticSpot,
      showLiquidWake: showLiquidWake ?? this.showLiquidWake,
      enableBackdropBlur: enableBackdropBlur ?? this.enableBackdropBlur,
      enablePointerLightTracking:
          enablePointerLightTracking ?? this.enablePointerLightTracking,
    );
  }
}

/// Visual sizing, colors, and overhang geometry for [LiquidGlassToggle].
@immutable
class LiquidGlassToggleStyle {
  const LiquidGlassToggleStyle({
    this.width = 64.0,
    this.height = 38.0,
    this.activeColor,
    this.inactiveTrackColor,
    this.thumbColor = Colors.white,
    this.glyphOnColor = Colors.white,
    this.glyphOffColor,
    this.bloomExtraWidth = 8.4,
    this.bloomExtraHeight = 10.6,
    this.disabledOpacity = 0.42,
  });

  /// Outer bounding width (includes horizontal breathing room for the expanded lens).
  final double width;

  /// Outer bounding height (includes vertical overhang room for the expanded lens).
  final double height;

  final Color? activeColor;
  final Color? inactiveTrackColor;
  final Color thumbColor;
  final Color glyphOnColor;
  final Color? glyphOffColor;

  /// Additional horizontal expansion when the droplet blooms into glass.
  final double bloomExtraWidth;

  /// Additional vertical expansion past the track edges when the droplet blooms.
  final double bloomExtraHeight;

  final double disabledOpacity;

  static const LiquidGlassToggleStyle standard = LiquidGlassToggleStyle();

  static const LiquidGlassToggleStyle compact = LiquidGlassToggleStyle(
    width: 54.0,
    height: 32.0,
    bloomExtraWidth: 6.8,
    bloomExtraHeight: 8.6,
  );

  static const LiquidGlassToggleStyle large = LiquidGlassToggleStyle(
    width: 76.0,
    height: 44.0,
    bloomExtraWidth: 10.0,
    bloomExtraHeight: 12.4,
  );

  LiquidGlassToggleStyle copyWith({
    double? width,
    double? height,
    Color? activeColor,
    Color? inactiveTrackColor,
    Color? thumbColor,
    Color? glyphOnColor,
    Color? glyphOffColor,
    double? bloomExtraWidth,
    double? bloomExtraHeight,
    double? disabledOpacity,
  }) {
    return LiquidGlassToggleStyle(
      width: width ?? this.width,
      height: height ?? this.height,
      activeColor: activeColor ?? this.activeColor,
      inactiveTrackColor: inactiveTrackColor ?? this.inactiveTrackColor,
      thumbColor: thumbColor ?? this.thumbColor,
      glyphOnColor: glyphOnColor ?? this.glyphOnColor,
      glyphOffColor: glyphOffColor ?? this.glyphOffColor,
      bloomExtraWidth: bloomExtraWidth ?? this.bloomExtraWidth,
      bloomExtraHeight: bloomExtraHeight ?? this.bloomExtraHeight,
      disabledOpacity: disabledOpacity ?? this.disabledOpacity,
    );
  }
}

/// App-wide `ThemeExtension` so every [LiquidGlassToggle] inherits consistent
/// physics, optics, and style defaults from `ThemeData.extensions`.
@immutable
class LiquidGlassToggleTheme extends ThemeExtension<LiquidGlassToggleTheme> {
  const LiquidGlassToggleTheme({
    this.physics = LiquidGlassPhysicsConfig.standard,
    this.optics = LiquidGlassOpticsConfig.standard,
    this.style = LiquidGlassToggleStyle.standard,
    this.enableHaptics = true,
  });

  final LiquidGlassPhysicsConfig physics;
  final LiquidGlassOpticsConfig optics;
  final LiquidGlassToggleStyle style;
  final bool enableHaptics;

  factory LiquidGlassToggleTheme.fromPreset(
    LiquidGlassTogglePreset preset, {
    Color? activeColor,
    LiquidGlassToggleStyle? style,
    bool enableHaptics = true,
  }) {
    final baseStyle = (style ?? LiquidGlassToggleStyle.standard).copyWith(
      activeColor: activeColor,
    );
    switch (preset) {
      case LiquidGlassTogglePreset.standard:
        return LiquidGlassToggleTheme(
          physics: LiquidGlassPhysicsConfig.standard,
          optics: LiquidGlassOpticsConfig.standard,
          style: baseStyle,
          enableHaptics: enableHaptics,
        );
      case LiquidGlassTogglePreset.silky:
        return LiquidGlassToggleTheme(
          physics: LiquidGlassPhysicsConfig.silky,
          optics: LiquidGlassOpticsConfig.silky,
          style: baseStyle,
          enableHaptics: enableHaptics,
        );
      case LiquidGlassTogglePreset.snappy:
        return LiquidGlassToggleTheme(
          physics: LiquidGlassPhysicsConfig.snappy,
          optics: LiquidGlassOpticsConfig.standard,
          style: baseStyle,
          enableHaptics: enableHaptics,
        );
      case LiquidGlassTogglePreset.vivid:
        return LiquidGlassToggleTheme(
          physics: LiquidGlassPhysicsConfig.standard,
          optics: LiquidGlassOpticsConfig.vivid,
          style: baseStyle,
          enableHaptics: enableHaptics,
        );
      case LiquidGlassTogglePreset.subtle:
        return LiquidGlassToggleTheme(
          physics: LiquidGlassPhysicsConfig.subtle,
          optics: LiquidGlassOpticsConfig.subtle,
          style: baseStyle,
          enableHaptics: enableHaptics,
        );
    }
  }

  @override
  LiquidGlassToggleTheme copyWith({
    LiquidGlassPhysicsConfig? physics,
    LiquidGlassOpticsConfig? optics,
    LiquidGlassToggleStyle? style,
    bool? enableHaptics,
  }) {
    return LiquidGlassToggleTheme(
      physics: physics ?? this.physics,
      optics: optics ?? this.optics,
      style: style ?? this.style,
      enableHaptics: enableHaptics ?? this.enableHaptics,
    );
  }

  @override
  LiquidGlassToggleTheme lerp(
    covariant ThemeExtension<LiquidGlassToggleTheme>? other,
    double t,
  ) {
    if (other is! LiquidGlassToggleTheme) return this;
    return LiquidGlassToggleTheme(
      physics: t < 0.5 ? physics : other.physics,
      optics: optics.copyWith(
        glowSoftness: ui.lerpDouble(
          optics.glowSoftness,
          other.optics.glowSoftness,
          t,
        ),
        glowGain: ui.lerpDouble(optics.glowGain, other.optics.glowGain, t),
        chromaIntensity: ui.lerpDouble(
          optics.chromaIntensity,
          other.optics.chromaIntensity,
          t,
        ),
      ),
      style: style.copyWith(
        width: ui.lerpDouble(style.width, other.style.width, t),
        height: ui.lerpDouble(style.height, other.style.height, t),
        activeColor: Color.lerp(style.activeColor, other.style.activeColor, t),
        inactiveTrackColor: Color.lerp(
          style.inactiveTrackColor,
          other.style.inactiveTrackColor,
          t,
        ),
        thumbColor: Color.lerp(style.thumbColor, other.style.thumbColor, t),
      ),
      enableHaptics: t < 0.5 ? enableHaptics : other.enableHaptics,
    );
  }
}
