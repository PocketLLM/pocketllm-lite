import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/llamadart.dart' show ImageGenerationCapabilities;
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/increase_context_sheet.dart';
import 'package:pocketllm_lite/features/media/presentation/screens/image_studio_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/widgets/mcp_connectors_section.dart';
import 'package:pocketllm_lite/features/translator/presentation/screens/translator_screen.dart';
import 'package:pocketllm_lite/services/app_secret_service.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/error_log_service.dart';
import 'package:pocketllm_lite/services/image_studio_service.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/offline_translator_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _MemStorage extends StorageService {
  final Map<String, dynamic> _settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      _settings[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    _settings[key] = value;
  }
}

class _MemSecrets extends AppSecretService {
  final Map<String, String> _values = {};

  @override
  Future<String?> readSearchSecret(String envVar) async => _values[envVar];

  @override
  Future<void> writeSearchSecret(String envVar, String value) async {
    if (value.isEmpty) {
      _values.remove(envVar);
    } else {
      _values[envVar] = value;
    }
  }
}

class _FakeDeviceProbe implements DeviceHardwareProbe {
  @override
  Future<Map<String, dynamic>> read() async => {
        'totalRamBytes': 8 * 1024 * 1024 * 1024,
        'availableRamBytes': 4 * 1024 * 1024 * 1024,
        'cpuArchitecture': 'arm64',
        'cpuCores': 8,
        'hasGpuAcceleration': true,
      };
}

Widget _wrap(Widget child, {Brightness brightness = Brightness.dark}) {
  final storage = _MemStorage();
  final secrets = _MemSecrets();
  return ProviderScope(
    overrides: [
      storageServiceProvider.overrideWithValue(storage),
      appSecretServiceProvider.overrideWithValue(secrets),
      errorLogServiceProvider.overrideWithValue(ErrorLogService()),
      deviceSpecServiceProvider.overrideWithValue(
        DeviceSpecService(probe: _FakeDeviceProbe()),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: brightness,
        ),
      ),
      home: Scaffold(body: child),
    ),
  );
}

class _MlKitAllowedStorage extends StorageService {
  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      key == AppConstants.mlKitAllowedKey ? true : defaultValue;
}

void main() {
  testWidgets('IncreaseContextSheet renders cleanly in Liquid Glass dark theme',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () => showIncreaseContextSheet(
                ctx,
                reason: 'Context window full on last turn.',
              ),
              child: const Text('Open Context'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Context'));
    await tester.pumpAndSettle();

    expect(find.text('Context window'), findsOneWidget);
    expect(find.text('4K'), findsOneWidget);
    expect(find.text('8K'), findsOneWidget);
    expect(find.text('16K'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('McpToolServerSheet renders cleanly in Liquid Glass light theme',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () => showMcpToolServerSheet(ctx),
              child: const Text('Open MCP'),
            ),
          ),
        ),
        brightness: Brightness.light,
      ),
    );

    await tester.tap(find.text('Open MCP'));
    await tester.pumpAndSettle();

    expect(find.text('Connect MCP server'), findsOneWidget);
    expect(find.text('Test & discover tools'), findsOneWidget);
    expect(find.text('Save server'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'TranslatorScreen renders in Liquid Glass dark theme and translates offline',
      (tester) async {
    // The screen runs only once the user has allowed Google ML Kit.
    NetworkPolicyService().init(_MlKitAllowedStorage());
    final service = OfflineTranslatorService(
      platform: _StubTranslatorPlatform(),
      networkPolicy: NetworkPolicyService.test(),
      isSupported: () => true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineTranslatorServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const TranslatorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Translator'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Offline language packs'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Good morning');
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();

    expect(find.text('[en->es] Good morning'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'ImageStudioScreen renders Create and Remove BG tabs in Liquid Glass',
      (tester) async {
    final studio = ImageStudioService(
      runner: _StubImageRunner(),
      isBgRemovalSupported: () => true,
      documentsDirectory: () async =>
          Directory.systemTemp.createTempSync('pocketllm_studio_widget_'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          imageStudioServiceProvider.overrideWithValue(studio),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: const ImageStudioScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Image Studio'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
    expect(find.text('Remove BG'), findsOneWidget);
    expect(find.text('Generate offline'), findsOneWidget);

    await tester.tap(find.text('Remove BG'));
    await tester.pumpAndSettle();

    expect(find.text('On-device background removal'), findsOneWidget);
    expect(find.text('Pick Photo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _StubTranslatorPlatform implements OfflineTranslatorPlatform {
  @override
  Future<void> deleteModel(String languageCode) async {}
  @override
  Future<void> downloadModel(String languageCode,
      {bool wifiOnly = false}) async {}
  @override
  Future<String?> identifyLanguage(String text) async => 'en';
  @override
  Future<List<String>> listDownloadedModels() async => const ['en', 'es'];
  @override
  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async =>
      '[$sourceLanguage->$targetLanguage] $text';
}

class _StubImageRunner implements ImageGenerationRunner {
  @override
  Future<ImageGenerationCapabilities> checkRuntime() async =>
      const ImageGenerationCapabilities(isSupported: true, backendName: 'CPU');

  @override
  Future<GeneratedImageOutput> generate({
    required LocalImageModel model,
    required String prompt,
    required String negativePrompt,
    required int width,
    required int height,
    required int steps,
    required double guidanceScale,
    int? seed,
    required Directory outputDirectory,
    void Function(ImageStudioProgress progress)? onProgress,
  }) {
    throw UnimplementedError();
  }

  @override
  void cancel() {}
}
