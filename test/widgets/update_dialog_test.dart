import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/widgets/update_dialog.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/update_service.dart';

class _TestPolicyStorage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }
}

class _MockStreamClient extends http.BaseClient {
  _MockStreamClient(this._handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}

Future<void> _pumpRealIo(
  WidgetTester tester,
  bool Function() until,
) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump();
    if (until()) return;
  }
}

void main() {
  setUp(() {
    NetworkPolicyService().init(_TestPolicyStorage());
  });

  testWidgets(
      'opens Unknown App Sources settings and auto-resumes download on return',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('pocketllm_dlg_perm_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    final payload = List<int>.generate(2048, (i) => i % 251);
    final digest = sha256.convert(payload).toString();
    var canInstall = false;
    var openedSettings = false;
    String? installedApk;

    final service = UpdateService.forTesting(
      network: NetworkGateway(
        client: _MockStreamClient(
          (_) async => http.StreamedResponse(
            Stream<List<int>>.value(payload),
            200,
            contentLength: payload.length,
          ),
        ),
      ),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => canInstall,
      openInstallSettings: () async {
        openedSettings = true;
      },
      invokeInstaller: (apkPath) async {
        installedApk = apkPath;
        return const UpdateInstallResult(status: UpdateInstallStatus.installed);
      },
    );

    final release = AppRelease(
      tagName: 'v1.0.53',
      version: '1.0.53',
      name: 'Blorple v1.0.53',
      body: 'Installer fix',
      apkDownloadUrl: 'https://example.test/v1.0.53.apk',
      apkFilename: 'PocketLLM-Lite-v1.0.53-arm64-v8a.apk',
      apkSha256: digest,
      publishedAt: DateTime(2026, 11, 28),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () =>
                    UpdateDialog.show(context, release, updateService: service),
                child: const Text('Open Update'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Update'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Download & Install'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(openedSettings, isTrue);
    expect(find.text('Allow app install permission'), findsOneWidget);
    expect(installedApk, isNull);

    // User grants permission in Android Settings and returns to app.
    canInstall = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _pumpRealIo(tester, () => installedApk != null);

    expect(installedApk, isNotNull);
  });

  testWidgets(
      'keeps verified APK and offers Install Update retry after installer cancel',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('pocketllm_dlg_retry_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    final payload = List<int>.generate(2048, (i) => (i * 3) % 251);
    final digest = sha256.convert(payload).toString();
    var installerAttempt = 0;

    final service = UpdateService.forTesting(
      network: NetworkGateway(
        client: _MockStreamClient(
          (_) async => http.StreamedResponse(
            Stream<List<int>>.value(payload),
            200,
            contentLength: payload.length,
          ),
        ),
      ),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => true,
      invokeInstaller: (_) async {
        installerAttempt++;
        if (installerAttempt == 1) {
          return const UpdateInstallResult(
            status: UpdateInstallStatus.canceled,
          );
        }
        return const UpdateInstallResult(
          status: UpdateInstallStatus.installed,
        );
      },
    );

    final release = AppRelease(
      tagName: 'v1.0.53',
      version: '1.0.53',
      name: 'Blorple v1.0.53',
      body: 'Installer fix',
      apkDownloadUrl: 'https://example.test/v1.0.53.apk',
      apkFilename: 'PocketLLM-Lite-v1.0.53-arm64-v8a.apk',
      apkSha256: digest,
      publishedAt: DateTime(2026, 11, 28),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () =>
                    UpdateDialog.show(context, release, updateService: service),
                child: const Text('Open Update'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Update'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Download & Install'));
    await _pumpRealIo(tester, () => installerAttempt == 1);

    expect(installerAttempt, 1);
    expect(find.text('Install Update'), findsOneWidget);

    await tester.tap(find.text('Install Update'));
    await _pumpRealIo(tester, () => installerAttempt == 2);

    expect(installerAttempt, 2);
  });

  testWidgets('cancels active inline download via X button', (tester) async {
    final tempDir =
        Directory.systemTemp.createTempSync('pocketllm_dlg_cancel_');
    final streamController = StreamController<List<int>>.broadcast();
    addTearDown(() {
      unawaited(streamController.close());
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    final service = UpdateService.forTesting(
      network: NetworkGateway(
        client: _MockStreamClient(
          (_) async => http.StreamedResponse(
            streamController.stream,
            200,
            contentLength: 10000,
          ),
        ),
      ),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => true,
    );

    final release = AppRelease(
      tagName: 'v1.0.53',
      version: '1.0.53',
      name: 'Blorple v1.0.53',
      body: 'Cancel test',
      apkDownloadUrl: 'https://example.test/v1.0.53.apk',
      apkFilename: 'PocketLLM-Lite-v1.0.53-arm64-v8a.apk',
      apkSha256: 'a' * 64,
      publishedAt: DateTime(2026, 11, 28),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () =>
                    UpdateDialog.show(context, release, updateService: service),
                child: const Text('Open Update'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Update'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Download & Install'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    streamController.add(List<int>.filled(1024, 5));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();

    expect(find.byTooltip('Cancel download'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel download'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Download was canceled.'), findsOneWidget);
    expect(find.text('Download & Install'), findsOneWidget);
  });

  testWidgets(
      'Skip opens Liquid Glass popup with Remind Me Later and Never Mind',
      (tester) async {
    final release = AppRelease(
      tagName: 'v1.0.63',
      version: '1.0.63',
      name: 'Blorple v1.0.63',
      body: 'New Liquid Glass update sheet.',
      apkDownloadUrl: 'https://example.test/v1.0.63.apk',
      apkFilename: 'Blorple-v1.0.63-arm64-v8a.apk',
      apkSha256: 'a' * 64,
      publishedAt: DateTime(2026, 12, 2),
    );
    var dismissed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => UpdateDialog.show(
                  context,
                  release,
                  onDismissed: () => dismissed = true,
                ),
                child: const Text('Open Update'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Update'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Update Available'), findsOneWidget);
    expect(find.text('v1.0.63'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Remind Me Later'), findsOneWidget);
    expect(find.text('Never Mind'), findsOneWidget);

    await tester.tap(find.text('Remind Me Later'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(dismissed, isTrue);
  });
}
