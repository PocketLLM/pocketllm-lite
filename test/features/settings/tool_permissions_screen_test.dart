import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/tool_permissions_screen.dart';
import 'package:pocketllm_lite/services/app_secret_service.dart';
import 'package:pocketllm_lite/services/device_telemetry_service.dart';
import 'package:pocketllm_lite/services/search/search_settings.dart';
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

class _MemSecureStorage extends FlutterSecureStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      values[key];
}

void main() {
  testWidgets('Connectors supports segmented tap/swipe and restricted guide',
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
          searchConfigSourceProvider.overrideWithValue(
            AppSearchConfigSource(
              storage: storage,
              secrets: AppSecretService(storage: _MemSecureStorage()),
              environment: () => const {},
            ),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
          home: const ToolPermissionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connectors'), findsOneWidget);
    expect(find.text('Tools'), findsOneWidget);
    expect(find.text('App permissions'), findsOneWidget);
    // The old subtitle and status counters are gone.
    expect(find.textContaining('active tools'), findsNothing);
    expect(find.textContaining('Local tools, telemetry'), findsNothing);

    // Web search providers are configured here, with their logos.
    expect(find.text('Web Search & Research'), findsOneWidget);
    expect(find.text('Active search'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tavily'),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.text('Tavily'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Always-On Date, Time & Telemetry'),
      400,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.text('Always-On Date, Time & Telemetry'), findsOneWidget);

    // Switch to App permissions tab
    await tester.tap(find.text('App permissions'));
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
