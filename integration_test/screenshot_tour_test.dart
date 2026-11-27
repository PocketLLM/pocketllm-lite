import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pocketllm_lite/main.dart' as app;

/// Walks the main screens of an installed, onboarded app and pauses at each
/// one so an external `adb screencap` loop can capture it.
///
///   flutter test integration_test/screenshot_tour_test.dart -d DEVICE \
///     --dart-define=SCREENSHOT_PAUSE_MS=2500
const _pauseMs = int.fromEnvironment('SCREENSHOT_PAUSE_MS', defaultValue: 2500);

Future<void> _shot(WidgetTester tester, String name) async {
  // ignore: avoid_print
  print('CHECKPOINT $name');
  await tester.pump(const Duration(milliseconds: 600));
  await Future<void>.delayed(const Duration(milliseconds: _pauseMs));
  await tester.pump();
}

Future<void> _until(WidgetTester tester, Finder finder,
    {Duration timeout = const Duration(seconds: 40)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out waiting for $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('screenshot tour', (tester) async {
    app.main();
    await _until(tester, find.byTooltip('More options'));
    await _shot(tester, 'tour-01-chat-empty');

    await tester.tap(find.byTooltip('More options'));
    await _until(tester, find.text('App settings'));
    await _shot(tester, 'tour-02-chat-menu');

    await tester.tap(find.text('App settings'));
    await _until(tester, find.text('Settings'));
    await _shot(tester, 'tour-03-settings');

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 500));
    await _shot(tester, 'tour-04-settings-scrolled');
  }, timeout: const Timeout(Duration(minutes: 6)));
}
