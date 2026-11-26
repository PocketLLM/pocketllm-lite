import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/core/domain/background_task.dart';
import 'package:pocketllm_lite/services/background_download_platform.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/keep_alive_service.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';

/// A stand-in for the Android WorkManager job: it "downloads" by writing the
/// given bytes to the path, in a few polled steps.
class _FakeWorker implements BackgroundDownloadPlatform {
  _FakeWorker(this.bytes,
      {this.finalState = BackgroundDownloadState.succeeded});

  final List<int> bytes;
  final BackgroundDownloadState finalState;
  final List<String> calls = [];
  int _polls = 0;
  String? _path;
  bool cancelled = false;

  @override
  bool get isSupported => true;

  @override
  Future<void> enqueue({
    required String id,
    required String url,
    required String path,
    required int expectedSize,
    required String title,
    bool wifiOnly = false,
  }) async {
    calls.add('enqueue:$id');
    _path = path;
  }

  @override
  Future<BackgroundDownloadStatus> status(String id) async {
    _polls++;
    if (_polls == 1) {
      return BackgroundDownloadStatus(
        state: BackgroundDownloadState.running,
        bytes: bytes.length ~/ 2,
        total: bytes.length,
      );
    }
    if (finalState == BackgroundDownloadState.succeeded && _path != null) {
      final file = File(_path!)..createSync(recursive: true);
      file.writeAsBytesSync(bytes);
    }
    return BackgroundDownloadStatus(
      state: finalState,
      bytes: bytes.length,
      total: bytes.length,
      hops: const ['huggingface.co', 'cdn.example.com'],
      error: finalState == BackgroundDownloadState.failed ? 'boom' : null,
    );
  }

  @override
  Future<void> cancel(String id) async {
    cancelled = true;
    calls.add('cancel:$id');
  }
}

class _Storage extends ModelStorageService {
  _Storage(this.root);
  final Directory root;

  @override
  Future<Directory> getModelDirectory() async =>
      Directory(p.join(root.path, 'models'))..createSync(recursive: true);

  @override
  Future<int> getAvailableDiskSpace() async => 8 * 1024 * 1024 * 1024;
}

class _NoKeepAlive implements KeepAliveGateway {
  @override
  Future<void> start(String title, String text, int progress,
      {KeepAliveKind kind = KeepAliveKind.download}) async {}

  @override
  Future<void> stop() async {}
}

List<int> _gguf(int extra) =>
    [...'GGUF'.codeUnits, 3, 0, 0, 0, ...List.filled(extra, 7)];

