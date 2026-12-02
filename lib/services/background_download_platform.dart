import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// State of a download handled by the Android background worker.
enum BackgroundDownloadState {
  /// No such download is known.
  none,
  enqueued,
  running,
  succeeded,
  failed,
  cancelled,
}

class BackgroundDownloadStatus {
  const BackgroundDownloadStatus({
    required this.state,
    this.bytes = 0,
    this.total = -1,
    this.error,
    this.hops = const [],
  });

  final BackgroundDownloadState state;
  final int bytes;

  /// Total size in bytes, or -1 when unknown.
  final int total;
  final String? error;

  /// Hosts contacted (the first request and every redirect), for the audit log.
  final List<String> hops;

  bool get isFinished =>
      state == BackgroundDownloadState.succeeded ||
      state == BackgroundDownloadState.failed ||
      state == BackgroundDownloadState.cancelled ||
      state == BackgroundDownloadState.none;

  static BackgroundDownloadStatus fromMap(Map<Object?, Object?>? map) {
    if (map == null) {
      return const BackgroundDownloadStatus(
          state: BackgroundDownloadState.none);
    }
    BackgroundDownloadState state;
    switch (map['state']) {
      case 'ENQUEUED':
      case 'BLOCKED':
        state = BackgroundDownloadState.enqueued;
      case 'RUNNING':
        state = BackgroundDownloadState.running;
      case 'SUCCEEDED':
        state = BackgroundDownloadState.succeeded;
      case 'FAILED':
        state = BackgroundDownloadState.failed;
      case 'CANCELLED':
        state = BackgroundDownloadState.cancelled;
      default:
        state = BackgroundDownloadState.none;
    }
    return BackgroundDownloadStatus(
      state: state,
      bytes: (map['bytes'] as num?)?.toInt() ?? 0,
      total: (map['total'] as num?)?.toInt() ?? -1,
      error: map['error'] as String?,
      hops: [
        for (final hop in (map['hops'] as List?) ?? const []) hop.toString(),
      ],
    );
  }
}

/// Downloads that continue when the app is closed or killed. Android only.
abstract class BackgroundDownloadPlatform {
  bool get isSupported;

  /// Queues a download of [url] into [path]. Calling it again with the same
  /// [id] while the download exists does nothing, so it is safe to re-attach.
  Future<void> enqueue({
    required String id,
    required String url,
    required String path,
    required int expectedSize,
    required String title,
    bool wifiOnly = false,
  });

  Future<BackgroundDownloadStatus> status(String id);

  Future<void> cancel(String id);
}

class MethodChannelBackgroundDownloadPlatform
    implements BackgroundDownloadPlatform {
  MethodChannelBackgroundDownloadPlatform({
    Future<void> Function()? askForNotifications,
  }) : _askForNotifications = askForNotifications ?? _askNotificationOnce;

  static const _channel = MethodChannel('pocketllm_lite/downloads');

  final Future<void> Function() _askForNotifications;
  static bool _askedThisRun = false;

  /// Android 13 and newer hide the download progress notification until the
  /// user allows notifications, so ask once per run before the first download.
  /// The download starts whatever the answer is.
  static Future<void> _askNotificationOnce() async {
    if (_askedThisRun) return;
    _askedThisRun = true;
    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {
      // No permission plugin (tests, other platforms): download anyway.
    }
  }

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  Future<void> enqueue({
    required String id,
    required String url,
    required String path,
    required int expectedSize,
    required String title,
    bool wifiOnly = false,
  }) async {
    await _askForNotifications();
    await _channel.invokeMethod<void>('enqueue', {
      'id': id,
      'url': url,
      'path': path,
      'expectedSize': expectedSize,
      'title': title,
      'wifiOnly': wifiOnly,
    });
  }

  @override
  Future<BackgroundDownloadStatus> status(String id) async {
    final map =
        await _channel.invokeMapMethod<Object?, Object?>('status', {'id': id});
    return BackgroundDownloadStatus.fromMap(map);
  }

  @override
  Future<void> cancel(String id) async {
    await _channel.invokeMethod<void>('cancel', {'id': id});
  }
}
