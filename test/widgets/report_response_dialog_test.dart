import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_toggle/liquid_glass_toggle.dart';
import 'package:pocketllm_lite/features/chat/presentation/dialogs/report_response_dialog.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _LoggingStorage extends StorageService {
  final List<(String, String)> logs = [];

  @override
  Future<void> logActivity(String action, String details) async {
    logs.add((action, details));
  }
}

Future<_LoggingStorage> _open(WidgetTester tester, {String? prompt}) async {
  final storage = _LoggingStorage();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [storageServiceProvider.overrideWithValue(storage)],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => Center(
              child: FilledButton(
                onPressed: () => showReportResponseDialog(
                  context,
                  ref,
                  response: 'A harmful answer',
                  modelName: 'test-model',
                  prompt: prompt,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return storage;
}

void main() {
  testWidgets('explains that nothing is sent automatically', (tester) async {
    await _open(tester);
    expect(find.text('Report this response'), findsOneWidget);
    expect(
        find.textContaining('Nothing is sent automatically'), findsOneWidget);
    expect(find.text('Harmful or dangerous'), findsOneWidget);
    expect(find.text('Include my message'), findsNothing,
        reason: 'no prompt was available to include');
  });

  testWidgets('saving keeps a content-free line on the device only',
      (tester) async {
    final storage = await _open(tester, prompt: 'My question');
    await tester.tap(find.text('False or misleading'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save on this device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save on this device'));
    await tester.pumpAndSettle();

    expect(storage.logs, hasLength(1));
    expect(storage.logs.single.$1, 'AI response report');
    expect(storage.logs.single.$2, contains('False or misleading'));
    expect(storage.logs.single.$2, isNot(contains('A harmful answer')));
    expect(find.text('Saved on this device only'), findsOneWidget);
  });

  testWidgets('offers to include the user message only on request',
      (tester) async {
    await _open(tester, prompt: 'My question');
    final toggle = find.text('Include my message');
    expect(toggle, findsOneWidget);
    expect(
        tester.widget<LiquidGlassToggle>(find.byType(LiquidGlassToggle)).value,
        isFalse);
  });
}
