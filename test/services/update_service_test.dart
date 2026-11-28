import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/update_service.dart';

class _UpdatePolicyStorage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this._handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      _handler;
  int requestCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requestCount++;
    return _handler(request);
  }
}

void main() {
  late _UpdatePolicyStorage storage;

  setUp(() {
    storage = _UpdatePolicyStorage();
    NetworkPolicyService().init(storage);
  });

  test('release metadata pairs APK with a published checksum asset', () {
    final release = AppRelease.fromJson({
      'tag_name': 'v1.0.36',
      'name': 'PocketLLM Lite 1.0.36',
      'body': 'Verified release',
      'published_at': '2026-08-25T12:00:00Z',
      'assets': [
        {
          'name': 'PocketLLM-Lite-v1.0.36-android.apk',
          'browser_download_url': 'https://example.test/release.apk',
        },
        {
          'name': 'SHA256SUMS.txt',
          'browser_download_url': 'https://example.test/SHA256SUMS.txt',
        },
      ],
    });

    expect(release.version, '1.0.36');
    expect(release.apkFilename, 'PocketLLM-Lite-v1.0.36-android.apk');
    expect(release.apkDownloadUrl, 'https://example.test/release.apk');
    expect(
      release.checksumDownloadUrl,
      'https://example.test/SHA256SUMS.txt',
    );
    expect(release.apkSha256, isNull);
    expect(release.isNewerThan('1.0.35'), isTrue);
    expect(release.isNewerThan('1.0.36'), isFalse);
  });

  test('release metadata prefers matching split-ABI APK asset', () {
    final release = AppRelease.fromJson(
      {
        'tag_name': 'v1.0.52',
        'name': 'PocketLLM Lite 1.0.52',
        'body': 'Split APKs',
        'published_at': '2026-11-28T05:00:00Z',
        'assets': [
          {
            'name': 'PocketLLM-Lite-v1.0.52-armeabi-v7a.apk',
            'browser_download_url': 'https://example.test/v7a.apk',
          },
          {
            'name': 'PocketLLM-Lite-v1.0.52-arm64-v8a.apk',
            'browser_download_url': 'https://example.test/arm64.apk',
          },
          {
            'name': 'PocketLLM-Lite-v1.0.52-x86_64.apk',
            'browser_download_url': 'https://example.test/x86_64.apk',
          },
          {
            'name': 'SHA256SUMS.txt',
            'browser_download_url': 'https://example.test/SHA256SUMS.txt',
          },
        ],
      },
      preferredAbi: 'arm64-v8a',
    );

    expect(release.apkFilename, 'PocketLLM-Lite-v1.0.52-arm64-v8a.apk');
    expect(release.apkDownloadUrl, 'https://example.test/arm64.apk');
  });

  test('direct installation fails closed without a valid SHA-256', () async {
    final stream = UpdateService().downloadAndInstallUpdate(
      'https://example.test/release.apk',
      sha256: null,
    );

    await expectLater(
      stream,
      emitsError(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('no verified APK SHA-256'),
        ),
      ),
    );
  });

  test('streaming download verifies SHA-256 and invokes native installer',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('pocketllm_ota_ok_');
    addTearDown(() => tempDir.delete(recursive: true));

    final payload = List<int>.generate(4096, (i) => i % 251);
    final digest = sha256.convert(payload).toString();
    String? installedPath;

    final client = _FakeHttpClient((_) async {
      return http.StreamedResponse(
        Stream<List<int>>.fromIterable([
          payload.sublist(0, 1500),
          payload.sublist(1500),
        ]),
        200,
        contentLength: payload.length,
      );
    });

    final service = UpdateService.forTesting(
      network: NetworkGateway(client: client),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => true,
      invokeInstaller: (path) async {
        installedPath = path;
        return const UpdateInstallResult(
          status: UpdateInstallStatus.installed,
          message: 'Done',
        );
      },
    );

    final events = await service
        .downloadAndInstallUpdate(
          'https://github.com/PocketLLM/pocketllm-lite/releases/download/v1.0.53/app.apk',
          sha256: digest,
          filename: 'PocketLLM-Lite-v1.0.53-arm64-v8a.apk',
        )
        .toList();

    expect(
        events.any((e) => e.status == UpdateInstallStatus.downloading), isTrue);
    expect(
        events.any((e) => e.status == UpdateInstallStatus.verifying), isTrue);
    expect(
        events.any((e) => e.status == UpdateInstallStatus.installing), isTrue);
    expect(events.last.status, UpdateInstallStatus.installed);
    expect(installedPath, isNotNull);
    expect(File(installedPath!).existsSync(), isTrue);
  });

  test('checksum mismatch deletes partial file and skips installer', () async {
    final tempDir = await Directory.systemTemp.createTemp('pocketllm_ota_bad_');
    addTearDown(() => tempDir.delete(recursive: true));

    var installerCalled = false;
    final payload = List<int>.generate(512, (i) => i % 97);
    final wrongDigest = '0' * 64;

    final client = _FakeHttpClient((_) async {
      return http.StreamedResponse(
        Stream<List<int>>.value(payload),
        200,
        contentLength: payload.length,
      );
    });

    final service = UpdateService.forTesting(
      network: NetworkGateway(client: client),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => true,
      invokeInstaller: (_) async {
        installerCalled = true;
        return const UpdateInstallResult(status: UpdateInstallStatus.installed);
      },
    );

    final events = await service
        .downloadAndInstallUpdate(
          'https://example.test/bad.apk',
          sha256: wrongDigest,
          filename: 'bad.apk',
        )
        .toList();

    expect(events.last.status, UpdateInstallStatus.checksumError);
    expect(installerCalled, isFalse);
    final remaining = tempDir.listSync(recursive: true).whereType<File>();
    expect(remaining, isEmpty);
  });

  test('permissionRequired keeps verified APK and skips re-download on retry',
      () async {
    final tempDir =
        await Directory.systemTemp.createTemp('pocketllm_ota_perm_');
    addTearDown(() => tempDir.delete(recursive: true));

    final payload = List<int>.generate(1024, (i) => (i * 7) % 256);
    final digest = sha256.convert(payload).toString();
    var allowInstall = false;
    String? installedPath;

    final client = _FakeHttpClient((_) async {
      return http.StreamedResponse(
        Stream<List<int>>.value(payload),
        200,
        contentLength: payload.length,
      );
    });

    final service = UpdateService.forTesting(
      network: NetworkGateway(client: client),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => allowInstall,
      invokeInstaller: (path) async {
        installedPath = path;
        return const UpdateInstallResult(status: UpdateInstallStatus.installed);
      },
    );

    final firstEvents = await service
        .downloadAndInstallUpdate(
          'https://example.test/app.apk',
          sha256: digest,
          filename: 'app.apk',
        )
        .toList();

    expect(firstEvents.last.status, UpdateInstallStatus.permissionRequired);
    expect(firstEvents.last.apkPath, isNotNull);
    expect(File(firstEvents.last.apkPath!).existsSync(), isTrue);
    expect(client.requestCount, 1);

    allowInstall = true;
    final secondEvents = await service
        .downloadAndInstallUpdate(
          'https://example.test/app.apk',
          sha256: digest,
          filename: 'app.apk',
        )
        .toList();

    expect(client.requestCount, 1);
    expect(secondEvents.last.status, UpdateInstallStatus.installed);
    expect(installedPath, firstEvents.last.apkPath);
  });

  test('cancellation aborts stream, removes part file, and emits canceled',
      () async {
    final tempDir =
        await Directory.systemTemp.createTemp('pocketllm_ota_cancel_');
    addTearDown(() => tempDir.delete(recursive: true));

    final cancelToken = UpdateCancelToken();
    final chunkController = StreamController<List<int>>();

    final client = _FakeHttpClient((_) async {
      return http.StreamedResponse(
        chunkController.stream,
        200,
        contentLength: 10000,
      );
    });

    final service = UpdateService.forTesting(
      network: NetworkGateway(client: client),
      supportDirProvider: () async => tempDir,
      platformIsAndroidOverride: true,
      canInstallCheck: () async => true,
    );

    final futureEvents = service
        .downloadAndInstallUpdate(
          'https://example.test/cancel.apk',
          sha256: 'a' * 64,
          filename: 'cancel.apk',
          cancelToken: cancelToken,
        )
        .toList();

    chunkController.add(List<int>.filled(256, 1));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    cancelToken.cancel();

    final events = await futureEvents;
    expect(events.last.status, UpdateInstallStatus.canceled);
    final files = tempDir.listSync(recursive: true).whereType<File>();
    expect(files, isEmpty);
  });

  test('NetworkGateway.getStream blocks Strict Offline and insecure redirects',
      () async {
    storage.values[AppConstants.strictOfflineModeKey] = true;
    final offlineClient = _FakeHttpClient((_) async {
      throw StateError('Should not execute request when Strict Offline');
    });
    final offlineGateway = NetworkGateway(client: offlineClient);

    await expectLater(
      offlineGateway.getStream(
        Uri.parse('https://example.test/update.apk'),
        purpose: ConnectionPurpose.updateDownload,
        trigger: 'test',
        infoSent: 'none',
      ),
      throwsA(isA<NetworkPolicyError>()),
    );
    expect(offlineClient.requestCount, 0);

    storage.values[AppConstants.strictOfflineModeKey] = false;
    final redirectClient = _FakeHttpClient((_) async {
      return http.StreamedResponse(
        const Stream<List<int>>.empty(),
        302,
        headers: {'location': 'http://insecure.example.test/update.apk'},
      );
    });
    final redirectGateway = NetworkGateway(client: redirectClient);

    await expectLater(
      redirectGateway.getStream(
        Uri.parse('https://example.test/update.apk'),
        purpose: ConnectionPurpose.updateDownload,
        trigger: 'test',
        infoSent: 'none',
      ),
      throwsA(isA<NetworkPolicyError>()),
    );
  });
}
