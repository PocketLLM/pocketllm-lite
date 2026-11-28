import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/tool_call_record.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/tool_calls_timeline.dart';
import 'package:pocketllm_lite/services/local_app_connector_service.dart';

void main() {
  test('ToolCallRecord encodes/decodes and attaches to ChatMessage', () {
    const record = ToolCallRecord(
      id: 'c1',
      toolName: 'create_calendar_event',
      connectorId: 'calendar',
      packageName: 'com.google.android.calendar',
      appName: 'Google Calendar',
      humanSummary: 'Created meeting for tomorrow at 2 PM',
      status: ToolCallStatus.success,
      arguments: {'title': 'Meeting', 'start': 'tomorrow at 2 PM'},
      rawOutput: '{"created":true}',
      durationMs: 42,
    );
    final msg = ChatMessage(
      role: 'assistant',
      content: 'Done.',
      timestamp: DateTime(2026, 11, 28),
      toolCalls: [record.encode()],
    );
    expect(msg.decodedToolCalls, hasLength(1));
    expect(msg.decodedToolCalls.first.appName, 'Google Calendar');
    expect(msg.decodedToolCalls.first.durationMs, 42);
  });

  testWidgets(
      'ToolCallsTimeline shows collapsed count, expands timeline, and handles inline confirm',
      (tester) async {
    final connectors =
        LocalAppConnectorService(invoker: (_, [__]) async => null);
    String? confirmedId;
    bool? confirmedDecision;

    final records = [
      const ToolCallRecord(
        id: 'r1',
        toolName: 'create_calendar_event',
        connectorId: 'calendar',
        appName: 'Google Calendar',
        humanSummary: 'Created meeting for tomorrow at 2 PM',
        status: ToolCallStatus.success,
        arguments: {'title': 'Meeting'},
        rawOutput: '{"created":true}',
        durationMs: 35,
      ),
      const ToolCallRecord(
        id: 'r2',
        toolName: 'handoff_persona',
        humanSummary: 'Delegated to scheduling assistant',
        status: ToolCallStatus.success,
        targetPersonaId: 'scheduling',
      ),
      const ToolCallRecord(
        id: 'r3',
        toolName: 'draft_sms',
        connectorId: 'sms',
        appName: 'Messages',
        humanSummary: 'Open SMS draft to +15550100?',
        status: ToolCallStatus.awaitingConfirmation,
        arguments: {'number': '+15550100', 'body': 'On my way'},
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localAppConnectorServiceProvider.overrideWithValue(connectors),
        ],
        child: MaterialApp(
          theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ToolCallsTimeline(
                records: records,
                onConfirmStep: (id, approved, {editedArgs}) {
                  confirmedId = id;
                  confirmedDecision = approved;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Waiting for confirmation'), findsOneWidget);
    expect(find.text('Created meeting for tomorrow at 2 PM'), findsOneWidget);
    expect(find.text('Google Calendar'), findsOneWidget);
    expect(find.text('Delegated to scheduling assistant'), findsOneWidget);
    expect(find.text('Handoff'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);

    // Tap first step to inspect payload drawer
    await tester.tap(find.text('Created meeting for tomorrow at 2 PM'));
    await tester.pumpAndSettle();
    expect(find.text('Parameters'), findsOneWidget);
    expect(find.text('Result'), findsOneWidget);

    // Tap Confirm on inline confirmation card
    await tester.ensureVisible(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(confirmedId, 'r3');
    expect(confirmedDecision, isTrue);
  });

  testWidgets('settled ToolCallsTimeline starts collapsed with "Used N tools"',
      (tester) async {
    final connectors =
        LocalAppConnectorService(invoker: (_, [__]) async => null);
    final records = [
      const ToolCallRecord(
        id: 's1',
        toolName: 'device_telemetry',
        humanSummary: 'Read device status',
        status: ToolCallStatus.success,
      ),
      const ToolCallRecord(
        id: 's2',
        toolName: 'calculator',
        humanSummary: 'Calculated 2 + 2',
        status: ToolCallStatus.success,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localAppConnectorServiceProvider.overrideWithValue(connectors),
        ],
        child: MaterialApp(
          theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
          home: Scaffold(
            body: ToolCallsTimeline(records: records),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Used 2 tools'), findsOneWidget);
    expect(find.text('Read device status'), findsNothing);

    await tester.tap(find.text('Used 2 tools'));
    await tester.pumpAndSettle();
    expect(find.text('Read device status'), findsOneWidget);
    expect(find.text('Device Info'), findsOneWidget);
  });
}