void main() {
  late Directory root;
  late _Storage storage;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('pocketllm_worker_');
    storage = _Storage(root);
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  ModelDownloadService service(_FakeWorker worker,
          {BackgroundTaskService? tasks}) =>
      ModelDownloadService(
        storage: storage,
        background: worker,
        tasks: tasks,
        keepAlive: ProcessKeepAlive(gateway: _NoKeepAlive()),
      );

  test('a background download is verified and installed', () async {
    final bytes = _gguf(2048);
    final worker = _FakeWorker(bytes);
    final progress = <double>[];
    final path = await service(worker).downloadGguf(
      modelName: 'Fixture',
      url: 'https://huggingface.co/x/y/resolve/main/Fixture-Q4_K_M.gguf',
      expectedFilename: 'Fixture-Q4_K_M.gguf',
      expectedSizeBytes: bytes.length,
      expectedSha256: sha256.convert(bytes).toString(),
      onProgress: (value) => progress.add(value.progress),
    );
    expect(File(path).readAsBytesSync(), bytes);
    expect(p.basename(p.dirname(path)), 'fixture-q4_k_m');
    expect(File('$path.partial').existsSync(), isFalse);
    expect(worker.calls.first, startsWith('enqueue:'));
    expect(progress, isNotEmpty);
  });

  test('a download with the wrong checksum is never installed', () async {
    final bytes = _gguf(512);
    final worker = _FakeWorker(bytes);
    await expectLater(
      service(worker).downloadGguf(
        modelName: 'Fixture',
        url: 'https://huggingface.co/x/y/resolve/main/Bad.gguf',
        expectedFilename: 'Bad.gguf',
        expectedSizeBytes: bytes.length,
        expectedSha256: '0' * 64,
      ),
      throwsA(isA<StateError>()),
    );
    final target = await storage.targetPathFor('Bad.gguf');
    expect(File(target).existsSync(), isFalse);
  });

  test('a file that is not a GGUF is rejected even with a matching size',
      () async {
    final bytes = List<int>.filled(300, 1);
    await expectLater(
      service(_FakeWorker(bytes)).downloadGguf(
        modelName: 'Fixture',
        url: 'https://huggingface.co/x/y/resolve/main/NotGguf.gguf',
        expectedFilename: 'NotGguf.gguf',
        expectedSizeBytes: bytes.length,
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('a failed worker surfaces its error', () async {
    final worker =
        _FakeWorker(_gguf(10), finalState: BackgroundDownloadState.failed);
    await expectLater(
      service(worker).downloadGguf(
        modelName: 'Fixture',
        url: 'https://huggingface.co/x/y/resolve/main/F.gguf',
        expectedFilename: 'F.gguf',
        expectedSizeBytes: 100,
      ),
      throwsA(isA<StateError>().having((e) => e.message, 'message', 'boom')),
    );
  });

  test('cancelling stops the background job', () async {
    final worker = _FakeWorker(_gguf(10));
    final token = CancelToken();
    final future = service(worker).downloadGguf(
      modelName: 'Fixture',
      url: 'https://huggingface.co/x/y/resolve/main/C.gguf',
      expectedFilename: 'C.gguf',
      expectedSizeBytes: _gguf(10).length,
      cancelToken: token,
    );
    token.cancel('stop');
    await expectLater(future, throwsA(isA<DioException>()));
    expect(worker.cancelled, isTrue);
  });

  test(
      'a download that finished while the app was dead is installed on next start',
      () async {
    Hive.init(p.join(root.path, 'hive'));
    final tasks = BackgroundTaskService();
    await tasks.init();
    final bytes = _gguf(4096);
    final target = await storage.targetPathFor('Resume-Q4.gguf');
    final partial = '$target.partial';
    final created = await tasks.create(
      type: BackgroundTaskType.modelDownload,
      title: 'Download Resume',
      phase: 'Downloading',
      source: 'https://huggingface.co/x/y/resolve/main/Resume-Q4.gguf',
      destination: target,
      metadata: {
        'expectedFilename': 'Resume-Q4.gguf',
        'expectedSizeBytes': bytes.length,
        'expectedSha256': sha256.convert(bytes).toString(),
        'worker': true,
        'workId': 'resume-1',
        'partialPath': partial,
      },
    );
    await tasks.start(created.id, phase: 'Downloading');
    // The app is killed here: on the next start the task is "interrupted".
    await tasks.dispose();
    final restarted = BackgroundTaskService();
    await restarted.init();
    expect(restarted.find(created.id)?.state, BackgroundTaskState.interrupted);

    // Android finished the download meanwhile.
    File(partial)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    final worker = _FakeWorker(
      bytes,
      finalState: BackgroundDownloadState.succeeded,
    );
    // Skip the "running" step of the fake: the job is already done.
    await worker.status('resume-1');
    final downloads = ModelDownloadService(
      storage: storage,
      background: worker,
      tasks: restarted,
      keepAlive: ProcessKeepAlive(gateway: _NoKeepAlive()),
    );
    await downloads.resumeWorkerDownloads();
    // The re-attach runs in the background; wait for it to finish.
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (restarted.find(created.id)?.state != BackgroundTaskState.completed &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(restarted.find(created.id)?.state, BackgroundTaskState.completed);
    expect(File(target).readAsBytesSync(), bytes);
    await restarted.dispose();
    await Hive.close();
  });
}
