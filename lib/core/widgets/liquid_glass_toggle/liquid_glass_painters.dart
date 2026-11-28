import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import 'liquid_glass_physics_engine.dart';
import 'liquid_glass_toggle_config.dart';

/// Shared geometry snapshot computed once per frame for track + droplet alignment.
@immutable
class LiquidGlassFrameGeometry {
  const LiquidGlassFrameGeometry({
    required this.outerSize,
    required this.trackRect,
    required this.thumbRect,
    required this.thumbCenter,
    required this.skewRad,
    required this.clampedPos,
    required this.glass,
    required this.glassNorm,
    required this.speedNorm,
    required this.trackColor,
    required this.activeColor,
    required this.scaleFactor,
  });

  final Size outerSize;
  final Rect trackRect;
  final Rect thumbRect;
  final Offset thumbCenter;
  final double skewRad;
  final double clampedPos;
  final double glass;
  final double glassNorm;
  final double speedNorm;
  final Color trackColor;
  final Color activeColor;
  final double scaleFactor;

  static LiquidGlassFrameGeometry compute({
    required LiquidGlassPhysicsEngine engine,
    required LiquidGlassToggleStyle style,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    final w = style.width;
    final h = style.height;
    final scaleFactor = h / 38.0;

    final trackW = w - 6.0 * scaleFactor;
    final trackH = h - 8.0 * scaleFactor;
    final trackLeft = (w - trackW) * 0.5;
    final trackTop = (h - trackH) * 0.5;
    final trackRect = Rect.fromLTWH(trackLeft, trackTop, trackW, trackH);

    final restW = math.max(trackH - 4.0 * scaleFactor, trackW * 0.56);
    final restH = trackH - 6.0 * scaleFactor;
    final minCX = trackLeft + 3.0 * scaleFactor + restW * 0.5;
    final maxCX = trackLeft + trackW - 3.0 * scaleFactor - restW * 0.5;
    final travel = math.max(1.0, maxCX - minCX);

    final clampedPos = engine.pos.clamp(0.0, 1.0);
    final g = engine.glass.clamp(0.0, 1.18);
    final gNorm = g.clamp(0.0, 1.0);

    final curVel = engine.activeVelocity;
    final speedNorm = (curVel.abs() / 6.2).clamp(0.0, 1.0);

    // Volume-preserving liquid jelly deformation (stretch X compresses Y proportionally)
    final deformX = 1.0 + engine.wobble * 0.72 + speedNorm * 0.13;
    final deformY = 1.0 / math.max(0.84, deformX);

    final baseW = restW + style.bloomExtraWidth * g;
    final baseH = restH + style.bloomExtraHeight * g;
    final lw = baseW * deformX;
    final lh = baseH * deformY;

    final rawCX = minCX + engine.pos * travel;
    final cx = rawCX.clamp(lw * 0.5 + 0.5, w - lw * 0.5 - 0.5);
    final cy = h * 0.5;

    final thumbRect =
        Rect.fromCenter(center: Offset(cx, cy), width: lw, height: lh);
    final skewDeg = ((-curVel * 0.85 + engine.slosh * 2.2).clamp(-5.5, 5.5)) *
        (0.25 + 0.75 * gNorm);

    return LiquidGlassFrameGeometry(
      outerSize: Size(w, h),
      trackRect: trackRect,
      thumbRect: thumbRect,
      thumbCenter: Offset(cx, cy),
      skewRad: skewDeg * math.pi / 180.0,
      clampedPos: clampedPos,
      glass: g,
      glassNorm: gNorm,
      speedNorm: speedNorm,
      trackColor: Color.lerp(inactiveColor, activeColor, clampedPos)!,
      activeColor: activeColor,
      scaleFactor: scaleFactor,
    );
  }
}

/// Shared track drawing routine used both for the real background track AND the
/// magnified/refracted optical clone inside the liquid glass lens.
void paintLiquidTrack({
  required Canvas canvas,
  required Rect trackRect,
  required LiquidGlassFrameGeometry geo,
  required LiquidGlassPhysicsEngine engine,
  required LiquidGlassOpticsConfig optics,
  required LiquidGlassToggleStyle style,
  required bool isDark,
  required bool isRefractedCopy,
}) {
  final rrect = RRect.fromRectAndRadius(
    trackRect,
    Radius.circular(trackRect.height * 0.5),
  );

  // 1. Vertical depth gradient
  final topCol =
      Color.lerp(geo.trackColor, Colors.black, isDark ? 0.20 : 0.08)!;
  final botCol =
      Color.lerp(geo.trackColor, Colors.white, isDark ? 0.10 : 0.16)!;
  final fillPaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [topCol, geo.trackColor, botCol],
      stops: const [0.0, 0.52, 1.0],
    ).createShader(trackRect);
  canvas.drawRRect(rrect, fillPaint);

