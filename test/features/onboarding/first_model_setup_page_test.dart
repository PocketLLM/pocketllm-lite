import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';
import 'package:pocketllm_lite/features/model_browser/domain/model_store_model.dart';
import 'package:pocketllm_lite/features/onboarding/widgets/first_model_setup_page.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/model_store_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

/// The page lists a catalog that ships inside the app, so it must never need
/// the remote Cactus catalog. This store fails the test if it is contacted.
class _ForbiddenStore extends ModelStoreService {
  int calls = 0;

  @override
  Future<List<ModelStoreModel>> fetchCatalog() async {
    calls++;
    throw StateError('catalog offline');
  }
}

class _FakeDownloads extends ModelDownloadService {
  final Completer<void> release = Completer<void>();
  String? downloadedFile;
  String? downloadedSha256;
  bool cancelled = false;

  @override
  Future<String> downloadGguf({
    required String modelName,
    required String url,
    required String expectedFilename,
    required int expectedSizeBytes,
    String? expectedSha256,
    Map<String, String>? headers,
    CancelToken? cancelToken,
    void Function(ModelDownloadProgress progress)? onProgress,
    String trigger = 'model_download',
    String? installFolder,
    Directory? targetDirectoryOverride,
  }) async {
    unawaited(
      cancelToken?.whenCancel.then((_) {
        cancelled = true;
        if (!release.isCompleted) release.complete();
      }),
    );
    onProgress?.call(
      const ModelDownloadProgress(
        progress: 0.5,
        networkSpeed: 5,
        timeRemaining: Duration(seconds: 3),
        totalBytes: 600 * 1024 * 1024,
        downloadedBytes: 300 * 1024 * 1024,
      ),
    );
    await release.future;
    if (cancelled) throw StateError('cancelled');
    downloadedFile = expectedFilename;
    downloadedSha256 = expectedSha256;
    return '/models/$expectedFilename';
  }
}

class _MemoryStorage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }
}

class _NoopModelManager extends ModelManagerNotifier {
  int scans = 0;

  @override
  Future<void> scanLocalModels() async {
    scans++;
  }
}

const _profile = DeviceHardwareProfile(
  totalRamGB: 8,
  availableRamGB: 4,
  cpuArchitecture: 'arm64-v8a',
  cpuCores: 8,
  hasGpuAcceleration: null,
  availableStorageGB: 40,
  thermalState: null,
);

Future<void> _pump(
  WidgetTester tester, {
  required ModelStoreService store,
  required ModelDownloadService downloads,
  required _MemoryStorage storage,
  required void Function(String route) onFinishTo,
  double textScale = 1,
  _NoopModelManager? manager,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        modelStoreServiceProvider.overrideWithValue(store),
        modelDownloadServiceProvider.overrideWithValue(downloads),
        storageServiceProvider.overrideWithValue(storage),
        deviceHardwareProfileProvider.overrideWith((ref) async => _profile),
        modelManagerProvider.overrideWith(() => manager ?? _NoopModelManager()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 640),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: FirstModelSetupPage(onFinishTo: onFinishTo),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('lists device-aware options only after the user asks',
      (tester) async {
    final store = _ForbiddenStore();
    await _pump(
      tester,
      store: store,
      downloads: _FakeDownloads(),
      storage: _MemoryStorage(),
      onFinishTo: (_) {},
    );

    expect(find.text('Find models'), findsOneWidget);
    expect(find.text('Qwen3 0.6B'), findsNothing,
        reason: 'nothing is listed before the explicit action');

    await tester.tap(find.text('Find models'));
    await tester.pumpAndSettle();

    expect(find.text('Qwen3 0.6B'), findsOneWidget);
    expect(find.textContaining('This device: 8.0 GB RAM'), findsOneWidget);
    expect(find.textContaining('not yet load-tested'), findsWidgets);
    expect(store.calls, 0,
        reason: 'the built-in list must not depend on the remote catalog');
  });

  testWidgets('works while the remote catalog is down', (tester) async {
    final store = _ForbiddenStore();
    await _pump(
      tester,
      store: store,
      downloads: _FakeDownloads(),
      storage: _MemoryStorage(),
      onFinishTo: (_) {},
    );
    await tester.tap(find.text('Find models'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load models'), findsNothing);
    expect(find.byTooltip('Download Qwen3 0.6B'), findsOneWidget);
    expect(find.text('Decide later'), findsOneWidget);
  });

  testWidgets('download shows progress, installs and sets the default model',
      (tester) async {
    final downloads = _FakeDownloads();
    final storage = _MemoryStorage();
    final manager = _NoopModelManager();
    await _pump(
      tester,
      store: _ForbiddenStore(),
      downloads: downloads,
      storage: storage,
      onFinishTo: (_) {},
      manager: manager,
    );
    final scansBefore = manager.scans;
    await tester.tap(find.text('Find models'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Download Qwen3 0.6B'));
    await tester.pumpAndSettle();
    expect(find.text('Download Qwen3 0.6B?'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(GlassDialog),
        matching: find.textContaining('Apache-2.0'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Download'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Downloading Qwen3 0.6B'), findsOneWidget);
    expect(find.textContaining('300 of 600 MB'), findsOneWidget);
    expect(find.text('Cancel download'), findsOneWidget);

    downloads.release.complete();
    await tester.pumpAndSettle();

    expect(find.text('Qwen3 0.6B is ready'), findsOneWidget);
    expect(downloads.downloadedFile, 'Qwen3-0.6B-Q4_K_M.gguf');
    expect(downloads.downloadedSha256, hasLength(64),
        reason: 'the download must be verified against a pinned SHA-256');
    expect(storage.values[AppConstants.defaultModelKey], 'qwen3-0.6b-q4_k_m');
    expect(manager.scans - scansBefore, greaterThanOrEqualTo(1),
        reason: 'installed models must be rescanned after the install');
  });

  testWidgets('cancelling returns to the list with nothing installed',
      (tester) async {
    final downloads = _FakeDownloads();
    final storage = _MemoryStorage();
    await _pump(
      tester,
      store: _ForbiddenStore(),
      downloads: downloads,
      storage: storage,
      onFinishTo: (_) {},
    );
    await tester.tap(find.text('Find models'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Download Qwen3 0.6B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Cancel download'));
    await tester.pumpAndSettle();

    expect(find.text('Qwen3 0.6B is ready'), findsNothing);
    expect(find.textContaining('did not finish'), findsOneWidget);
    expect(storage.values.containsKey(AppConstants.defaultModelKey), isFalse);
    expect(downloads.cancelled, isTrue);
  });

  testWidgets('alternative paths report their route', (tester) async {
    final routes = <String>[];
    await _pump(
      tester,
      store: _ForbiddenStore(),
      downloads: _FakeDownloads(),
      storage: _MemoryStorage(),
      onFinishTo: routes.add,
    );
    await tester.tap(find.text('Use my own Ollama or compatible server'));
    await tester.tap(find.text('Import a GGUF file I already have'));
    await tester.tap(find.text('Decide later'));
    expect(routes, [
      '/settings/privacy-network',
      '/settings/local-models',
      '/chat',
    ]);
  });

  testWidgets('fits 360 x 640 at 130% text scale without overflow',
      (tester) async {
    await _pump(
      tester,
      store: _ForbiddenStore(),
      downloads: _FakeDownloads(),
      storage: _MemoryStorage(),
      onFinishTo: (_) {},
      textScale: 1.3,
    );
    await tester.tap(find.text('Find models'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Qwen3 0.6B'), findsOneWidget);
  });
}
