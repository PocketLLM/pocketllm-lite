import 'package:flutter/material.dart';

/// Semantic jacket colors for real-time in-chat connector & tool cards.
enum PocketToolJacketTone {
  contactsSky, // Contacts search / top-5 disambiguation
  calendarCobalt, // Calendar date & event scheduling
  tasksYellow, // Agent / subagent live task plans
  clockOrange, // Clock alarms & timer scrubbers
  ragEmerald, // Local RAG / file / notes retrieval
  neutralInk, // General / custom MCP tools
}

@immutable
class PocketJacketPalette {
  const PocketJacketPalette({
    required this.jacketColor,
    required this.onJacketColor,
    required this.shadowColor,
  });

  final Color jacketColor;
  final Color onJacketColor;
  final Color shadowColor;
}

/// Core PocketLLM Lite Design System tokens supporting Dark & Light parity.
@immutable
class PocketDesignTokens extends ThemeExtension<PocketDesignTokens> {
  const PocketDesignTokens({
    required this.isDark,
    required this.canvasBg,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.hairline,
    required this.hairlineStrong,
    required this.hoverTint,
    required this.fieldBg,
    required this.fieldFocusBg,
    required this.textStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.ctaBg,
    required this.ctaFg,
    required this.ctaSecondaryBg,
    required this.ctaSecondaryFg,
    required this.signalOrange,
    required this.accent,
    required this.toolInnerBg,
    required this.modalScrim,
    required this.modalBg,
    required this.modalBorder,
    required this.iconCircleBg,
    required this.scrubberTickIdle,
    required this.scrubberTickLit,
    required this.sliderTrack,
    required this.sliderFill,
    required this.dotIdle,
    required this.segmentedTrackBg,
    required this.segmentedPillTop,
    required this.segmentedPillBottom,
    required this.segmentedPillBorder,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final bool isDark;
  final Color canvasBg;
  final Color surface1;
  final Color surface2;
  final Color surface3;
  final Color hairline;
  final Color hairlineStrong;
  final Color hoverTint;
  final Color fieldBg;
  final Color fieldFocusBg;

  final Color textStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// High-contrast monochrome primary CTA (disciplined, non-neon look).
  final Color ctaBg;
  final Color ctaFg;
  final Color ctaSecondaryBg;
  final Color ctaSecondaryFg;

  /// Hardware signal orange (`#FF4D1A`) for scrubber needle & odometer pill.
  final Color signalOrange;

  /// User-configurable accent color (used cleanly for focus underlines & highlights).
  final Color accent;

  /// Crisp neutral inner surface inside color-jacketed tool cards.
  final Color toolInnerBg;

  final Color modalScrim;
  final Color modalBg;
  final Color modalBorder;
  final Color iconCircleBg;

  final Color scrubberTickIdle;
  final Color scrubberTickLit;
  final Color sliderTrack;
  final Color sliderFill;
  final Color dotIdle;

  final Color segmentedTrackBg;
  final Color segmentedPillTop;
  final Color segmentedPillBottom;
  final Color segmentedPillBorder;

  final Color success;
  final Color warning;
  final Color danger;

  factory PocketDesignTokens.dark({Color accent = const Color(0xFF7C6BFF)}) {
    return PocketDesignTokens(
      isDark: true,
      canvasBg: const Color(0xFF0C0C0E),
      surface1: const Color(0xFF141417),
      surface2: const Color(0xFF1C1C21),
      surface3: const Color(0xFF25252C),
      hairline: const Color(0x14FFFFFF),
      hairlineStrong: const Color(0x29FFFFFF),
      hoverTint: const Color(0x0DFFFFFF),
      fieldBg: const Color(0x0AFFFFFF),
      fieldFocusBg: const Color(0x12FFFFFF),
      textStrong: const Color(0xFFF5F5F7),
      textPrimary: const Color(0xFFD8D8DF),
      textSecondary: const Color(0xFF8E8E98),
      textMuted: const Color(0xFF5C5C66),
      ctaBg: const Color(0xFFF5F5F7),
      ctaFg: const Color(0xFF0C0C0E),
      ctaSecondaryBg: const Color(0xFF222228),
      ctaSecondaryFg: const Color(0xFFE2E2E8),
      signalOrange: const Color(0xFFFF4D1A),
      accent: accent,
      toolInnerBg: const Color(0xFF111114),
      modalScrim: const Color(0xA3000000),
      modalBg: const Color(0xFF16161A),
      modalBorder: const Color(0x1AFFFFFF),
      iconCircleBg: const Color(0xFF1F1F25),
      scrubberTickIdle: const Color(0x29FFFFFF),
      scrubberTickLit: const Color(0xE0FFFFFF),
      sliderTrack: const Color(0xFF26262C),
      sliderFill: const Color(0xFF8D8D96),
      dotIdle: const Color(0xFF33333B),
      segmentedTrackBg: const Color(0xA60A0910),
      segmentedPillTop: const Color(0x2EFFFFFF),
      segmentedPillBottom: const Color(0x14FFFFFF),
      segmentedPillBorder: const Color(0x2EFFFFFF),
      success: const Color(0xFF34D399),
      warning: const Color(0xFFFBBF24),
      danger: const Color(0xFFFB7185),
    );
  }

  factory PocketDesignTokens.light({Color accent = const Color(0xFF5B48E8)}) {
    return PocketDesignTokens(
      isDark: false,
      canvasBg: const Color(0xFFF6F6F8),
      surface1: const Color(0xFFFFFFFF),
      surface2: const Color(0xFFF0F1F5),
      surface3: const Color(0xFFE4E6ED),
      hairline: const Color(0x140F0F14),
      hairlineStrong: const Color(0x260F0F14),
      hoverTint: const Color(0x0A0F0F14),
      fieldBg: const Color(0x0A0F0F14),
      fieldFocusBg: const Color(0xCCFFFFFF),
      textStrong: const Color(0xFF111114),
      textPrimary: const Color(0xFF27272E),
      textSecondary: const Color(0xFF686876),
      textMuted: const Color(0xFF9393A1),
      ctaBg: const Color(0xFF141417),
      ctaFg: const Color(0xFFFFFFFF),
      ctaSecondaryBg: const Color(0xFFECEEF3),
      ctaSecondaryFg: const Color(0xFF1D1D22),
      signalOrange: const Color(0xFFFF4D1A),
      accent: accent,
      toolInnerBg: const Color(0xFFFFFFFF),
      modalScrim: const Color(0x4D0F111A),
      modalBg: const Color(0xFFFFFFFF),
      modalBorder: const Color(0x140F0F14),
      iconCircleBg: const Color(0xFFFFFFFF),
      scrubberTickIdle: const Color(0x290F0F14),
      scrubberTickLit: const Color(0xD90F0F14),
      sliderTrack: const Color(0xFFE1E3EA),
      sliderFill: const Color(0xFF8D909E),
      dotIdle: const Color(0xFFD2D4DD),
      segmentedTrackBg: const Color(0x1211111A),
      segmentedPillTop: const Color(0xFFFFFFFF),
      segmentedPillBottom: const Color(0xDEFFFFFF),
      segmentedPillBorder: const Color(0x1711111A),
      success: const Color(0xFF059669),
      warning: const Color(0xFFD97706),
      danger: const Color(0xFFE11D48),
    );
  }

  /// Safe lookup that never throws even if a host screen forgot to add the extension.
  static PocketDesignTokens of(BuildContext context) {
    final ext = Theme.of(context).extension<PocketDesignTokens>();
    if (ext != null) return ext;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? PocketDesignTokens.dark() : PocketDesignTokens.light();
  }

  PocketJacketPalette jacket(PocketToolJacketTone tone) {
    switch (tone) {
      case PocketToolJacketTone.contactsSky:
        return const PocketJacketPalette(
          jacketColor: Color(0xFF5CC8FF),
          onJacketColor: Color(0xFF071924),
          shadowColor: Color(0x525CC8FF),
        );
      case PocketToolJacketTone.calendarCobalt:
        return const PocketJacketPalette(
          jacketColor: Color(0xFF2D63EB),
          onJacketColor: Colors.white,
          shadowColor: Color(0x522D63EB),
        );
      case PocketToolJacketTone.tasksYellow:
        return const PocketJacketPalette(
          jacketColor: Color(0xFFFACC15),
          onJacketColor: Color(0xFF171406),
          shadowColor: Color(0x47FACC15),
        );
      case PocketToolJacketTone.clockOrange:
        return const PocketJacketPalette(
          jacketColor: Color(0xFFFF5A26),
          onJacketColor: Colors.white,
          shadowColor: Color(0x4DFF5A26),
        );
      case PocketToolJacketTone.ragEmerald:
        return const PocketJacketPalette(
          jacketColor: Color(0xFF34D399),
          onJacketColor: Color(0xFF051F16),
          shadowColor: Color(0x4734D399),
        );
      case PocketToolJacketTone.neutralInk:
        return PocketJacketPalette(
          jacketColor: surface3,
          onJacketColor: textStrong,
          shadowColor: const Color(0x33000000),
        );
    }
  }

  @override
  PocketDesignTokens copyWith({Color? accent}) {
    final nextAccent = accent ?? this.accent;
    return isDark
        ? PocketDesignTokens.dark(accent: nextAccent)
        : PocketDesignTokens.light(accent: nextAccent);
  }

  @override
  PocketDesignTokens lerp(
      covariant ThemeExtension<PocketDesignTokens>? other, double t) {
    if (other is! PocketDesignTokens) return this;
    return PocketDesignTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvasBg: Color.lerp(canvasBg, other.canvasBg, t)!,
      surface1: Color.lerp(surface1, other.surface1, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      surface3: Color.lerp(surface3, other.surface3, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      hairlineStrong: Color.lerp(hairlineStrong, other.hairlineStrong, t)!,
      hoverTint: Color.lerp(hoverTint, other.hoverTint, t)!,
      fieldBg: Color.lerp(fieldBg, other.fieldBg, t)!,
      fieldFocusBg: Color.lerp(fieldFocusBg, other.fieldFocusBg, t)!,
      textStrong: Color.lerp(textStrong, other.textStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      ctaBg: Color.lerp(ctaBg, other.ctaBg, t)!,
      ctaFg: Color.lerp(ctaFg, other.ctaFg, t)!,
      ctaSecondaryBg: Color.lerp(ctaSecondaryBg, other.ctaSecondaryBg, t)!,
      ctaSecondaryFg: Color.lerp(ctaSecondaryFg, other.ctaSecondaryFg, t)!,
      signalOrange: Color.lerp(signalOrange, other.signalOrange, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      toolInnerBg: Color.lerp(toolInnerBg, other.toolInnerBg, t)!,
      modalScrim: Color.lerp(modalScrim, other.modalScrim, t)!,
      modalBg: Color.lerp(modalBg, other.modalBg, t)!,
      modalBorder: Color.lerp(modalBorder, other.modalBorder, t)!,
      iconCircleBg: Color.lerp(iconCircleBg, other.iconCircleBg, t)!,
      scrubberTickIdle:
          Color.lerp(scrubberTickIdle, other.scrubberTickIdle, t)!,
      scrubberTickLit: Color.lerp(scrubberTickLit, other.scrubberTickLit, t)!,
      sliderTrack: Color.lerp(sliderTrack, other.sliderTrack, t)!,
      sliderFill: Color.lerp(sliderFill, other.sliderFill, t)!,
      dotIdle: Color.lerp(dotIdle, other.dotIdle, t)!,
      segmentedTrackBg:
          Color.lerp(segmentedTrackBg, other.segmentedTrackBg, t)!,
      segmentedPillTop:
          Color.lerp(segmentedPillTop, other.segmentedPillTop, t)!,
      segmentedPillBottom:
          Color.lerp(segmentedPillBottom, other.segmentedPillBottom, t)!,
      segmentedPillBorder:
          Color.lerp(segmentedPillBorder, other.segmentedPillBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}