  // 2. Traveling luminous core directly underneath the droplet
  if ((geo.clampedPos > 0.01 || geo.glassNorm > 0.02) &&
      optics.glowGain > 0.01) {
    final brightCol = Color.lerp(geo.activeColor, Colors.white, 0.56)!;
    final alignX = -0.68 + geo.clampedPos * 1.36;
    final boost = ((0.24 + 0.28 * geo.glassNorm) *
            (0.35 + 0.65 * geo.clampedPos) *
            optics.glowGain)
        .clamp(0.0, 0.70);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(alignX, 0.0),
        radius: 0.90,
        colors: [
          brightCol.withValues(alpha: boost),
          brightCol.withValues(alpha: 0.0),
        ],
      ).createShader(trackRect);
    canvas.drawRRect(rrect, glowPaint);
  }

  // 3. Trailing liquid wake during rapid sweeps
  if (optics.showLiquidWake &&
      engine.wakeEnergy > 0.015 &&
      optics.glowGain > 0.01) {
    final brightCol = Color.lerp(geo.activeColor, Colors.white, 0.56)!;
    final wakeAlignX = -0.68 + engine.wakeX.clamp(0.0, 1.0) * 1.36;
    final wakeAlpha =
        (engine.wakeEnergy * 0.48 * optics.glowGain).clamp(0.0, 0.65);
    final wakePaint = Paint()
      ..blendMode = BlendMode.screen
      ..shader = RadialGradient(
        center: Alignment(wakeAlignX, 0.0),
        radius: 0.72,
        colors: [
          brightCol.withValues(alpha: wakeAlpha),
          brightCol.withValues(alpha: 0.0),
        ],
      ).createShader(trackRect);
    canvas.drawRRect(rrect, wakePaint);
  }

  // 4. Subtle "|" (ON) and "O" (OFF) glyphs that bend & magnify through the glass
  if (optics.showTrackGlyphs) {
    final onAlpha = (geo.clampedPos * 0.85).clamp(0.0, 0.85);
    if (onAlpha > 0.02) {
      final x = trackRect.left + trackRect.height * 0.42;
      final onPaint = Paint()
        ..color = style.glyphOnColor.withValues(alpha: onAlpha)
        ..strokeWidth = (1.8 * geo.scaleFactor).clamp(1.4, 3.6)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(x, trackRect.top + trackRect.height * 0.32),
        Offset(x, trackRect.top + trackRect.height * 0.68),
        onPaint,
      );
    }

    final offAlpha =
        ((1.0 - geo.clampedPos) * (isDark ? 0.36 : 0.32)).clamp(0.0, 0.42);
    if (offAlpha > 0.02) {
      final baseOff =
          style.glyphOffColor ?? (isDark ? Colors.white : Colors.black);
      final offPaint = Paint()
        ..color = baseOff.withValues(alpha: offAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.65 * geo.scaleFactor).clamp(1.3, 3.2);
      canvas.drawCircle(
        Offset(trackRect.right - trackRect.height * 0.42, trackRect.center.dy),
        trackRect.height * 0.155,
        offPaint,
      );
    }
  }

  // 5. Recessed hairline border (omitted on refracted copy to prevent top cut seams)
  if (!isRefractedCopy) {
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = (isDark ? Colors.white : Colors.black).withValues(
        alpha: isDark ? 0.09 : 0.06,
      );
    canvas.drawRRect(rrect.deflate(0.45), borderPaint);
  }
}

