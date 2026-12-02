import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/build_config.dart';
import 'device_spec_service.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';

/// Lifecycle status events emitted while preparing and installing an OTA APK.
enum UpdateInstallStatus {
  checkingPermission,
  permissionRequired,
  downloading,
  verifying,
  installing,
  installed,
  canceled,
  downloadError,
  checksumError,
  installationError,
}

/// Progress or terminal state from [UpdateService.downloadAndInstallUpdate].
class UpdateInstallEvent {
  const UpdateInstallEvent({
    required this.status,
    this.progress,
    this.downloadedBytes,
    this.totalBytes,
    this.message,
    this.apkPath,
  });

  final UpdateInstallStatus status;
  final double? progress;
  final int? downloadedBytes;
  final int? totalBytes;
  final String? message;
  final String? apkPath;

  bool get isError =>
      status == UpdateInstallStatus.downloadError ||
      status == UpdateInstallStatus.checksumError ||
      status == UpdateInstallStatus.installationError;
}

/// Result returned when handing an APK off to Android's package installer.
class UpdateInstallResult {
  const UpdateInstallResult({
    required this.status,
    this.message,
  });

  final UpdateInstallStatus status;
  final String? message;
}

/// Cooperative cancellation token for in-app update downloads.
class UpdateCancelToken {
  bool _isCanceled = false;
  VoidCallback? _onCancel;

  bool get isCanceled => _isCanceled;

  void cancel() {
    if (_isCanceled) return;
    _isCanceled = true;
    _onCancel?.call();
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? digest;

  @override
  void add(Digest data) {
    digest = data;
  }

  @override
  void close() {}
}

/// Model representing a GitHub release.
class AppRelease {
  final String tagName;
  final String version;
  final String name;
  final String body;
  final String? apkDownloadUrl;
  final String? apkFilename;
  final String? checksumDownloadUrl;
  final String? apkSha256;
  final DateTime publishedAt;

  AppRelease({
    required this.tagName,
    required this.version,
    required this.name,
    required this.body,
    this.apkDownloadUrl,
    this.apkFilename,
    this.checksumDownloadUrl,
    this.apkSha256,
    required this.publishedAt,
  });

  factory AppRelease.fromJson(
    Map<String, dynamic> json, {
    String? preferredAbi,
  }) {
    String? apkUrl;
    String? apkFilename;
    String? checksumUrl;
    final apkAssets = <({String name, String url})>[];
    final assets = json['assets'] as List<dynamic>?;
    if (assets != null && assets.isNotEmpty) {
      for (final asset in assets) {
        final name = asset['name'] as String?;
        final url = asset['browser_download_url'] as String?;
        if (name != null && url != null && name.endsWith('.apk')) {
          apkAssets.add((name: name, url: url));
        }
        final lower = name?.toLowerCase() ?? '';
        if (lower == 'sha256sums.txt' || lower.endsWith('.sha256')) {
          checksumUrl = url;
        }
      }
    }

    if (apkAssets.isNotEmpty) {
      final abi = preferredAbi?.toLowerCase();
      final chosen = (abi != null && abi.isNotEmpty)
          ? apkAssets
              .where((a) => a.name.toLowerCase().contains(abi))
              .firstOrNull
          : null;
      final arm64Fallback = apkAssets
          .where((a) => a.name.toLowerCase().contains('arm64-v8a'))
          .firstOrNull;
      final picked = chosen ?? arm64Fallback ?? apkAssets.first;
      apkFilename = picked.name;
      apkUrl = picked.url;
    }

    final tagName = json['tag_name'] as String? ?? '';
    final version = tagName.startsWith('v') ? tagName.substring(1) : tagName;

    return AppRelease(
      tagName: tagName,
      version: version,
      name: json['name'] as String? ?? tagName,
      body: json['body'] as String? ?? '',
      apkDownloadUrl: apkUrl,
      apkFilename: apkFilename,
      checksumDownloadUrl: checksumUrl,
      publishedAt: DateTime.parse(json['published_at'] as String),
    );
  }

  AppRelease withApkSha256(String checksum) => AppRelease(
        tagName: tagName,
        version: version,
        name: name,
        body: body,
        apkDownloadUrl: apkDownloadUrl,
        apkFilename: apkFilename,
        checksumDownloadUrl: checksumDownloadUrl,
        apkSha256: checksum,
        publishedAt: publishedAt,
      );

