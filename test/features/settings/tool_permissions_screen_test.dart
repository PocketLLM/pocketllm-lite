import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/tool_permissions_screen.dart';
import 'package:pocketllm_lite/services/device_telemetry_service.dart';
import 'package:pocketllm_lite/services/local_app_connector_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _MemStorage extends StorageService {
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      settings[key] = value;

  @override
  List<ChatPersona> getPersonas() => [
        ChatPersona(
          id: 'general_assistant',
          name: 'General',
          systemPrompt: 'Helpful',
          avatarSeed: 'av1_12345678',
        ),
      ];
}

void main() {
  testWidgets(
      'Tools & Permissions supports segmented tap/swipe and restricted guide',
      (tester) async {
    final storage = _MemStorage();
    final connectors = LocalAppConnectorService(
      invoker: (method, [args]) async {
        if (method == 'resolveApps') {
          return {
            'calendar': {
              'installed': true,
              'packageName': 'com.google.android.calendar',
              'appName': 'Google Calendar',
              'readGranted': true,
              'writeGranted': false,
              'restrictedLikely': false,
              'isSideloaded': true,
              'sdkInt': 36,
            },
            'sms': {
              'installed': true,
              'packageName': 'com.google.android.apps.messaging',
              'appName': 'Messages',
              'readGranted': false,
              'writeGranted': false,
              'restrictedLikely': true,
              'isSideloaded': true,
              'sdkInt': 36,
            },
          };
        }
        if (method == 'getPermissionStatuses') {
          return {
            'POST_NOTIFICATIONS': false,
            'isSideloaded': true,
            'sdkInt': 36,
          };
        }
        return null;
      },
    );
    final telemetry = DeviceTelemetryService(probe: () async => const {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          localAppConnectorServiceProvider.overrideWithValue(connectors),
          deviceTelemetryServiceProvider.overrideWithValue(telemetry),
        ],
        child: MaterialApp(
          theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
          home: const ToolPermissionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tools & Permissions'), findsOneWidget);
    expect(find.text('Always-On Date, Time & Telemetry'), findsOneWidget);
    expect(find.text('Tools'), findsOneWidget);
    expect(find.text('App Permissions'), findsOneWidget);

    // Switch to App Permissions tab
    await tester.tap(find.text('App Permissions'));
    await tester.pumpAndSettle();

    expect(find.text('Google Calendar'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Restricted (Unlock)'), findsOneWidget);

    // Open Messages connector sheet and verify 3-step Restricted Settings guide
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();

    expect(
      find.text('Android Restricted Settings (Sideloaded APK)'),
      findsOneWidget,
    );
    expect(find.text('Open App Info'), findsOneWidget);
    expect(find.text('Grant Permission'), findsOneWidget);
  });
}