/// Paints the ambient floor glow, recessed track, and colored caustic shadow spot.
class LiquidGlassBackdropPainter extends CustomPainter {
  const LiquidGlassBackdropPainter({
    required this.geo,
    required this.engine,
    required this.optics,
    required this.style,
    required this.isDark,
  });

  final LiquidGlassFrameGeometry geo;
  final LiquidGlassPhysicsEngine engine;
  final LiquidGlassOpticsConfig optics;
  final LiquidGlassToggleStyle style;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Soft ambient floor glow pool radiating beneath the active track
    if (optics.showFloorGlow &&
        optics.glowGain > 0.01 &&
        geo.clampedPos > 0.02) {
      final floorAlpha = ((geo.clampedPos * (isDark ? 0.30 : 0.18) +
                  geo.glassNorm * geo.clampedPos * 0.20) *
              optics.glowGain)
          .clamp(0.0, 0.65);
      if (floorAlpha > 0.01) {
        final glowRect = geo.trackRect.inflate(5.0 * geo.scaleFactor).shift(
              Offset(0, 2.0 * geo.scaleFactor),
            );
        final floorPaint = Paint()
          ..color = geo.activeColor.withValues(alpha: floorAlpha)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            9.0 * geo.scaleFactor * optics.glowSoftness,
          );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            glowRect,
            Radius.circular(glowRect.height * 0.5),
          ),
          floorPaint,
        );
      }
    }

    // 2. Real base track
    paintLiquidTrack(
      canvas: canvas,
      trackRect: geo.trackRect,
      geo: geo,
      engine: engine,
      optics: optics,
      style: style,
      isDark: isDark,
      isRefractedCopy: false,
    );

    // 3. Focused colored caustic beam concentrated inside the glass droplet's shadow
    if (optics.showCausticSpot &&
        geo.glassNorm > 0.02 &&
        optics.glowGain > 0.01) {
      final causticAlpha =
          (geo.glassNorm * (0.24 + 0.46 * geo.clampedPos) * optics.glowGain)
              .clamp(0.0, 0.80);
      if (causticAlpha > 0.01) {
        final cW = geo.thumbRect.width * 0.64;
        final cH = geo.thumbRect.height * 0.36;
        final cCenter = Offset(
          geo.thumbCenter.dx + engine.slosh * 3.8 * geo.scaleFactor,
          geo.thumbCenter.dy + geo.thumbRect.height * 0.42,
        );
        final cRect = Rect.fromCenter(center: cCenter, width: cW, height: cH);
        final causticCol = Color.lerp(geo.activeColor, Colors.white, 0.46)!;
        final cPaint = Paint()
          ..blendMode = BlendMode.screen
          ..color = causticCol.withValues(alpha: causticAlpha)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            3.8 * geo.scaleFactor * optics.glowSoftness,
          );
        canvas.drawOval(cRect, cPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant LiquidGlassBackdropPainter old) => true;
}

/// Paints the physical liquid glass droplet:
/// - Magnified convex refraction clone of the underlying track & glyphs
/// - Crystal-clear dissolving core (no muddy grey interior)
/// - Subsurface colored bounce light in the lower meniscus
/// - Wide, heavily diffused radial light dome (no hard top bar!)
/// - Feathered inner Fresnel halo & softly blurred chromatic prism rim
class LiquidGlassDropletPainter extends CustomPainter {
  const LiquidGlassDropletPainter({
    required this.geo,
    required this.engine,
    required this.optics,
    required this.style,
    required this.isDark,
  });

