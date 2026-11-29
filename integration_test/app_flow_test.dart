import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pocketllm_lite/main.dart' as app;

/// Drives the real application (real storage, router and widgets) from a fresh
/// install. Run on a device or emulator:
///
///   adb shell pm clear com.pocketllm.pocketllm_lite   # fresh state
///   flutter test integration_test/app_flow_test.dart -d DEVICE_ID
///
/// No model is installed and no server is reachable, which is exactly the
/// first-launch situation these assertions describe.
/// When set (`--dart-define=SCREENSHOT_PAUSE_MS=3000`) the test announces each
/// checkpoint on stdout and waits, so an external `adb screencap` loop can
/// capture a real frame of that state. Normal runs do not pause.
const _pauseMs = int.fromEnvironment('SCREENSHOT_PAUSE_MS');

Future<void> _checkpoint(WidgetTester tester, String name) async {
  if (_pauseMs <= 0) return;
  // ignore: avoid_print
  print('CHECKPOINT $name');
  await tester.pump();
  await Future<void>.delayed(const Duration(milliseconds: _pauseMs));
  await tester.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 30),
    String? reason,
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 250));
      if (finder.evaluate().isNotEmpty) return;
    }
    fail('Timed out waiting for ${reason ?? finder.toString()}');
  }

  testWidgets(
    'fresh launch: onboarding reaches model setup, then chat guides setup',
    (tester) async {
      app.main();

      // 1. Slide 1 of the 5-Act 3D Morphing Onboarding.
      await pumpUntil(tester, find.textContaining('AI that lives'));
      await _checkpoint(tester, 'onboarding-welcome');

      // 2. Walk the 5 acts with the progressive Next -> Get Started pill.
      await tester.tap(find.text('Next'));
      await pumpUntil(tester, find.textContaining('Private by'));
      await tester.tap(find.text('Next'));
      await pumpUntil(tester, find.textContaining('Acts on your apps'));
      await tester.tap(find.text('Next'));
      await pumpUntil(tester, find.textContaining('Speak naturally'));
      await tester.tap(find.text('Next'));
      await pumpUntil(tester, find.textContaining('Your pocket engine'));
      await _checkpoint(tester, 'onboarding-ready-shark');
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      // 3. Trigger the 3D Shark Dive & Spread into Chat.
      await tester.tap(find.text('Get Started'));
      await pumpUntil(
        tester,
        find.text('Set up a model'),
        timeout: const Duration(seconds: 45),
        reason: 'the empty-state model pill in the chat top bar',
      );

      await _checkpoint(tester, 'chat-no-model');
      // 4. Dismiss What's New tour if active on first launch, then verify top bar & setup sheet.
      final skipTour = find.text('Skip');
      if (skipTour.evaluate().isNotEmpty) {
        await tester.tap(skipTour.first);
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(find.byTooltip('History'), findsOneWidget);
      expect(find.byTooltip('New chat'), findsOneWidget);
      expect(find.byTooltip('More options'), findsOneWidget);
      expect(find.textContaining('No model'), findsOneWidget);

      await tester.tap(find.text('Set up a model'));
      await pumpUntil(tester, find.text('Download On-Device Model'));
      await _checkpoint(tester, 'chat-model-setup-sheet');
      expect(find.text('Connect Local Ollama'), findsOneWidget);
      expect(find.text('OpenAI-Compatible Server'), findsOneWidget);
      expect(find.text('Import Local .gguf File'), findsOneWidget);
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
