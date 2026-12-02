import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';

/// Stored value meaning "no custom colour: follow the app theme". A real
/// colour always has a non-zero alpha, so 0 can never be a user's choice.
const int kThemeBubbleColor = 0;

/// The bubble colour to draw: the user's saved colour, or [themeDefault] when
/// they never picked one. Keeping the default tied to the theme means bubbles
/// follow light, dark and dynamic (wallpaper) colour automatically.
Color resolveBubbleColor(int stored, Color themeDefault) =>
    stored == kThemeBubbleColor ? themeDefault : Color(stored);

/// Text colour that stays readable on [background]: the theme's own text
/// colour or its surface colour, whichever contrasts more.
Color readableOn(Color background, ColorScheme scheme) {
  final onSurfaceGap =
      (background.computeLuminance() - scheme.onSurface.computeLuminance())
          .abs();
  final surfaceGap =
      (background.computeLuminance() - scheme.surface.computeLuminance()).abs();
  return onSurfaceGap >= surfaceGap ? scheme.onSurface : scheme.surface;
}

class AppearanceState {
  final int userMsgColor;
  final int aiMsgColor;
  final double bubbleRadius;
  final double fontSize;
  final double chatPadding;
  final bool showAvatars;
  final bool bubbleElevation;
  final double msgOpacity;
  final int? customBgColor;

  AppearanceState({
    required this.userMsgColor,
    required this.aiMsgColor,
    required this.bubbleRadius,
    required this.fontSize,
    this.chatPadding = 16.0,
    this.showAvatars = false,
    this.bubbleElevation = false,
    this.msgOpacity = 1.0,
    this.customBgColor,
  });

  AppearanceState copyWith({
    int? userMsgColor,
    int? aiMsgColor,
    double? bubbleRadius,
    double? fontSize,
    double? chatPadding,
    bool? showAvatars,
    bool? bubbleElevation,
    double? msgOpacity,
    int? customBgColor,
    bool clearCustomBgColor = false,
  }) {
    return AppearanceState(
      userMsgColor: userMsgColor ?? this.userMsgColor,
      aiMsgColor: aiMsgColor ?? this.aiMsgColor,
      bubbleRadius: bubbleRadius ?? this.bubbleRadius,
      fontSize: fontSize ?? this.fontSize,
      chatPadding: chatPadding ?? this.chatPadding,
      showAvatars: showAvatars ?? this.showAvatars,
      bubbleElevation: bubbleElevation ?? this.bubbleElevation,
      msgOpacity: msgOpacity ?? this.msgOpacity,
      customBgColor:
          clearCustomBgColor ? null : (customBgColor ?? this.customBgColor),
    );
  }
}

class AppearanceNotifier extends Notifier<AppearanceState> {
  static const String _showAvatarsMigrationKey = 'show_avatars_default_off_v1';

  @override
  AppearanceState build() {
    final storage = ref.read(storageServiceProvider);
    final migratedAvatars = storage.getSetting(
          _showAvatarsMigrationKey,
          defaultValue: false,
        ) ==
        true;
    var showAvatars = storage.getSetting(
          AppConstants.showAvatarsKey,
          defaultValue: false,
        ) ==
        true;
    if (!migratedAvatars) {
      showAvatars = false;
      storage.saveSetting(AppConstants.showAvatarsKey, false);
      storage.saveSetting(_showAvatarsMigrationKey, true);
    }
    return AppearanceState(
      userMsgColor: storage.getSetting(
        AppConstants.userMsgColorKey,
        defaultValue: kThemeBubbleColor,
      ),
      aiMsgColor: kThemeBubbleColor,
      bubbleRadius: storage.getSetting(
        AppConstants.bubbleRadiusKey,
        defaultValue: 16.0,
      ),
      fontSize: storage.getSetting(
        AppConstants.fontSizeKey,
        defaultValue: 16.0,
      ),
      chatPadding: storage.getSetting(
        AppConstants.chatPaddingKey,
        defaultValue: 16.0,
      ),
      showAvatars: showAvatars,
      bubbleElevation: storage.getSetting(
        AppConstants.bubbleElevationKey,
        defaultValue: false,
      ),
      msgOpacity: storage.getSetting(
        AppConstants.msgOpacityKey,
        defaultValue: 1.0,
      ),
      customBgColor: storage.getSetting(
        AppConstants.customBgColorKey,
        defaultValue: null,
      ),
    );
  }

  Future<void> updateUserMsgColor(int color) async {
    state = state.copyWith(userMsgColor: color);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.userMsgColorKey, color);
  }

  /// AI responses are always rendered directly on the page without a bubble
  /// fill color; kept as a compatibility no-op that resets to transparent.
  Future<void> updateAiMsgColor(int color) async {
    state = state.copyWith(aiMsgColor: kThemeBubbleColor);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.aiMsgColorKey, kThemeBubbleColor);
  }

  Future<void> updateBubbleRadius(double radius) async {
    state = state.copyWith(bubbleRadius: radius);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.bubbleRadiusKey, radius);
  }

  Future<void> updateFontSize(double size) async {
    state = state.copyWith(fontSize: size);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.fontSizeKey, size);
  }

  Future<void> updateChatPadding(double padding) async {
    state = state.copyWith(chatPadding: padding);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.chatPaddingKey, padding);
  }

  Future<void> updateShowAvatars(bool show) async {
    state = state.copyWith(showAvatars: show);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.showAvatarsKey, show);
  }

  Future<void> updateBubbleElevation(bool elevation) async {
    state = state.copyWith(bubbleElevation: elevation);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.bubbleElevationKey, elevation);
  }

  Future<void> updateMsgOpacity(double opacity) async {
    state = state.copyWith(msgOpacity: opacity);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.msgOpacityKey, opacity);
  }

  Future<void> updateCustomBgColor(int? color) async {
    state = state.copyWith(
      customBgColor: color,
      clearCustomBgColor: color == null,
    );
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.customBgColorKey, color);
  }

  // Method to apply a full preset
  Future<void> applyPreset({
    required int userColor,
    required int aiColor,
    required double radius,
    double? fontSize,
  }) async {
    state = state.copyWith(
      userMsgColor: userColor,
      aiMsgColor: kThemeBubbleColor,
      bubbleRadius: radius,
      fontSize: fontSize,
    );

    final storage = ref.read(storageServiceProvider);
    await storage.saveSetting(AppConstants.userMsgColorKey, userColor);
    await storage.saveSetting(AppConstants.aiMsgColorKey, kThemeBubbleColor);
    await storage.saveSetting(AppConstants.bubbleRadiusKey, radius);
    if (fontSize != null) {
      await storage.saveSetting(AppConstants.fontSizeKey, fontSize);
    }
  }
}

final appearanceProvider =
    NotifierProvider<AppearanceNotifier, AppearanceState>(
  AppearanceNotifier.new,
);