  final LiquidGlassFrameGeometry geo;
  final LiquidGlassPhysicsEngine engine;
  final LiquidGlassOpticsConfig optics;
  final LiquidGlassToggleStyle style;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.height * 0.5);
    final rrect = RRect.fromRectAndRadius(rect, radius);
    final g = geo.glassNorm;
    final softness = optics.glowSoftness.clamp(0.35, 2.0);
    final sf = geo.scaleFactor;

    // 1. Convex Optical Refraction of the Track & Glyphs (active only when bloomed)
    if (g > 0.01 && optics.lensMagnification > 1.005) {
      final refractBlur =
          (optics.refractBlurSigma * g * softness).clamp(0.0, 12.0);
      final layerPaint = Paint()
        ..color = Colors.white.withValues(alpha: (g * 1.12).clamp(0.0, 1.0));
      if (refractBlur > 0.15) {
        layerPaint.imageFilter = ui.ImageFilter.blur(
          sigmaX: refractBlur,
          sigmaY: refractBlur,
        );
      }

      canvas.saveLayer(rect, layerPaint);
      // Align track coordinates into the droplet's local frame, then magnify around lens center
      final magX =
          1.0 + (optics.lensMagnification - 1.0) * g + geo.speedNorm * 0.04;
      final magY =
          1.0 + (optics.lensMagnification - 1.0) * g - geo.speedNorm * 0.02;
      final localTrackOffset = geo.trackRect.topLeft - geo.thumbRect.topLeft;
      final localTrackRect = localTrackOffset & geo.trackRect.size;

      canvas.translate(size.width * 0.5, size.height * 0.5);
      canvas.scale(magX, magY);
      canvas.translate(-size.width * 0.5, -size.height * 0.5);

      paintLiquidTrack(
        canvas: canvas,
        trackRect: localTrackRect,
        geo: geo,
        engine: engine,
        optics: optics,
        style: style,
        isDark: isDark,
        isRefractedCopy: true,
      );
      canvas.restore();
    }

    // 2. Frosted Solid Core at Rest -> Dissolves Crystal Clear When Active (Zero Grey Haze)
    final minCore =
        isDark ? optics.glassCoreOpacityDark : optics.glassCoreOpacityLight;
    final solidAlpha = ui.lerpDouble(1.0, minCore, g)!.clamp(0.0, 1.0);
    if (solidAlpha > 0.005) {
      final base = style.thumbColor;
      final bodyPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            base.withValues(alpha: solidAlpha),
            Color.lerp(base, const Color(0xFFEBEFF7), 0.7)!
                .withValues(alpha: solidAlpha),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, bodyPaint);
    }

    if (g > 0.01) {
      // Dynamic light center driven by pointer + position + internal liquid slosh
      final lightAlignX = ((engine.smoothLightX - 0.5) * 0.70 +
              (geo.clampedPos - 0.5) * 0.28 -
              engine.slosh * 0.34)
          .clamp(-0.62, 0.62);

      // 3. Subsurface Colored Bounce Light (reflects active track glow into lower meniscus)
      if (optics.glowGain > 0.01) {
        final subAlpha = (g * (0.16 + 0.48 * geo.clampedPos) * optics.glowGain)
            .clamp(0.0, 0.78);
        if (subAlpha > 0.01) {
          final bounceCol = Color.lerp(geo.activeColor, Colors.white, 0.36)!;
          final subRect = Rect.fromCenter(
            center: Offset(
              size.width * (0.5 + engine.slosh * 0.18),
              size.height * 0.94,
            ),
            width: size.width * 0.90,
            height: size.height * 0.62,
          );
          final subPaint = Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(
              colors: [
                bounceCol.withValues(alpha: subAlpha),
                bounceCol.withValues(alpha: subAlpha * 0.28),
                bounceCol.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.50, 1.0],
            ).createShader(subRect)
            ..maskFilter =
                MaskFilter.blur(BlurStyle.normal, 4.2 * sf * softness);
          canvas.drawOval(subRect, subPaint);
        }
      }

      // 4. Heavily Diffused Distributed Top & Bottom Light Dome (Zero Hard Highlight Bar!)
      final domeBlur = (6.8 * sf * softness).clamp(1.2, 24.0);
      final topDomeRect = Rect.fromCenter(
        center:
            Offset(size.width * (0.5 + lightAlignX * 0.36), size.height * 0.14),
        width: size.width * 0.86,
        height: size.height * 0.52,
      );
      final topDomePaint = Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.50 : 0.62) * g),
            Colors.white.withValues(alpha: (isDark ? 0.20 : 0.28) * g),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(topDomeRect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, domeBlur);
      canvas.drawOval(topDomeRect, topDomePaint);

      final botDomeRect = Rect.fromCenter(
        center:
            Offset(size.width * (0.5 - lightAlignX * 0.32), size.height * 0.92),
        width: size.width * 0.74,
        height: size.height * 0.40,
      );
      final botDomePaint = Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.24 : 0.34) * g),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(botDomeRect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, domeBlur * 0.85);
      canvas.drawOval(botDomeRect, botDomePaint);

      // 5. Broad Ambient Spherical Sheen (wraps smoothly across full curvature)
      final sheenPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment(lightAlignX, -0.85),
          radius: 1.15,
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.14 : 0.30) * g),
            Colors.white.withValues(alpha: (isDark ? 0.03 : 0.07) * g),
            Colors.transparent,
            Colors.white.withValues(alpha: (isDark ? 0.09 : 0.16) * g),
          ],
          stops: const [0.0, 0.44, 0.76, 1.0],
        ).createShader(rect);
      canvas.drawRRect(rrect, sheenPaint);

      // 6. Feathered Inner Fresnel Edge Halo (soft thick-glass feel without a drawn line)
      final fresnelPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (3.4 * sf * softness).clamp(1.6, 8.0)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: (isDark ? 0.34 : 0.50) * g),
            Colors.white.withValues(alpha: 0.06 * g),
            Colors.white.withValues(alpha: (isDark ? 0.22 : 0.34) * g),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(rect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.4 * sf * softness);
      canvas.drawRRect(rrect.deflate(0.8), fresnelPaint);

      // 7. Softly Blurred Chromatic Prism Dispersion Rim
      if (optics.chromaIntensity > 0.01) {
        final cInt = g * optics.chromaIntensity;
        final prismRot = (geo.clampedPos * 1.9 + engine.slosh * 0.78 - 0.55);
        final chromaPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1.6 * sf).clamp(1.2, 3.0)
          ..shader = SweepGradient(
            transform: GradientRotation(prismRot),
            colors: [
              const Color(0xFF38BDF8).withValues(alpha: 0.72 * cInt),
              Colors.white.withValues(alpha: 0.78 * cInt),
              const Color(0xFFC084FC).withValues(alpha: 0.68 * cInt),
              const Color(0xFFFB923C).withValues(alpha: 0.32 * cInt),
              Colors.white.withValues(alpha: 0.16 * cInt),
              const Color(0xFF38BDF8).withValues(alpha: 0.72 * cInt),
            ],
          ).createShader(rect)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 0.65 * sf);
        canvas.drawRRect(rrect.deflate(0.85), chromaPaint);
      }
    }

    // 8. Delicate Optical Glass Lip (crisp at rest, softly luminous when bloomed)
    final lipPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ui.lerpDouble(0.75, 1.05, g)!
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: ui.lerpDouble(0.80, 0.66, g)!),
          Colors.white.withValues(alpha: ui.lerpDouble(0.18, 0.10, g)!),
          Colors.white.withValues(alpha: ui.lerpDouble(0.38, 0.36, g)!),
        ],
        stops: const [0.0, 0.54, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.55), lipPaint);
  }

  @override
  bool shouldRepaint(covariant LiquidGlassDropletPainter old) => true;
}
