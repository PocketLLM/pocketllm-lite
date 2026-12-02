import 'package:pocketllm_lite/design_system/design_system.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:crypto/crypto.dart';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'network_policy_service.dart';
import 'network_gateway.dart';
import 'model_bundle_validator.dart';
import 'model_storage_service.dart';
import '../core/domain/background_task.dart';
import 'background_task_service.dart';
import 'background_download_platform.dart';
import '../features/model_browser/domain/model_store_model.dart';
import 'keep_alive_service.dart';

class ModelDownloadProgress {
  final double progress;
  final double networkSpeed; // MB/s
  final Duration timeRemaining;
  final int totalBytes;
  final int downloadedBytes;

  const ModelDownloadProgress({
    required this.progress,
    required this.networkSpeed,
    required this.timeRemaining,
    required this.totalBytes,
    required this.downloadedBytes,
  });
}

class ModelDownloadService {
  final Dio _dio;
  final NetworkPolicyService _networkPolicy;
  final BackgroundTaskService? _tasks;
  final ModelStorageService _storage;
  final ProcessKeepAlive _keepAlive;
  final BackgroundDownloadPlatform _background;
  final Map<String, CancelToken> _managedTokens = {};

  ModelDownloadService({
    Dio? dio,
    NetworkPolicyService? networkPolicy,
    BackgroundTaskService? tasks,
    ModelStorageService? storage,
    ProcessKeepAlive? keepAlive,
    BackgroundDownloadPlatform? background,
  })  : _tasks = tasks,
        _background = background ?? MethodChannelBackgroundDownloadPlatform(),
        _keepAlive = keepAlive ?? ProcessKeepAlive.instance,
        _storage = storage ?? ModelStorageService.instance,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 100),
                receiveTimeout: const Duration(minutes: 120),
              ),
            ),
        _networkPolicy = networkPolicy ?? NetworkPolicyService() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Redirects are followed here, not inside the HTTP adapter, so every
          // hop (for example huggingface.co to a CDN) is evaluated by the
          // network policy and appears in the audit log.
          options.followRedirects = false;
          final hop = (options.extra[_redirectHopKey] as int?) ?? 0;
          final decision = _networkPolicy.evaluateConnection(
            uri: options.uri,
            purpose: ConnectionPurpose.modelDownload,
            trigger: hop == 0
                ? 'model_download_transport'
                : 'model_download_redirect_$hop',
            infoSent: 'Requested model file path; no user content',
          );
          if (!decision.allowed) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                error: NetworkPolicyError(
                  decision.reason ?? 'Model download blocked.',
                ),
              ),
            );
            return;
          }
          handler.next(options);
        },
        onResponse: (response, handler) async {
          if (!_isRedirect(response.statusCode)) {
            handler.next(response);
            return;
          }
          try {
            handler.resolve(await _followRedirect(response));
          } on DioException catch (error) {
            handler.reject(error);
          }
        },
        onError: (error, handler) async {
          final response = error.response;
          if (response == null || !_isRedirect(response.statusCode)) {
            handler.next(error);
            return;
          }
          try {
            handler.resolve(await _followRedirect(response));
          } on DioException catch (redirectError) {
            handler.reject(redirectError);
          }
        },
      ),
    );
  }

  static const _redirectHopKey = 'pocketllm_redirect_hop';
  static const _maxRedirects = 5;

  static bool _isRedirect(int? status) =>
      status == 301 ||
      status == 302 ||
      status == 303 ||
      status == 307 ||
      status == 308;

  Future<Response<dynamic>> _followRedirect(Response<dynamic> response) async {
    final request = response.requestOptions;
    final hop = ((request.extra[_redirectHopKey] as int?) ?? 0) + 1;
    DioException failure(String message) => DioException(
          requestOptions: request,
          response: response,
          type: DioExceptionType.badResponse,
          error: NetworkPolicyError(message),
        );
    if (hop > _maxRedirects) {
      throw failure('Model server redirected too many times.');
    }
    final location = response.headers.value('location');
    if (location == null || location.trim().isEmpty) {
      throw failure('Model server sent a redirect without a location.');
    }
    final Uri target;
    try {
      target = request.uri.resolve(location.trim());
    } on FormatException {
      throw failure('Model server sent an invalid redirect location.');
    }
    final scheme = target.scheme.toLowerCase();
    if (scheme != 'https' &&
        !(scheme == 'http' && _networkPolicy.isLoopback(target))) {
      throw failure('Refused a redirect to a non-HTTPS address.');
    }
    final headers = Map<String, dynamic>.from(request.headers);
    if (target.host.toLowerCase() != request.uri.host.toLowerCase()) {
      // Never forward credentials to a different host (signed CDN URLs).
      headers.removeWhere((key, _) {
        final name = key.toLowerCase();
        return name == 'authorization' || name == 'cookie';
      });
    }
    final next = request.copyWith(
      path: target.toString(),
      queryParameters: const <String, dynamic>{},
      headers: headers,
      extra: {...request.extra, _redirectHopKey: hop},
      method: response.statusCode == 303 ? 'GET' : request.method,
    );
    return _dio.fetch<dynamic>(next);
  }

  Future<String> getModelsDirectory() async {
    return (await _storage.getModelDirectory()).path;
  }

  Future<String> downloadManagedBundle({
    required String modelId,
    required String modelName,
    required String url,
    required String archiveFilename,
    required int catalogSizeMb,
    void Function(ModelDownloadProgress progress, String phase)? onProgress,
    void Function(String taskId)? onTaskCreated,
  }) async {
    final modelsRoot = await _storage.getModelDirectory();
    final finalDirectory = Directory(p.join(modelsRoot.path, modelId));
    if (await finalDirectory.exists()) {
      if (await _containsValidModel(finalDirectory)) return finalDirectory.path;
      final quarantine = Directory(
        p.join(
          modelsRoot.path,
          '.quarantine-$modelId-${DateTime.now().millisecondsSinceEpoch}',
        ),
      );
      await finalDirectory.rename(quarantine.path);
    }
    final task = await _tasks?.create(
      type: BackgroundTaskType.modelDownload,
      title: 'Download $modelName',
      phase: 'Checking storage and server',
      source: url,
      destination: finalDirectory.path,
      metadata: {
        'modelId': modelId,
        'archiveFilename': archiveFilename,
        'catalogSizeMb': catalogSizeMb,
        'managedBundle': true,
      },
    );
    final taskId = task?.id ?? 'managed-$modelId';
    onTaskCreated?.call(taskId);
    final cancelToken = CancelToken();
    _managedTokens[taskId] = cancelToken;
    // Keeps the process alive if the user leaves the app mid-download.
    final lease = await _keepAlive.acquire(
      'Downloading $modelName',
      'Starting',
    );
    final reportToCaller = onProgress;
    onProgress = (progress, phase) {
      lease.update(
        '${(progress.progress * 100).clamp(0, 100).round()}% · '
        '${(progress.downloadedBytes / (1024 * 1024)).round()} MB',
        progress: (progress.progress * 100).clamp(0, 100).round(),
      );
      reportToCaller?.call(progress, phase);
    };
    final downloadDirectory = Directory(p.join(modelsRoot.path, '.downloads'));
    final stagingDirectory =
        Directory(p.join(modelsRoot.path, '.stage-$modelId'));
    final partialFile =
        File(p.join(downloadDirectory.path, '$modelId.zip.part'));
    try {
      await downloadDirectory.create(recursive: true);
      if (task != null) {
        await _tasks!.start(task.id, phase: 'Checking storage and server');
      }
      final estimatedBytes = catalogSizeMb * 1024 * 1024;
      final freeBytes = await _storage.getAvailableDiskSpace();
      if (freeBytes < estimatedBytes * 2) {
        throw StateError(
          'Not enough free storage to download and extract this model.',
        );
      }
      final uri = Uri.parse(url);
      final policy = _networkPolicy.evaluateConnection(
        uri: uri,
        purpose: ConnectionPurpose.modelDownload,
        trigger: 'managed_model_bundle_download',
        infoSent: 'Requested catalog model bundle; no user content',
      );
      if (!policy.allowed) {
        throw NetworkPolicyError(policy.reason ?? 'Model download blocked.');
      }
      var supportsResume = false;
      String? validator;
      try {
        final head = await _dio.head<void>(url);
        validator =
            head.headers.value('etag') ?? head.headers.value('last-modified');
        supportsResume =
            head.headers.value('accept-ranges')?.contains('bytes') == true &&
                validator != null;
      } catch (_) {}
      var existing =
          await partialFile.exists() ? await partialFile.length() : 0;
      if (existing > 0 && !supportsResume) {
        await partialFile.delete();
        existing = 0;
      }
      final requestHeaders = <String, String>{};
      if (existing > 0) {
        requestHeaders['Range'] = 'bytes=$existing-';
        requestHeaders['If-Range'] = validator!;
      }
      if (task != null) {
        await _tasks!.report(
          task.id,
          phase: existing > 0 ? 'Resuming bundle' : 'Downloading bundle',
          completedUnits: existing,
          metadata: {
            'partialPath': partialFile.path,
            'resumeSupported': supportsResume,
            if (validator != null) 'validator': validator,
          },
        );
      }
      var startedAt = DateTime.now();
      var response = await _dio.download(
        url,
        partialFile.path,
        cancelToken: cancelToken,
        options: Options(headers: requestHeaders),
        fileAccessMode:
            existing > 0 ? FileAccessMode.append : FileAccessMode.write,
        onReceiveProgress: (received, total) {
          final downloaded = existing + received;
          final effectiveTotal = total > 0 ? existing + total : 0;
          final elapsedSeconds =
              DateTime.now().difference(startedAt).inMilliseconds / 1000;
          final speed = elapsedSeconds > 0
              ? (received / 1024 / 1024) / elapsedSeconds
              : 0.0;
          final remainingBytes = effectiveTotal > 0
              ? (effectiveTotal - downloaded).clamp(0, effectiveTotal)
              : 0;
          final progress = ModelDownloadProgress(
            progress: effectiveTotal > 0
                ? (downloaded / effectiveTotal).clamp(0, 1)
                : 0,
            networkSpeed: speed,
            timeRemaining: speed > 0
                ? Duration(
                    seconds: (remainingBytes / 1024 / 1024 / speed).round(),
                  )
                : Duration.zero,
            totalBytes: effectiveTotal,
            downloadedBytes: downloaded,
          );
          onProgress?.call(
            progress,
            existing > 0 ? 'Resuming bundle' : 'Downloading bundle',
          );
          if (task != null) {
            unawaited(
              _tasks!.report(
                task.id,
                phase: existing > 0 ? 'Resuming bundle' : 'Downloading bundle',
                completedUnits: downloaded,
                totalUnits: effectiveTotal > 0 ? effectiveTotal : null,
                progress: effectiveTotal > 0 ? progress.progress : null,
              ),
            );
          }
        },
      );
      if (existing > 0 && response.statusCode != 206) {
        // A server is allowed to ignore Range or If-Range and return the full
        // resource with HTTP 200. Appending that body corrupts the bundle, so
        // discard it and retry once from byte zero.
        await partialFile.delete();
        existing = 0;
        startedAt = DateTime.now();
        if (task != null) {
          await _tasks!.report(
            task.id,
            phase: 'Server changed; restarting safely',
            completedUnits: 0,
            progress: 0,
          );
        }
        response = await _dio.download(
          url,
          partialFile.path,
          cancelToken: cancelToken,
          options: Options(headers: const {}),
          fileAccessMode: FileAccessMode.write,
          onReceiveProgress: (received, total) {
            final elapsedSeconds =
                DateTime.now().difference(startedAt).inMilliseconds / 1000;
            final speed = elapsedSeconds > 0
                ? (received / 1024 / 1024) / elapsedSeconds
                : 0.0;
            final progress = ModelDownloadProgress(
              progress: total > 0 ? (received / total).clamp(0, 1) : 0,
              networkSpeed: speed,
              timeRemaining: speed > 0 && total > 0
                  ? Duration(
                      seconds:
                          ((total - received) / 1024 / 1024 / speed).round(),
                    )
                  : Duration.zero,
              totalBytes: total > 0 ? total : 0,
              downloadedBytes: received,
            );
            onProgress?.call(progress, 'Restarting bundle download');
            if (task != null) {
              unawaited(
                _tasks!.report(
                  task.id,
                  phase: 'Restarting bundle download',
                  completedUnits: received,
                  totalUnits: total > 0 ? total : null,
                  progress: total > 0 ? progress.progress : null,
                ),
              );
            }
          },
        );
      }
      if (response.statusCode != 200 && response.statusCode != 206) {
        throw StateError(
          'Model server returned HTTP ${response.statusCode}.',
        );
      }
      if (task != null) {
        await _tasks!.report(task.id, phase: 'Verifying and extracting bundle');
      }
      if (await stagingDirectory.exists()) {
        await stagingDirectory.delete(recursive: true);
      }
      await stagingDirectory.create(recursive: true);
      await _extractBundleSafely(partialFile, stagingDirectory);
      final inspection =
          await const ModelBundleValidator().inspect(stagingDirectory);
      if (!inspection.isRunnable) {
        throw StateError(
          'The downloaded bundle is not a loadable model: '
          '${inspection.problem ?? 'unrecognized format'}',
        );
      }
      if (await finalDirectory.exists()) {
        await finalDirectory.delete(recursive: true);
      }
      await stagingDirectory.rename(finalDirectory.path);
      await partialFile.delete();
      if (task != null) {
        await _tasks!.complete(
          task.id,
          phase: 'Downloaded, extracted, and verified',
          destination: finalDirectory.path,
        );
      }
      return finalDirectory.path;
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        if (task != null) await _tasks!.cancel(task.id);
        rethrow;
      }
      if (task != null) {
        await _tasks!.fail(
          task.id,
          message: 'The model bundle did not finish downloading.',
          action: 'Retry to resume when the catalog server supports ranges.',
          details: error.toString(),
        );
      }
      rethrow;
    } catch (error) {
      if (task != null) {
        await _tasks!.fail(
          task.id,
          message: 'The model bundle could not be installed.',
          action:
              'Check storage, network policy, and the catalog file, then retry.',
          details: error.toString(),
        );
      }
      rethrow;
    } finally {
      await lease.release();
      _managedTokens.remove(taskId);
      try {
        if (await stagingDirectory.exists()) {
          await stagingDirectory.delete(recursive: true);
        }
      } on FileSystemException {
        // Cleanup is best effort. A locked staging folder must not hide the
        // real reason the install failed.
      }
    }
  }

  Future<void> cancelManagedDownload(String taskId) async {
    _managedTokens[taskId]?.cancel('User cancelled model download');
    final task = _tasks?.find(taskId);
    if (task != null && !task.isTerminal) await _tasks!.cancel(taskId);
  }

  Future<bool> _containsValidModel(Directory directory) async {
    return (await const ModelBundleValidator().inspect(directory)).isRunnable;
  }

  Future<void> _extractBundleSafely(
    File archiveFile,
    Directory destination,
  ) async {
    final input = InputFileStream(archiveFile.path);
    Archive? decoded;
    try {
      final archive = ZipDecoder().decodeStream(input, verify: true);
      decoded = archive;
      final names = archive
          .map((entry) => entry.name.replaceAll('\\', '/'))
          .where(
            (name) =>
                name.isNotEmpty && !ModelBundleValidator.isArchiveJunk(name),
          )
          .toList(growable: false);
      final firstParts = names
          .map((name) => name.split('/').first)
          .where((part) => part.isNotEmpty)
          .toSet();
      final sharedRoot = firstParts.length == 1 ? firstParts.single : null;
      final root = p.canonicalize(destination.path);
      for (final entry in archive) {
        if (entry.isSymbolicLink) continue;
        if (ModelBundleValidator.isArchiveJunk(entry.name)) continue;
        var relative = entry.name.replaceAll('\\', '/');
        if (sharedRoot != null && relative.startsWith('$sharedRoot/')) {
          relative = relative.substring(sharedRoot.length + 1);
        }
        if (relative.isEmpty) continue;
        final target = p.normalize(p.join(destination.path, relative));
        if (!p.isWithin(root, p.canonicalize(target))) {
          throw const FormatException('Model bundle contains an unsafe path.');
        }
        if (entry.isFile) {
          await File(target).parent.create(recursive: true);
          final output = OutputFileStream(target);
          entry.writeContent(output);
          output.closeSync();
        } else {
          await Directory(target).create(recursive: true);
        }
      }
    } finally {
      // archive 4.x entries can keep their own file handles open, which on
      // Windows blocks deleting the staging folder afterwards.
      decoded?.clearSync();
      input.closeSync();
    }
  }

  /// Downloads one GGUF file with no UI of its own.
  ///
  /// Verifies free space, the network policy for every hop, the exact size,
  /// the SHA-256 when one is given, and the GGUF header before the file is
  /// moved into place. A partial file is resumed only when the server proves
  /// byte-range support with an ETag or Last-Modified validator. Progress is
  /// persisted as a background task so the Tasks screen shows it.
  ///
  /// Throws on failure. Returns the final path on success. Cancelling
  /// [cancelToken] stops the transfer and marks the task cancelled.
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

    /// Install into this model folder instead of one named after the file.
    /// Used for a companion file such as a vision projector.
    String? installFolder,

    /// Optional custom target directory (e.g. `image_models` or `tts_models`).
    Directory? targetDirectoryOverride,
  }) async {
    final targetFilePath = targetDirectoryOverride != null
        ? p.join(targetDirectoryOverride.path, p.basename(expectedFilename))
        : (installFolder == null
            ? await _storage.targetPathFor(expectedFilename)
            : p.join(
                (await _storage.getModelDirectory()).path,
                installFolder,
                expectedFilename,
              ));
    await File(targetFilePath).parent.create(recursive: true);
    final token = cancelToken ?? CancelToken();

    final task = await _tasks?.create(
      type: BackgroundTaskType.modelDownload,
      title: 'Download $modelName',
      phase: 'Checking remote file',
      source: url,
      destination: targetFilePath,
      metadata: {
        'expectedFilename': expectedFilename,
        'expectedSizeBytes': expectedSizeBytes,
        if (expectedSha256 != null) 'expectedSha256': expectedSha256,
      },
    );
    if (task != null) {
      // Registered so the Tasks and Model Store screens can cancel it by ID.
      _managedTokens[task.id] = token;
      unawaited(token.whenCancel.then((_) => _tasks!.cancel(task.id)));
    }

    final lease =
        await _keepAlive.acquire('Downloading $modelName', 'Starting');
    final reportToCaller = onProgress;
    onProgress = (progress) {
      lease.update(
        '${(progress.progress * 100).clamp(0, 100).round()}% · '
        '${(progress.downloadedBytes / (1024 * 1024)).round()} MB',
        progress: (progress.progress * 100).clamp(0, 100).round(),
      );
      reportToCaller?.call(progress);
    };

    var lastUpdateTime = DateTime.now().millisecondsSinceEpoch;
    var lastUpdateBytes = 0;
    final partialPath = '$targetFilePath.partial';
    final partialFile = File(partialPath);

    Future<Response<dynamic>> transfer({
      required Map<String, String>? requestHeaders,
      required int offset,
      required String phase,
    }) {
      lastUpdateBytes = offset;
      lastUpdateTime = DateTime.now().millisecondsSinceEpoch;
      return _dio.download(
        url,
        partialPath,
        cancelToken: token,
        options: Options(headers: requestHeaders),
        fileAccessMode:
            offset > 0 ? FileAccessMode.append : FileAccessMode.write,
        onReceiveProgress: (received, total) {
          final downloaded = offset + received;
          final effectiveTotal = expectedSizeBytes > 0
              ? expectedSizeBytes
              : (total > 0 ? offset + total : 0);
          final now = DateTime.now().millisecondsSinceEpoch;
          final elapsed = now - lastUpdateTime;
          if (elapsed <= 500) return;
          final progress = effectiveTotal > 0
              ? (downloaded / effectiveTotal).clamp(0.0, 1.0)
              : 0.0;
          final speed =
              ((downloaded - lastUpdateBytes) / 1024 / 1024) / (elapsed / 1000);
          final remaining = effectiveTotal - downloaded;
          onProgress?.call(
            ModelDownloadProgress(
              progress: progress,
              networkSpeed: speed,
              timeRemaining: speed > 0 && remaining > 0
                  ? Duration(seconds: (remaining / 1024 / 1024 / speed).round())
                  : Duration.zero,
              totalBytes: effectiveTotal,
              downloadedBytes: downloaded,
            ),
          );
          if (task != null) {
            unawaited(
              _tasks!.report(
                task.id,
                phase: phase,
                completedUnits: downloaded,
                totalUnits: effectiveTotal > 0 ? effectiveTotal : null,
                progress: effectiveTotal > 0 ? progress : null,
              ),
            );
          }
          lastUpdateTime = now;
          lastUpdateBytes = downloaded;
        },
      );
    }

    try {
      if (task != null) {
        await _tasks!.start(task.id, phase: 'Checking storage and server');
      }
      final freeBytes = await _storage.getAvailableDiskSpace();
      if (expectedSizeBytes > 0 && freeBytes < expectedSizeBytes * 1.15) {
        throw StateError(
          'Not enough free storage for this model and its verification copy.',
        );
      }
      final policy = _networkPolicy.evaluateConnection(
        uri: Uri.parse(url),
        purpose: ConnectionPurpose.modelDownload,
        trigger: trigger,
        infoSent: 'Requested model file path; no user content',
      );
      if (!policy.allowed) {
        throw NetworkPolicyError(policy.reason ?? 'Model download blocked.');
      }

      // On Android a public download runs in a WorkManager job, so it keeps
      // going if the app is closed or killed. Authenticated downloads (a token
      // for a gated repository) stay in the app: a token must not be written
      // into WorkManager's database.
      if (_background.isSupported && headers == null) {
        await _runWorkerDownload(
          workId: task?.id ?? 'gguf-$expectedFilename',
          url: url,
          partialPath: partialPath,
          expectedSizeBytes: expectedSizeBytes,
          title: 'Downloading $modelName',
          token: token,
          onProgress: onProgress,
          task: task,
        );
        return await _installVerifiedGguf(
          partialFile: partialFile,
          targetFilePath: targetFilePath,
          expectedSizeBytes: expectedSizeBytes,
          expectedSha256: expectedSha256,
          task: task,
        );
      }

      final remoteHeaders = <String, String>{...?headers};
      var supportsResume = false;
      String? validator;
      try {
        final head = await _dio.head<void>(
          url,
          options: Options(headers: headers),
        );
        final acceptRanges = head.headers.value('accept-ranges');
        validator =
            head.headers.value('etag') ?? head.headers.value('last-modified');
        supportsResume =
            acceptRanges?.toLowerCase().contains('bytes') == true &&
                validator != null;
      } catch (_) {
        // A missing HEAD response means resumption cannot be promised. The
        // normal GET may still succeed from byte zero.
      }
      var existingBytes =
          await partialFile.exists() ? await partialFile.length() : 0;
      if (expectedSizeBytes > 0 && existingBytes == expectedSizeBytes) {
        return await _installVerifiedGguf(
          partialFile: partialFile,
          targetFilePath: targetFilePath,
          expectedSizeBytes: expectedSizeBytes,
          expectedSha256: expectedSha256,
          task: task,
        );
      }
      if (existingBytes > 0 &&
          (!supportsResume ||
              (expectedSizeBytes > 0 && existingBytes > expectedSizeBytes))) {
        await partialFile.delete();
        existingBytes = 0;
      }
      if (existingBytes > 0) {
        remoteHeaders['Range'] = 'bytes=$existingBytes-';
        remoteHeaders['If-Range'] = validator!;
      }
      if (task != null) {
        await _tasks!.report(
          task.id,
          phase: existingBytes > 0 ? 'Resuming download' : 'Downloading',
          completedUnits: existingBytes,
          totalUnits: expectedSizeBytes > 0 ? expectedSizeBytes : null,
          progress:
              expectedSizeBytes > 0 ? existingBytes / expectedSizeBytes : null,
          metadata: {
            'partialPath': partialPath,
            'resumeSupported': supportsResume,
            if (validator != null) 'validator': validator,
          },
        );
      }
      Response<dynamic> response;
      try {
        response = await transfer(
          requestHeaders: remoteHeaders,
          offset: existingBytes,
          phase: existingBytes > 0 ? 'Resuming download' : 'Downloading',
        );
      } on DioException catch (error) {
        if (existingBytes > 0 && error.response?.statusCode == 416) {
          // Stale or already-complete range offset: restart cleanly from byte 0.
          if (await partialFile.exists()) await partialFile.delete();
          existingBytes = 0;
          response = await transfer(
            requestHeaders: headers,
            offset: 0,
            phase: 'Restarting download cleanly',
          );
        } else {
          rethrow;
        }
      }

      if (existingBytes > 0 && response.statusCode != 206) {
        // If-Range may legitimately fall back to a full HTTP 200 response.
        // Never append that full body to the saved fragment.
        await partialFile.delete();
        if (task != null) {
          await _tasks!.report(
            task.id,
            phase: 'Server changed; restarting safely',
            completedUnits: 0,
            totalUnits: expectedSizeBytes > 0 ? expectedSizeBytes : null,
            progress: 0,
          );
        }
        response = await transfer(
          requestHeaders: headers,
          offset: 0,
          phase: 'Restarting download safely',
        );
      }

      if (response.statusCode != 200 && response.statusCode != 206) {
        throw Exception('Download failed status: ${response.statusCode}');
      }
      return await _installVerifiedGguf(
        partialFile: partialFile,
        targetFilePath: targetFilePath,
        expectedSizeBytes: expectedSizeBytes,
        expectedSha256: expectedSha256,
        task: task,
      );
    } catch (error) {
      if (task != null) _managedTokens.remove(task.id);
      if (await partialFile.exists() &&
          expectedSizeBytes > 0 &&
          await partialFile.length() > expectedSizeBytes) {
        await partialFile.delete();
      }
      if (task != null &&
          _tasks?.find(task.id)?.state != BackgroundTaskState.cancelled) {
        await _tasks!.fail(
          task.id,
          message: 'The model download did not finish.',
          action:
              'Retry from Model Store. Safe partial data is kept only when resumption is supported.',
          details: error.toString(),
        );
      }
      rethrow;
    } finally {
      await lease.release();
    }
  }

  /// Downloads a starter-library model and, when it has one, its companion
  /// file (the vision projector). The main file goes first, so a failed
  /// companion still leaves a working text model. Returns the model path.
  Future<String> downloadGgufModel(
    ModelStoreModel model, {
    CancelToken? cancelToken,
    void Function(ModelDownloadProgress progress)? onProgress,
    String trigger = 'model_download',
  }) async {
    final path = await downloadGguf(
      modelName: model.name,
      url: model.downloadUrl,
      expectedFilename: model.archiveFilename,
      expectedSizeBytes: model.sizeBytes ?? model.sizeMb * 1024 * 1024,
      expectedSha256: model.sha256,
      cancelToken: cancelToken,
      onProgress: onProgress,
      trigger: trigger,
    );
    if (model.hasCompanion) {
      await downloadGguf(
        modelName: '${model.name} (image support)',
        url: model.companionUrl!,
        expectedFilename: model.companionFilename!,
        expectedSizeBytes: model.companionSizeBytes ?? 0,
        expectedSha256: model.companionSha256,
        cancelToken: cancelToken,
        trigger: trigger,
        installFolder: p.basename(p.dirname(path)),
      );
    }
    return path;
  }

  /// Checks a finished download byte for byte, then moves it into place.
  /// Nothing is installed unless the size, the SHA-256 (when known) and the
  /// GGUF header all match.
  Future<String> _installVerifiedGguf({
    required File partialFile,
    required String targetFilePath,
    required int expectedSizeBytes,
    required String? expectedSha256,
    required BackgroundTask? task,
  }) async {
    if (expectedSizeBytes > 0 &&
        await partialFile.length() != expectedSizeBytes) {
      throw StateError('Downloaded file size does not match Hub metadata.');
    }
    if (expectedSha256?.trim().isNotEmpty == true) {
      if (task != null) {
        await _tasks!.report(task.id, phase: 'Verifying checksum');
      }
      final digest = await sha256.bind(partialFile.openRead()).first;
      if (digest.toString().toLowerCase() !=
          expectedSha256!.trim().toLowerCase()) {
        throw StateError('Downloaded file checksum verification failed.');
      }
    }
    final lowerTarget = targetFilePath.toLowerCase();
    final bool validFormat;
    if (lowerTarget.endsWith('.litertlm')) {
      validFormat = await _storage.isValidLiteRtLmFile(partialFile.path);
    } else if (lowerTarget.endsWith('.safetensors')) {
      validFormat = await _isValidSafetensorsFile(partialFile);
    } else if (lowerTarget.endsWith('.gguf')) {
      validFormat = await _storage.isValidGGUFFile(partialFile.path);
    } else {
      validFormat = await _storage.isValidLocalModelFile(partialFile.path);
    }
    if (!validFormat) {
      await partialFile.delete();
      throw StateError(
        'Downloaded file failed format verification (${p.extension(targetFilePath)}).',
      );
    }
    final target = File(targetFilePath);
    if (await target.exists()) await target.delete();
    await partialFile.rename(targetFilePath);
    if (task != null) {
      await _tasks!.complete(
        task.id,
        phase: 'Downloaded and verified',
        destination: targetFilePath,
      );
    }
    return targetFilePath;
  }

  static Future<bool> _isValidSafetensorsFile(File file) async {
    try {
      final length = await file.length();
      if (length < 16) return false;
      final handle = await file.open();
      try {
        final headerLenBytes = await handle.read(8);
        if (headerLenBytes.length < 8) return false;
        var headerLen = 0;
        for (var i = 7; i >= 0; i--) {
          headerLen = (headerLen << 8) | headerLenBytes[i];
        }
        if (headerLen <= 0 || headerLen + 8 > length) return false;
        final firstByte = await handle.read(1);
        return firstByte.length == 1 && firstByte[0] == 0x7B; // '{'
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Starts (or re-attaches to) a background download and follows it until it
  /// finishes, reporting progress. Throws if it fails or is cancelled.
  Future<void> _runWorkerDownload({
    required String workId,
    required String url,
    required String partialPath,
    required int expectedSizeBytes,
    required String title,
    required CancelToken token,
    required void Function(ModelDownloadProgress progress)? onProgress,
    required BackgroundTask? task,
    Duration pollInterval = const Duration(seconds: 1),
  }) async {
    await _background.enqueue(
      id: workId,
      url: url,
      path: partialPath,
      expectedSize: expectedSizeBytes,
      title: title,
    );
    if (task != null) {
      await _tasks!.report(
        task.id,
        phase: 'Downloading in the background',
        metadata: {
          'worker': true,
          'workId': workId,
          'partialPath': partialPath,
        },
      );
    }
    var lastTime = DateTime.now().millisecondsSinceEpoch;
    var lastBytes = 0;
    while (true) {
      if (token.isCancelled) {
        await _background.cancel(workId);
        throw DioException.requestCancelled(
          requestOptions: RequestOptions(path: url),
          reason: 'User cancelled the download',
        );
      }
      final status = await _background.status(workId);
      switch (status.state) {
        case BackgroundDownloadState.succeeded:
          // Redirect hops happened inside the worker; record them so the audit
          // log shows every host the download touched.
          for (var i = 0; i < status.hops.length; i++) {
            _networkPolicy.evaluateConnection(
              uri: Uri.https(status.hops[i], '/'),
              purpose: ConnectionPurpose.modelDownload,
              trigger: 'model_download_worker_hop_$i',
              infoSent: 'Requested model file path; no user content',
            );
          }
          return;
        case BackgroundDownloadState.failed:
          throw StateError(status.error ?? 'The download failed.');
        case BackgroundDownloadState.cancelled:
          throw DioException.requestCancelled(
            requestOptions: RequestOptions(path: url),
            reason: 'The download was cancelled',
          );
        case BackgroundDownloadState.none:
          throw StateError('The background download was lost.');
        case BackgroundDownloadState.enqueued:
        case BackgroundDownloadState.running:
          final total = status.total > 0 ? status.total : expectedSizeBytes;
          final progress =
              total > 0 ? (status.bytes / total).clamp(0.0, 1.0) : 0.0;
          final now = DateTime.now().millisecondsSinceEpoch;
          final seconds = (now - lastTime) / 1000;
          final speed = seconds > 0
              ? ((status.bytes - lastBytes) / 1024 / 1024) / seconds
              : 0.0;
          lastTime = now;
          lastBytes = status.bytes;
          onProgress?.call(
            ModelDownloadProgress(
              progress: progress,
              networkSpeed: speed < 0 ? 0 : speed,
              timeRemaining: Duration.zero,
              totalBytes: total > 0 ? total : 0,
              downloadedBytes: status.bytes,
            ),
          );
          if (task != null) {
            unawaited(
              _tasks!.report(
                task.id,
                phase: status.state == BackgroundDownloadState.enqueued
                    ? 'Waiting for a connection'
                    : 'Downloading in the background',
                completedUnits: status.bytes,
                totalUnits: total > 0 ? total : null,
                progress: total > 0 ? progress : null,
              ),
            );
          }
      }
      await Future<void>.delayed(pollInterval);
    }
  }

  /// Picks up background downloads that were running when the app stopped.
  ///
  /// Android keeps the transfer going on its own. On the next start this
  /// finds the tasks that were left "interrupted", asks the worker what became
  /// of each one, and either installs the finished file (after the same
  /// size, checksum and header checks) or follows the download to its end.
  Future<void> resumeWorkerDownloads() async {
    final tasks = _tasks;
    if (tasks == null || !_background.isSupported) return;
    for (final task in tasks.snapshot) {
      if (task.type != BackgroundTaskType.modelDownload) continue;
      if (task.metadata['worker'] != true) continue;
      if (task.state != BackgroundTaskState.interrupted) continue;
      final workId = task.metadata['workId'] as String?;
      final partialPath = task.metadata['partialPath'] as String?;
      final destination = task.destination;
      if (workId == null || partialPath == null || destination == null) {
        continue;
      }
      unawaited(_reattach(task, workId, partialPath, destination));
    }
  }

  Future<void> _reattach(
    BackgroundTask task,
    String workId,
    String partialPath,
    String destination,
  ) async {
    final tasks = _tasks!;
    final expectedSize =
        (task.metadata['expectedSizeBytes'] as num?)?.toInt() ?? 0;
    final expectedSha = task.metadata['expectedSha256'] as String?;
    final lease = await _keepAlive.acquire(task.title, 'Resuming');
    try {
      final status = await _background.status(workId);
      if (status.state == BackgroundDownloadState.none ||
          status.state == BackgroundDownloadState.failed ||
          status.state == BackgroundDownloadState.cancelled) {
        return; // Leave it as interrupted; the person can retry.
      }
      await tasks.retry(task.id);
      await tasks.start(task.id, phase: 'Resuming download');
      final token = CancelToken();
      _managedTokens[task.id] = token;
      await _runWorkerDownload(
        workId: workId,
        url: task.source ?? '',
        partialPath: partialPath,
        expectedSizeBytes: expectedSize,
        title: task.title,
        token: token,
        onProgress: (p) => lease.update(
          '${(p.progress * 100).round()}%',
          progress: (p.progress * 100).round(),
        ),
        task: tasks.find(task.id) ?? task,
      );
      await _installVerifiedGguf(
        partialFile: File(partialPath),
        targetFilePath: destination,
        expectedSizeBytes: expectedSize,
        expectedSha256: expectedSha,
        task: tasks.find(task.id) ?? task,
      );
    } catch (error) {
      if (tasks.find(task.id)?.state != BackgroundTaskState.cancelled) {
        await tasks.fail(
          task.id,
          message: 'The model download did not finish.',
          action: 'Retry from Model Store.',
          details: error.toString(),
        );
      }
    } finally {
      _managedTokens.remove(task.id);
      await lease.release();
    }
  }

  /// Downloads a GGUF model and shows a UI dialog with progress.
  /// Returns the path to the downloaded file, or null if canceled/failed.
  Future<String?> downloadModelWithDialog(
    BuildContext context, {
    required String modelName,
    required String url,
    required String expectedFilename,
    required int expectedSizeBytes,
    String? expectedSha256,
    Map<String, String>? headers,
  }) async {
    final targetFilePath = await _storage.targetPathFor(expectedFilename);

    if (!context.mounted) return null;
    final consent = await showGlassDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => GlassDialog.alert(
        title: const Text('Download Model'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('📦 $modelName'),
            const SizedBox(height: 8),
            Text(
              'Size: ${(expectedSizeBytes / 1024 / 1024 / 1024).toStringAsFixed(2)} GB',
            ),
            const SizedBox(height: 16),
            const Text('📁 Storage Location:'),
            Text(
              targetFilePath,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Download'),
          ),
        ],
      ),
    );
    if (consent != true) return null;

    final cancelToken = CancelToken();
    final progressNotifier = ValueNotifier<ModelDownloadProgress>(
      const ModelDownloadProgress(
        progress: 0,
        networkSpeed: 0,
        timeRemaining: Duration.zero,
        totalBytes: 0,
        downloadedBytes: 0,
      ),
    );

    if (!context.mounted) return null;
    showGlassDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => GlassDialog.alert(
        title: Text('Downloading $modelName'),
        content: ValueListenableBuilder<ModelDownloadProgress>(
          valueListenable: progressNotifier,
          builder: (context, value, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(value: value.progress),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${(value.progress * 100).toStringAsFixed(1)}%'),
                    Text('${(value.networkSpeed).toStringAsFixed(1)} MB/s'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${(value.downloadedBytes / 1024 / 1024).toStringAsFixed(1)} / ${(expectedSizeBytes / 1024 / 1024).toStringAsFixed(1)} MB',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'ETA: ${value.timeRemaining.inMinutes}m ${value.timeRemaining.inSeconds % 60}s',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              cancelToken.cancel('User canceled download');
              Navigator.of(ctx).pop();
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    void closeProgressDialog() {
      if (context.mounted &&
          Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    try {
      final path = await downloadGguf(
        modelName: modelName,
        url: url,
        expectedFilename: expectedFilename,
        expectedSizeBytes: expectedSizeBytes,
        expectedSha256: expectedSha256,
        headers: headers,
        cancelToken: cancelToken,
        onProgress: (value) => progressNotifier.value = value,
        trigger: 'model_download_dialog',
      );
      closeProgressDialog();
      return path;
    } catch (error) {
      if (cancelToken.isCancelled) return null;
      closeProgressDialog();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Model download failed: $error'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
      return null;
    }
  }
}