  /// Check if this release is newer than the current app version.
  bool isNewerThan(String currentVersion) {
    try {
      final current = _parseVersion(currentVersion);
      final release = _parseVersion(version);

      for (int i = 0; i < 3; i++) {
        if (release[i] > current[i]) return true;
        if (release[i] < current[i]) return false;
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error comparing versions: $e');
      }
      return false;
    }
  }

  List<int> _parseVersion(String version) {
    final parts = version.split('.');
    return [
      parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0,
      parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      parts.length > 2 ? int.tryParse(parts[2].split('+').first) ?? 0 : 0,
    ];
  }
}

/// Result of an update check.
class UpdateCheckResult {
  final bool updateAvailable;
  final AppRelease? release;
  final String? error;

  UpdateCheckResult({required this.updateAvailable, this.release, this.error});
}

/// Service to handle GitHub release discovery, SHA-256 verification, and
/// Android package installation.
class UpdateService {
  static const String _githubRepo = 'blorpleapp/blorple';
  static const String _releasesApiUrl =
      'https://api.github.com/repos/$_githubRepo/releases/latest';
  static const String _lastUpdateCheckKey = 'last_update_check';
  static const String _dismissedVersionKey = 'dismissed_update_version';
  static const MethodChannel _updaterChannel =
      MethodChannel('pocketllm_lite/updater');

  static final UpdateService _instance = UpdateService._internal();
  factory UpdateService() => _instance;

  UpdateService._internal()
      : _network = NetworkGateway(),
        _supportDirProvider = null,
        _canInstallCheck = null,
        _openInstallSettings = null,
        _invokeInstaller = null,
        _platformIsAndroidOverride = null;

  @visibleForTesting
  UpdateService.forTesting({
    NetworkGateway? network,
    Future<Directory> Function()? supportDirProvider,
    Future<bool> Function()? canInstallCheck,
    Future<void> Function()? openInstallSettings,
    Future<UpdateInstallResult> Function(String apkPath)? invokeInstaller,
    bool? platformIsAndroidOverride,
  })  : _network = network ?? NetworkGateway(),
        _supportDirProvider = supportDirProvider,
        _canInstallCheck = canInstallCheck,
        _openInstallSettings = openInstallSettings,
        _invokeInstaller = invokeInstaller,
        _platformIsAndroidOverride = platformIsAndroidOverride;

  final NetworkGateway _network;
  final Future<Directory> Function()? _supportDirProvider;
  final Future<bool> Function()? _canInstallCheck;
  final Future<void> Function()? _openInstallSettings;
  final Future<UpdateInstallResult> Function(String apkPath)? _invokeInstaller;
  final bool? _platformIsAndroidOverride;

  bool get _isAndroid => _platformIsAndroidOverride ?? Platform.isAndroid;

  /// Check if auto-update is enabled (disabled by default).
  Future<bool> isAutoUpdateEnabled() async =>
      NetworkPolicyService().isAutoUpdateCheckEnabled;

  /// Set auto-update preference.
  Future<void> setAutoUpdateEnabled(bool enabled) =>
      NetworkPolicyService().setAutoUpdateCheckEnabled(enabled);

