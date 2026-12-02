import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_avatar.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/theme/theme_provider.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';
import 'package:pocketllm_lite/design_system/components/theme_transition.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/features/settings/presentation/providers/appearance_provider.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/customization_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _AppearanceTestStorage extends StorageService {
  _AppearanceTestStorage(this.box);
  final Box box;
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    settings[key] = value;
  }

  @override
  ValueListenable<Box> get starredMessagesListenable => box.listenable();

  @override
  bool isMessageStarred(dynamic message) => false;

  @override
  List<Skill> getSkills() => const [];

  @override
  List<ChatPersona> getPersonas() => [
        ChatPersona(
          id: 'general_assistant',
          name: 'General Assistant',
          systemPrompt: 'Helpful',
          avatarSeed: 'av1_deadbeef',
        ),
      ];
}

void main() {
  testWidgets(
      'AppearanceThemesSettingsScreen unifies Dribbble theme switcher and chat UI controls with Liquid Glass',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final tempDir = Directory.systemTemp.createTempSync('appearance_test_');
    late Box box;
    await tester.runAsync(() async {
      Hive.init(tempDir.path);
      box = await Hive.openBox('appearance_test_settings');
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await Hive.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
    });

    final storage = _AppearanceTestStorage(box);
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
        child: Builder(
          builder: (context) {
            container = ProviderScope.containerOf(context);
            return MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const AppearanceThemesSettingsScreen(),
            );
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // No extra sub-page hop tile.
    expect(find.text('Chat UI Customization'), findsNothing);

    // Dribbble-inspired animated Theme Mode picker + open controls (no boxes).
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('User Bubble Color'), findsOneWidget);
    expect(find.text('Typography & Layout'), findsOneWidget);
    expect(find.text('User Bubble'), findsNothing);
    expect(find.text('AI Bubble'), findsNothing);
    expect(find.text('Chat Background'), findsNothing);
    expect(find.byType(GlassPanel), findsWidgets);

    // Tapping Dark & Light animates and updates themeProvider.
    await tester.tap(find.text('Dark'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(container.read(themeProvider), ThemeMode.dark);

    await tester.tap(find.text('Light'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(container.read(themeProvider), ThemeMode.light);

    // Agent avatar is off by default.
    expect(container.read(appearanceProvider).showAvatars, isFalse);
    expect(find.byType(PixelOrbAvatar), findsNothing);

    // Selecting Ocean Mist updates ONLY user bubble color; AI reply stays open.
    await tester.tap(find.text('Ocean Mist'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(container.read(appearanceProvider).userMsgColor, 0xFFC7E7E5);
    expect(container.read(appearanceProvider).aiMsgColor, kThemeBubbleColor);
    expect(
      tester.widgetList<Container>(find.byType(Container)).any(
            (c) =>
                c.decoration is BoxDecoration &&
                (c.decoration! as BoxDecoration).color ==
                    const Color(0xFFC7E7E5),
          ),
      isTrue,
    );

    // AI reply color stays locked to transparent (kThemeBubbleColor) even if
    // updateAiMsgColor is called directly.
    await tester.runAsync(
      () => container
          .read(appearanceProvider.notifier)
          .updateAiMsgColor(0xFF123456),
    );
    await tester.pump();
    expect(container.read(appearanceProvider).aiMsgColor, kThemeBubbleColor);

    // Enabling Show Avatars renders the active persona orb matching app bar.
    await tester.runAsync(
      () => container.read(appearanceProvider.notifier).updateShowAvatars(true),
    );
    await tester.pump();
    final orb = tester.widget<PixelOrbAvatar>(find.byType(PixelOrbAvatar));
    expect(orb.seed, 'av1_deadbeef');
    expect(orb.fallbackKey, 'general_assistant');

    // Drag down on the outer ListView to reveal Behavior controls.
    final listFinder = find.byType(ListView).first;
    for (var i = 0;
        i < 6 && find.text('Animated icons').evaluate().isEmpty;
        i++) {
      await tester.drag(listFinder, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Haptic Feedback'), findsOneWidget);
    expect(find.text('Show Avatars'), findsOneWidget);
    expect(find.text('Animated icons'), findsOneWidget);
    expect(find.text('Chat Background'), findsNothing);

    // Stepper value labels stay equal width regardless of 1-digit vs 2-digit values.
    await tester.runAsync(
      () => container.read(appearanceProvider.notifier).updateBubbleRadius(4),
    );
    await tester.pump();
    expect(find.text('4 dp'), findsOneWidget);
    expect(
      tester.getSize(find.text('16 sp')).width,
      equals(tester.getSize(find.text('4 dp')).width),
    );
    expect(tester.takeException(), isNull);
  });

  test('ThemeTransitionClipper builds valid clip paths for all 7 variants', () {
    const size = Size(400, 800);
    const origin = Offset(120, 200);
    const maxRadius = 664.0;

    for (final variant in ThemeTransitionVariant.values) {
      final startPath = ThemeTransitionClipper(
        variant: variant,
        origin: origin,
        maxRadius: maxRadius,
        progress: 0.0,
      ).getClip(size);
      final midPath = ThemeTransitionClipper(
        variant: variant,
        origin: origin,
        maxRadius: maxRadius,
        progress: 0.5,
      ).getClip(size);
      final endPath = ThemeTransitionClipper(
        variant: variant,
        origin: origin,
        maxRadius: maxRadius,
        progress: 1.0,
      ).getClip(size);

      expect(startPath.getBounds().width, lessThanOrEqualTo(1.0));
      expect(midPath.getBounds().width, greaterThan(0.0));
      // Full reveal covers entire 400x800 viewport.
      expect(endPath.contains(Offset.zero), isTrue, reason: '$variant TL');
      expect(
        endPath.contains(const Offset(399, 799)),
        isTrue,
        reason: '$variant BR',
      );
    }
  });

  testWidgets('AnimatedThemeToggler toggles theme inside ThemeTransitionScope',
      (tester) async {
    var dark = false;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => ThemeTransitionScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: Scaffold(
              body: Center(
                child: AnimatedThemeToggler(
                  variant: ThemeTransitionVariant.star,
                  isDark: dark,
                  onThemeChanged: (next) => setState(() => dark = next),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(dark, isFalse);
    await tester.tap(find.byType(AnimatedThemeToggler));
    await tester.pumpAndSettle();
    expect(dark, isTrue);
    expect(tester.takeException(), isNull);
  });
}
