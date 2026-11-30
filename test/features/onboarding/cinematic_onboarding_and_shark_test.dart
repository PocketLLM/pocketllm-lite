import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/theme/theme_provider.dart';
import 'package:pocketllm_lite/core/widgets/ascii_art_engine/ascii_art_engine.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/model_setup_sheet.dart';
import 'package:pocketllm_lite/features/onboarding/onboarding_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _MemoryStorage extends StorageService {
  final Map<String, dynamic> values = <String, dynamic>{};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values.containsKey(key) ? values[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }
}

void main() {
  group('3D ASCII/Bitmap Sculpture & Noise Engine', () {
    test('builds all 5 1,280-point finite sculptures with deterministic PRNG',
        () {
      final sculptures = <List<SculpturePoint>>[
        AsciiSculptureRegistry.globe,
        AsciiSculptureRegistry.vault,
        AsciiSculptureRegistry.connectors,
        AsciiSculptureRegistry.voiceWave,
        AsciiSculptureRegistry.shark,
      ];

      for (final s in sculptures) {
        expect(s, hasLength(AsciiEngineConstants.pointCount));
        for (final pt in s) {
          expect(pt.x.isFinite, isTrue);
          expect(pt.y.isFinite, isTrue);
          expect(pt.z.isFinite, isTrue);
          expect(pt.w, greaterThan(0));
        }
      }

      // Mulberry32 determinism
      final rngA = Mulberry32(0x5A7F31B9);
      final rngB = Mulberry32(0x5A7F31B9);
      for (var i = 0; i < 16; i++) {
        expect(rngA.nextDouble(), equals(rngB.nextDouble()));
      }

      // Voice spectrum sampling in both Bitmap Light & Ocean Dark
      final vp = VoiceSpectrumPalette.fromSeed(0x5A7F31B9, 196.0);
      final lightRgb = vp.sampleCellPackedRgb(0.2, -0.1, 0.7, 1.25, false);
      final darkRgb = vp.sampleCellPackedRgb(0.2, -0.1, 0.7, 1.25, true);
      expect(lightRgb, inInclusiveRange(0, 0xFFFFFF));
      expect(darkRgb, inInclusiveRange(0, 0xFFFFFF));
      expect(lightRgb, isNot(equals(darkRgb)));
    });

    test(
        'InteractiveSharkController consumes dive handoff, attracts, and darts',
        () {
      SharkDiveHandoff.record(
        nx: 0.52,
        ny: 0.36,
        head: -2.14,
        phase: 3.5,
        spd: 88.0,
        turn: 0.22,
        elapsedSec: 4.5,
      );

      final ctrl = InteractiveSharkController();
      const viewport = Size(400, 800);
      ctrl.ensureSeeded(viewport);

      expect(ctrl.x, closeTo(400 * 0.52, 0.01));
      expect(ctrl.y, closeTo(800 * 0.36, 0.01));
      expect(ctrl.heading, closeTo(-2.14, 0.001));
      expect(ctrl.speed, closeTo(88.0, 0.01));
      expect(ctrl.turnRate, closeTo(0.22, 0.001));
      expect(SharkDiveHandoff.consume(), isNull);

      // Open-water tap attracts the shark
      ctrl.handleTap(const Offset(60, 600), enableHaptics: false);
      expect(ctrl.speed, greaterThanOrEqualTo(140.0));
      ctrl.step(0.05, viewport);

      // Direct tap within 66dp of the shark triggers burst-dart
      ctrl.handleTap(Offset(ctrl.x + 12, ctrl.y - 8), enableHaptics: false);
      expect(ctrl.speed, closeTo(238.0, 0.01));
      expect(ctrl.burstTimer, closeTo(0.85, 0.01));
    });
  });

  group('Cinematic 5-Act Morphing Onboarding & Shark Dive', () {
    Future<(GoRouter, _MemoryStorage)> pumpOnboarding(
      WidgetTester tester, {
      bool disableAnimations = false,
      ThemeMode initialTheme = ThemeMode.light,
    }) async {
      final storage = _MemoryStorage();
      storage.values[AppConstants.themeModeKey] =
          initialTheme == ThemeMode.dark ? 'dark' : 'light';
      storage.values[AppConstants.hapticFeedbackKey] = false;

      final router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (context, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/chat',
            builder: (context, state) => const Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  InteractiveSharkCanvas(),
                  Center(child: Text('LIVE_CHAT_SCREEN')),
                ],
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(themeProvider);
              return MediaQuery(
                data: MediaQueryData(
                  size: const Size(404, 840),
                  disableAnimations: disableAnimations,
                ),
                child: MaterialApp.router(
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: mode,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  routerConfig: router,
                ),
              );
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      return (router, storage);
    }

    testWidgets(
        'walks all 5 acts, switches Light/Dark on Slide 5, and dives into Chat',
        (tester) async {
      tester.view.physicalSize = const Size(404, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final (_, storage) = await pumpOnboarding(tester);

      // Slide 1: Globe Core only (tapping art stage does NOT toggle Eye or show a toast)
      expect(find.text('AI that lives\non your phone.'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tester.tapAt(const Offset(202, 260));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Flow 2: Detailed Eye'), findsNothing);
      expect(find.text('Flow 1: Globe Core'), findsNothing);

      // Advance to Slide 2: Offline Padlock
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Private by\narchitecture.'), findsOneWidget);

      // Advance to Slide 3: Connected Apps Trio
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Acts on your apps,\nwith your say.'), findsOneWidget);

      // Advance to Slide 4: Voice Wave + tap silently rerolls spectrum with zero text popup
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Speak naturally.\nShape personas.'), findsOneWidget);
      await tester.tapAt(const Offset(202, 260));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Minted new voice spectrum'), findsNothing);

      // Advance to Slide 5: Swimming Shark + Light | Dark picker + Get Started
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.text('Your pocket engine\nis ready.'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      // Switch to Ocean Dark right inside Slide 5
      await tester.tap(find.text('Dark'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(storage.values[AppConstants.themeModeKey], 'dark');

      // Trigger the seamless 3D Shark Dive & Full-Screen Pixel Spread into /chat
      await tester.tap(find.text('Get Started'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 100));

      expect(storage.values[AppConstants.isFirstLaunchKey], isFalse);
      expect(
        storage.values[AppConstants.cinematicOnboardingCompletedKey],
        isTrue,
      );
      expect(find.text('LIVE_CHAT_SCREEN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('respects reduced motion by completing onboarding immediately',
        (tester) async {
      tester.view.physicalSize = const Size(404, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final (_, storage) = await pumpOnboarding(
        tester,
        disableAnimations: true,
        initialTheme: ThemeMode.dark,
      );

      expect(find.text('AI that lives\non your phone.'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(storage.values[AppConstants.isFirstLaunchKey], isFalse);
      expect(
        storage.values[AppConstants.cinematicOnboardingCompletedKey],
        isTrue,
      );
      expect(find.text('LIVE_CHAT_SCREEN'), findsOneWidget);
    });
  });

  group('4-Option Liquid Glass Model Setup Sheet', () {
    testWidgets('renders all 4 setup paths and saves Local Ollama URL',
        (tester) async {
      final storage = _MemoryStorage();
      const profile = DeviceHardwareProfile(
        totalRamGB: 8,
        availableRamGB: 4,
        cpuArchitecture: 'arm64-v8a',
        cpuCores: 8,
        hasGpuAcceleration: null,
        availableStorageGB: 32,
        thermalState: null,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            deviceHardwareProfileProvider.overrideWith((ref) async => profile),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => showModelSetupSheet(ctx),
                    child: const Text('Open Setup'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Setup'));
      await tester.pumpAndSettle();

      expect(find.text('Set up a model'), findsOneWidget);
      expect(find.text('Download On-Device Model'), findsOneWidget);
      expect(find.text('Connect Local Ollama'), findsOneWidget);
      expect(find.text('OpenAI-Compatible Server'), findsOneWidget);
      expect(find.text('Import Local .gguf File'), findsOneWidget);

      expect(find.byType(GlassPanel), findsOneWidget);
      expect(find.byType(GlassCloseCircleButton), findsOneWidget);
      expect(find.byType(LiquidGlassIconBadge), findsNWidgets(4));
      expect(find.byType(LiquidGlassSheetTile), findsNWidgets(4));

      // Drill into Starter Models and back
      await tester.tap(find.text('Download On-Device Model'));
      await tester.pumpAndSettle();
      expect(find.text('Qwen3 0.6B'), findsOneWidget);
      expect(find.text('Browse Full Model Store'), findsOneWidget);
      expect(find.byType(LiquidGlassBackCircle), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Configure Local Ollama host
      await tester.tap(find.text('Connect Local Ollama'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'http://192.168.1.42:11434',
      );
      await tester.tap(find.text('Save & Connect'));
      await tester.pumpAndSettle();

      expect(
        storage.values[AppConstants.ollamaBaseUrlKey],
        'http://192.168.1.42:11434',
      );
    });
  });
}
