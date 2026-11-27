import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/chat_bubble.dart';
import 'package:pocketllm_lite/main.dart' as app;

/// The whole first-run promise in one test: fresh install, pick a starter
/// model, download it (size and SHA-256 verified), open chat, ask a question
/// and read a real answer generated on the device by llama.cpp.
///
///   adb shell pm clear com.pocketllm.pocketllm_lite
///   flutter test integration_test/first_reply_flow_test.dart -d DEVICE_ID \
///     --dart-define=SCREENSHOT_PAUSE_MS=2500
///
/// Needs network access to huggingface.co. When SCREENSHOT_PAUSE_MS is set the
/// test prints `CHECKPOINT name` and waits so an external `adb screencap` loop
/// can capture that exact state. An emulator run is not a physical-phone run.
const _pauseMs = int.fromEnvironment('SCREENSHOT_PAUSE_MS');

Future<void> _checkpoint(WidgetTester tester, String name) async {
  // ignore: avoid_print
  print('CHECKPOINT $name');
  await tester.pump();
  if (_pauseMs > 0) {
    await Future<void>.delayed(const Duration(milliseconds: _pauseMs));
  }
  await tester.pump();
}

Future<void> _pumpUntil(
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fresh install to a real on-device answer', (tester) async {
    app.main();

    await _pumpUntil(tester, find.text('Welcome to PocketLLM'));
    await _checkpoint(tester, '01-welcome');
    await tester.tap(find.text('Next'));
    await _pumpUntil(tester, find.text('Setup & Chat'));
    await tester.tap(find.text('Next'));
    await _pumpUntil(tester, find.text('Privacy & Connection Controls'));
    await tester.tap(find.text('Next'));

    await _pumpUntil(tester, find.text('Get your first model'));
    await _checkpoint(tester, '02-first-model');
    await tester.ensureVisible(find.text('Find models'));
    await tester.tap(find.text('Find models'));
    await _pumpUntil(tester, find.byTooltip('Download Qwen3 0.6B'));
    await _checkpoint(tester, '03-starter-models');

    await tester.ensureVisible(find.byTooltip('Download Qwen3 0.6B'));
    await tester.tap(find.byTooltip('Download Qwen3 0.6B'));
    await _pumpUntil(tester, find.text('Download Qwen3 0.6B?'));
    await tester.tap(find.text('Download'));
    await _pumpUntil(tester, find.text('Downloading Qwen3 0.6B'));
    await _checkpoint(tester, '04-downloading');

    await _pumpUntil(
      tester,
      find.text('Qwen3 0.6B is ready'),
      timeout: const Duration(minutes: 8),
      reason: 'the verified download to finish',
    );
    await _checkpoint(tester, '05-model-ready');

    await tester.ensureVisible(find.text('Get Started'));
    await tester.tap(find.text('Get Started'));
    await _pumpUntil(
      tester,
      find.byType(TextField),
      timeout: const Duration(seconds: 45),
      reason: 'the chat input',
    );
    await _checkpoint(tester, '06-chat');

    await tester.enterText(
      find.byType(TextField).last,
      'In one short sentence, why is the sky blue? /no_think',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Send (Ctrl/⌘ + Enter)'));
    await tester.pump();

    // The user bubble and then the assistant bubble appear.
    await _pumpUntil(
      tester,
      find.byType(ChatBubble),
      reason: 'the first chat bubble',
    );
    await _checkpoint(tester, '07-generating');
    final stop = find.byTooltip('Stop generating');
    // Wait for the stop button (generation started) to appear, then go away.
    await _pumpUntil(tester, stop, timeout: const Duration(minutes: 3));
    final end = DateTime.now().add(const Duration(minutes: 5));
    while (stop.evaluate().isNotEmpty && DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(stop.evaluate(), isEmpty, reason: 'generation did not finish');
    await tester.pump(const Duration(seconds: 1));
    await _checkpoint(tester, '08-answer');

    expect(find.byType(ChatBubble).evaluate().length, greaterThanOrEqualTo(2),
        reason: 'expected a user bubble and an assistant bubble');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