  /// Get the dismissed version (if user dismissed an update notification).
  Future<String?> getDismissedVersion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_dismissedVersionKey);
  }

  /// Set dismissed version to avoid showing the same update again.
  Future<void> setDismissedVersion(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dismissedVersionKey, version);
  }

  /// Clear dismissed version (called when user wants to see updates again).
  Future<void> clearDismissedVersion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dismissedVersionKey);
  }

  /// Get the last update check time.
  Future<DateTime?> getLastUpdateCheck() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_lastUpdateCheckKey);
    return timestamp != null
        ? DateTime.fromMillisecondsSinceEpoch(timestamp)
        : null;
  }

  /// Check whether Android allows this app to request package installation.
  Future<bool> canRequestPackageInstalls() async {
    if (_canInstallCheck != null) {
      return _canInstallCheck();
    }
    if (!Platform.isAndroid) return true;
    try {
      final allowed =
          await _updaterChannel.invokeMethod<bool>('canRequestPackageInstalls');
      return allowed ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens Android's `"Install unknown apps"` settings screen for this package.
  Future<void> openInstallUnknownAppsSettings() async {
    if (_openInstallSettings != null) {
      await _openInstallSettings();
      return;
    }
    if (!Platform.isAndroid) return;
    try {
      await _updaterChannel.invokeMethod<bool>('openUnknownAppSourcesSettings');
    } catch (_) {}
  }

  /// Re-verifies [apkPath] against [expectedSha256] and launches the system
  /// Android Package Installer.
  Future<UpdateInstallResult> installVerifiedApk(
    String apkPath, {
    required String expectedSha256,
  }) async {
    final normalizedExpected = expectedSha256.trim().toLowerCase();
    final file = File(apkPath);
    if (!await file.exists()) {
      return const UpdateInstallResult(
        status: UpdateInstallStatus.downloadError,
        message: 'Downloaded update file no longer exists.',
      );
    }

    final actualSha256 = await _computeFileSha256(file);
    if (actualSha256 != normalizedExpected) {
      try {
        await file.delete();
      } catch (_) {}
      return const UpdateInstallResult(
        status: UpdateInstallStatus.checksumError,
        message: 'Update verification failed. Deleted corrupted APK.',
      );
    }

    if (_isAndroid && !(await canRequestPackageInstalls())) {
      return const UpdateInstallResult(
        status: UpdateInstallStatus.permissionRequired,
        message: 'Allow "Install unknown apps" to install the verified update.',
      );
    }

    return _launchNativeInstaller(file.path);
  }

  Future<UpdateInstallResult> _launchNativeInstaller(String apkPath) async {
    if (_invokeInstaller != null) {
      return _invokeInstaller(apkPath);
    }

    if (!Platform.isAndroid) {
      return const UpdateInstallResult(
        status: UpdateInstallStatus.installationError,
        message: 'In-app APK installation is supported on Android only.',
      );
    }

    try {
      final raw = await _updaterChannel.invokeMapMethod<String, dynamic>(
        'installApk',
        {'path': apkPath},
      );
      final status = raw?['status']?.toString();
      final message = raw?['message']?.toString();
      switch (status) {
        case 'installed':
          return const UpdateInstallResult(
            status: UpdateInstallStatus.installed,
            message: 'Update installed.',
          );
        case 'canceled':
          return const UpdateInstallResult(
            status: UpdateInstallStatus.canceled,
            message: 'Installation canceled.',
          );
        case 'permission_required':
          return const UpdateInstallResult(
            status: UpdateInstallStatus.permissionRequired,
            message: 'Allow "Install unknown apps" in Android Settings.',
          );
        default:
          return UpdateInstallResult(
            status: UpdateInstallStatus.installationError,
            message: message ?? 'Android package installer failed.',
          );
      }
    } on PlatformException catch (e) {
      return UpdateInstallResult(
        status: UpdateInstallStatus.installationError,
        message: e.message ?? 'Could not launch Android installer.',
      );
    }
  }

  /// Check for updates from GitHub releases.
  Future<UpdateCheckResult> checkForUpdates({bool force = false}) async {
    if (!BuildConfig.updaterAvailable) {
      return UpdateCheckResult(updateAvailable: false);
    }
    try {
      if (!force) {
        final autoUpdateEnabled = await isAutoUpdateEnabled();
        if (!autoUpdateEnabled) {
          return UpdateCheckResult(updateAvailable: false);
        }
      }

      final uri = Uri.parse(_releasesApiUrl);
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      if (kDebugMode) {
        debugPrint('Current app version: $currentVersion');
      }

      final response = await _network.get(
        uri,
        purpose: force
            ? ConnectionPurpose.manualUpdateCheck
            : ConnectionPurpose.updateCheck,
        trigger: force ? 'manual_update_check' : 'auto_update_check',
        infoSent: 'App version and standard HTTP headers; no user content',
        headers: {'Accept': 'application/vnd.github.v3+json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return UpdateCheckResult(
          updateAvailable: false,
          error: 'Failed to fetch releases: ${response.statusCode}',
        );
      }

      final preferredAbi = await _detectDeviceAbi();
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      var release = AppRelease.fromJson(json, preferredAbi: preferredAbi);
      release = await _resolveChecksum(release, manual: force);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastUpdateCheckKey,
        DateTime.now().millisecondsSinceEpoch,
      );

      if (release.isNewerThan(currentVersion)) {
        final dismissedVersion = await getDismissedVersion();
        if (!force && dismissedVersion == release.version) {
          if (kDebugMode) {
            debugPrint('Update ${release.version} was previously dismissed');
          }
          return UpdateCheckResult(updateAvailable: false);
        }

        if (kDebugMode) {
          debugPrint('New version available: ${release.version}');
        }

        return UpdateCheckResult(updateAvailable: true, release: release);
      }

      if (kDebugMode) {
        debugPrint('No update available. Latest: ${release.version}');
      }

      return UpdateCheckResult(updateAvailable: false);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking for updates: $e');
      }
      return UpdateCheckResult(updateAvailable: false, error: e.toString());
    }
  }

  Future<AppRelease> _resolveChecksum(
    AppRelease release, {
    required bool manual,
  }) async {
    final checksumUrl = release.checksumDownloadUrl;
    final filename = release.apkFilename;
    if (checksumUrl == null || filename == null) return release;
    final response = await _network.get(
      Uri.parse(checksumUrl),
      purpose: manual
          ? ConnectionPurpose.manualUpdateCheck
          : ConnectionPurpose.updateCheck,
      trigger: 'release_checksum_verification',
      infoSent: 'Requested checksum asset; no user content',
      headers: {'Accept': 'text/plain'},
    ).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return release;
    final match = RegExp(
      '^([a-fA-F0-9]{64})\\s+\\*?${RegExp.escape(filename)}\\s*\$',
      multiLine: true,
    ).firstMatch(response.body);
    return match == null ? release : release.withApkSha256(match.group(1)!);
  }

  /// Downloads, verifies (SHA-256), and triggers Android installation for the
  /// update APK, streaming [UpdateInstallEvent] updates throughout.
  Stream<UpdateInstallEvent> downloadAndInstallUpdate(
    String downloadUrl, {
    required String? sha256,
    String? filename,
    UpdateCancelToken? cancelToken,
  }) {
    final checksum = sha256?.trim().toLowerCase();
    if (checksum == null || !RegExp(r'^[a-f0-9]{64}$').hasMatch(checksum)) {
      return Stream.error(
        StateError(
          'Direct installation is disabled because this release has no '
          'verified APK SHA-256 checksum.',
        ),
      );
    }

    final uri = Uri.parse(downloadUrl);
    final decision = NetworkPolicyService().evaluateConnection(
      uri: uri,
      purpose: ConnectionPurpose.updateDownload,
      trigger: 'user_confirmed_ota_download',
      infoSent: 'Requested APK asset; no user content',
    );
    if (!decision.allowed) {
      return Stream.error(
        NetworkPolicyError(decision.reason ?? 'Update download blocked.'),
      );
    }

    late final StreamController<UpdateInstallEvent> controller;
    StreamSubscription<List<int>>? responseSub;
    IOSink? fileSink;
    File? partFile;
    var finished = false;

    void emitEvent(UpdateInstallEvent event) {
      if (!controller.isClosed) {
        controller.add(event);
      }
    }

    Future<void> cleanupResources({bool deletePart = false}) async {
      cancelToken?._onCancel = null;
      await responseSub?.cancel();
      responseSub = null;
      try {
        await fileSink?.flush();
      } catch (_) {}
      try {
        await fileSink?.close();
      } catch (_) {}
      fileSink = null;
      if (deletePart && partFile != null) {
        try {
          if (await partFile!.exists()) {
            await partFile!.delete();
          }
        } catch (_) {}
      }
    }

    Future<void> finishWithEvent(
      UpdateInstallEvent event, {
      bool deletePart = false,
    }) async {
      if (finished) return;
      finished = true;
      await cleanupResources(deletePart: deletePart);
      emitEvent(event);
      if (!controller.isClosed) {
        await controller.close();
      }
    }

    Future<void> run() async {
      try {
        final supportDir = _supportDirProvider != null
            ? await _supportDirProvider()
            : await getApplicationSupportDirectory();
        final updateDir =
            Directory('${supportDir.path}${Platform.pathSeparator}ota_update');
        await updateDir.create(recursive: true);

        final safeName = _sanitizeApkFilename(filename);
        final finalFile =
            File('${updateDir.path}${Platform.pathSeparator}$safeName');
        partFile = File('${finalFile.path}.part');

        await _purgeStaleUpdateFiles(updateDir, keepPath: finalFile.path);

        if (cancelToken?.isCanceled == true) {
          await finishWithEvent(
            const UpdateInstallEvent(
              status: UpdateInstallStatus.canceled,
              message: 'Download was canceled.',
            ),
            deletePart: true,
          );
          return;
        }

        // Reuse an already-downloaded verified APK so permission/cancel retries
        // don't force re-downloading ~150MB.
        var hasVerifiedApk = false;
        if (await finalFile.exists()) {
          emitEvent(
            UpdateInstallEvent(
              status: UpdateInstallStatus.verifying,
              progress: 1.0,
              apkPath: finalFile.path,
              message: 'Checking downloaded update…',
            ),
          );
          if (await _computeFileSha256(finalFile) == checksum) {
            hasVerifiedApk = true;
          } else {
            try {
              await finalFile.delete();
            } catch (_) {}
          }
        }

        if (!hasVerifiedApk) {
          emitEvent(
            const UpdateInstallEvent(
              status: UpdateInstallStatus.downloading,
              progress: 0.0,
              downloadedBytes: 0,
              message: 'Starting download…',
            ),
          );

          final streamedResponse = await _network.getStream(
            uri,
            purpose: ConnectionPurpose.updateDownload,
            trigger: 'user_confirmed_ota_download',
            infoSent: 'Requested APK asset; no user content',
            headers: const {
              'Accept': 'application/vnd.android.package-archive'
            },
          );

          if (streamedResponse.statusCode < 200 ||
              streamedResponse.statusCode >= 300) {
            try {
              await streamedResponse.stream.drain<void>();
            } catch (_) {}
            await finishWithEvent(
              UpdateInstallEvent(
                status: UpdateInstallStatus.downloadError,
                message:
                    'Download failed with HTTP ${streamedResponse.statusCode}.',
              ),
              deletePart: true,
            );
            return;
          }

          if (await partFile!.exists()) {
            await partFile!.delete();
          }

          final totalBytes = (streamedResponse.contentLength != null &&
                  streamedResponse.contentLength! > 0)
              ? streamedResponse.contentLength
              : null;

          final digestSink = _DigestSink();
          final hashInput = cryptoSha256.startChunkedConversion(digestSink);
          fileSink = partFile!.openWrite();

          var downloadedBytes = 0;
          var lastEmitMs = 0;
          final completer = Completer<void>();

          cancelToken?._onCancel = () {
            if (!completer.isCompleted) {
              completer.complete();
            }
          };

          responseSub = streamedResponse.stream.listen(
            (chunk) {
              if (cancelToken?.isCanceled == true || finished) return;
              fileSink?.add(chunk);
              hashInput.add(chunk);
              downloadedBytes += chunk.length;

              final nowMs = DateTime.now().millisecondsSinceEpoch;
              final isDone =
                  totalBytes != null && downloadedBytes >= totalBytes;
              if (isDone || nowMs - lastEmitMs >= 100) {
                lastEmitMs = nowMs;
                final progress = totalBytes != null
                    ? (downloadedBytes / totalBytes).clamp(0.0, 1.0)
                    : null;
                emitEvent(
                  UpdateInstallEvent(
                    status: UpdateInstallStatus.downloading,
                    progress: progress,
                    downloadedBytes: downloadedBytes,
                    totalBytes: totalBytes,
                  ),
                );
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!completer.isCompleted) {
                completer.completeError(error, stackTrace);
              }
            },
            onDone: () {
              if (!completer.isCompleted) {
                completer.complete();
              }
            },
            cancelOnError: true,
          );

          await completer.future;

          if (cancelToken?.isCanceled == true) {
            hashInput.close();
            await finishWithEvent(
              const UpdateInstallEvent(
                status: UpdateInstallStatus.canceled,
                message: 'Download was canceled.',
              ),
              deletePart: true,
            );
            return;
          }

          await responseSub?.cancel();
          responseSub = null;
          cancelToken?._onCancel = null;

          await fileSink?.flush();
          await fileSink?.close();
          fileSink = null;

          emitEvent(
            UpdateInstallEvent(
              status: UpdateInstallStatus.verifying,
              progress: 1.0,
              downloadedBytes: downloadedBytes,
              totalBytes: totalBytes,
              message: 'Verifying SHA-256 signature…',
            ),
          );

          hashInput.close();
          final actualDigest = digestSink.digest?.toString().toLowerCase();
          if (actualDigest != checksum) {
            await finishWithEvent(
              const UpdateInstallEvent(
                status: UpdateInstallStatus.checksumError,
                message:
                    'File verification failed (SHA-256 mismatch). Please try again.',
              ),
              deletePart: true,
            );
            return;
          }

          if (await finalFile.exists()) {
            await finalFile.delete();
          }
          await partFile!.rename(finalFile.path);
          partFile = null;
        }

        if (_isAndroid && !(await canRequestPackageInstalls())) {
          await finishWithEvent(
            UpdateInstallEvent(
              status: UpdateInstallStatus.permissionRequired,
              progress: 1.0,
              apkPath: finalFile.path,
              message:
                  'Allow "Install unknown apps" for Blorple to install the verified update.',
            ),
          );
          return;
        }

        emitEvent(
          UpdateInstallEvent(
            status: UpdateInstallStatus.installing,
            progress: 1.0,
            apkPath: finalFile.path,
            message: 'Opening Android installer…',
          ),
        );

        final installResult = await _launchNativeInstaller(finalFile.path);
        await finishWithEvent(
          UpdateInstallEvent(
            status: installResult.status,
            progress: 1.0,
            apkPath: finalFile.path,
            message: installResult.message,
          ),
        );
      } catch (e) {
        if (cancelToken?.isCanceled == true) {
          await finishWithEvent(
            const UpdateInstallEvent(
              status: UpdateInstallStatus.canceled,
              message: 'Download was canceled.',
            ),
            deletePart: true,
          );
          return;
        }
        await finishWithEvent(
          UpdateInstallEvent(
            status: UpdateInstallStatus.downloadError,
            message: e.toString(),
          ),
          deletePart: true,
        );
      }
    }

    controller = StreamController<UpdateInstallEvent>(
      onListen: () {
        unawaited(run());
      },
      onCancel: () {
        cancelToken?.cancel();
        unawaited(cleanupResources(deletePart: true));
      },
    );

    return controller.stream;
  }

  static Hash get cryptoSha256 => sha256;

  String _sanitizeApkFilename(String? raw) {
    final base = (raw ?? '').split(RegExp(r'[/\\]')).last.trim();
    final cleaned = base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (cleaned.isEmpty) return 'blorple_update.apk';
    return cleaned.toLowerCase().endsWith('.apk') ? cleaned : '$cleaned.apk';
  }

  Future<void> _purgeStaleUpdateFiles(
    Directory updateDir, {
    required String keepPath,
  }) async {
    try {
      await for (final entity in updateDir.list()) {
        if (entity is File && entity.path != keepPath) {
          await entity.delete();
        }
      }
    } catch (_) {}
  }

  Future<String> _computeFileSha256(File file) async {
    final sink = _DigestSink();
    final hashInput = cryptoSha256.startChunkedConversion(sink);
    await for (final chunk in file.openRead()) {
      hashInput.add(chunk);
    }
    hashInput.close();
    return sink.digest?.toString().toLowerCase() ?? '';
  }

  /// Get the GitHub releases page URL for manual download.
  String getReleasesPageUrl() {
    return 'https://github.com/$_githubRepo/releases';
  }

  /// Get direct download URL for latest release.
  String getLatestReleaseUrl() {
    return 'https://github.com/$_githubRepo/releases/latest';
  }

  Future<String> _detectDeviceAbi() async {
    try {
      final profile = await DeviceSpecService().getHardwareProfile();
      final arch = profile.cpuArchitecture.toLowerCase();
      if (arch.contains('x86_64') || arch.contains('amd64')) return 'x86_64';
      if (arch.contains('armeabi') || arch == 'arm' || arch.contains('armv7')) {
        return 'armeabi-v7a';
      }
    } catch (_) {}
    return 'arm64-v8a';
  }

  /// Shows an OS local notification when a new GitHub release is detected.
  Future<void> notifyUpdateAvailable(AppRelease release) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('launcher_icon'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      final ready = await plugin.initialize(initSettings);
      if (ready == false) return;
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'pocketllm_updates',
          'App Updates',
          channelDescription:
              'Notifications when a new GitHub release is ready',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await plugin.show(
        release.version.hashCode & 0x7fffffff,
        'Blorple v${release.version} is available',
        'Open the app to download and install the verified update.',
        details,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Update notification skipped: $e');
      }
    }
  }
}
