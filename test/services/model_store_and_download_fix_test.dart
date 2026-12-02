import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/features/model_browser/domain/hf_model.dart';
import 'package:pocketllm_lite/features/model_browser/presentation/model_store_screen.dart';
import 'package:pocketllm_lite/features/model_browser/providers/model_browser_provider.dart';
import 'package:pocketllm_lite/services/background_download_platform.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';

class _TestStorage extends ModelStorageService {
  final Directory root;
  _TestStorage(this.root) : super(directoryProvider: () async => root);

  @override
  Future<int> getAvailableDiskSpace() async => 64 * 1024 * 1024 * 1024;
}

class _AlreadyCompleteWorkerPlatform implements BackgroundDownloadPlatform {
  final List<int> payload;
  _AlreadyCompleteWorkerPlatform(this.payload);

  @override
  bool get isSupported => true;

  @override
  Future<void> cancel(String id) async {}

  @override
  Future<void> enqueue({
    required String id,
    required String url,
    required String path,
    required int expectedSize,
    required String title,
    bool wifiOnly = false,
  }) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(payload, flush: true);
  }

  @override
  Future<BackgroundDownloadStatus> status(String id) async {
    return BackgroundDownloadStatus(
      state: BackgroundDownloadState.succeeded,
      bytes: payload.length,
      total: payload.length,
      hops: const ['huggingface.co'],
    );
  }
}

void main() {
  group('ModelDownloadService universal format & 416 fix', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocketllm_dl_fix_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test('installs verified .litertlm bundle without rejecting non-GGUF magic',
        () async {
      final litertPayload = utf8.encode('LITERTLM_valid_bundle_payload_123456');
      final storage = _TestStorage(tempDir);
      final service = ModelDownloadService(
        storage: storage,
        networkPolicy: NetworkPolicyService.test(),
        background: _AlreadyCompleteWorkerPlatform(litertPayload),
      );

      final installedPath = await service.downloadGguf(
        modelName: 'DeepSeek-R1-Distill-Qwen-1.5B',
        url:
            'https://huggingface.co/litert-community/demo/resolve/main/model.litertlm',
        expectedFilename: 'DeepSeek-R1-Distill-Qwen-1.5B_q8.litertlm',
        expectedSizeBytes: litertPayload.length,
      );

      expect(installedPath.endsWith('.litertlm'), isTrue);
      expect(File(installedPath).existsSync(), isTrue);
      expect(File(installedPath).lengthSync(), litertPayload.length);
    });

    test(
        'installs verified .safetensors checkpoint into custom target directory',
        () async {
      final jsonHeader = utf8.encode('{"__metadata__":{"format":"pt"}}');
      final len = jsonHeader.length;
      final headerLenBytes = [
        len & 0xff,
        (len >> 8) & 0xff,
        (len >> 16) & 0xff,
        (len >> 24) & 0xff,
        0,
        0,
        0,
        0,
      ];
      final safetensorsPayload = [...headerLenBytes, ...jsonHeader, 1, 2, 3, 4];
      final storage = _TestStorage(tempDir);
      final imageDir = Directory(p.join(tempDir.path, 'image_models'));
      final service = ModelDownloadService(
        storage: storage,
        networkPolicy: NetworkPolicyService.test(),
        background: _AlreadyCompleteWorkerPlatform(safetensorsPayload),
      );

      final installedPath = await service.downloadGguf(
        modelName: 'SDXS-512',
        url: 'https://huggingface.co/demo/sdxs/resolve/main/sdxs.safetensors',
        expectedFilename: 'sdxs.safetensors',
        expectedSizeBytes: safetensorsPayload.length,
        targetDirectoryOverride: imageDir,
      );

      expect(p.dirname(installedPath), imageDir.path);
      expect(File(installedPath).existsSync(), isTrue);
    });
  });

  group('Model Store helpers & format badges', () {
    test('stripModelCardFrontmatter strips YAML metadata block cleanly', () {
      const raw = '''---
license: mit
base_model: deepseek-ai/DeepSeek-R1-Distill-Qwen-1.5B
library_name: litert-lm
tags:
  - chat
---
# DeepSeek-R1-Distill-Qwen-1.5B

Ready for Android.''';

      final cleaned = stripModelCardFrontmatter(raw);
      expect(cleaned, startsWith('# DeepSeek-R1-Distill-Qwen-1.5B'));
      expect(cleaned, isNot(contains('library_name: litert-lm')));
    });

    test(
        'HFModel exposes accurate format badges for LiteRT-LM, GGUF, Image, TTS, Translator',
        () {
      final litert = HFModel(
        id: 'litert-community/DeepSeek-R1-Distill-Qwen-1.5B',
        author: 'litert-community',
        name: 'DeepSeek-R1-Distill-Qwen-1.5B',
        downloads: 1000,
        likes: 10,
        tags: const ['litert-lm'],
        lastModified: DateTime.utc(2026),
        isGated: false,
      );
      expect(litert.isLiteRtLm, isTrue);
      expect(litert.formatBadge, 'LiteRT-LM');

      final sd = HFModel(
        id: 'concedo/sdxs-512-tinySDdistilled-GGUF',
        author: 'concedo',
        name: 'sdxs-512-tinySDdistilled-GGUF',
        downloads: 500,
        likes: 5,
        tags: const ['text-to-image', 'gguf'],
        pipelineTag: 'text-to-image',
        lastModified: DateTime.utc(2026),
        isGated: false,
      );
      expect(sd.isImageGen, isTrue);
      expect(sd.formatBadge, 'Image');

      final tts = HFModel(
        id: 'ggml-org/qwen3-tts-gguf',
        author: 'ggml-org',
        name: 'qwen3-tts-gguf',
        downloads: 200,
        likes: 3,
        tags: const ['gguf'],
        lastModified: DateTime.utc(2026),
        isGated: false,
      );
      expect(tts.isSpeechOrTts, isTrue);
      expect(tts.formatBadge, 'Speech');

      final translator = HFModel(
        id: 'org/translategemma-2b-gguf',
        author: 'org',
        name: 'translategemma-2b-gguf',
        downloads: 100,
        likes: 2,
        tags: const ['gguf'],
        lastModified: DateTime.utc(2026),
        isGated: false,
      );
      expect(translator.isTranslator, isTrue);
      expect(translator.formatBadge, 'Translator');
    });

    test(
        'curated LiteRT-LM, Image Gen, TTS, and Translator lists are populated',
        () {
      expect(curatedLiteRtLmHfModels, isNotEmpty);
      expect(
        curatedLiteRtLmHfModels.every((m) => m.isLiteRtLm),
        isTrue,
      );
      expect(curatedImageGenHfModels, isNotEmpty);
      expect(
        curatedImageGenHfModels.every((m) => m.isImageGen),
        isTrue,
      );
      expect(curatedTtsHfModels, isNotEmpty);
      expect(
        curatedTtsHfModels.every((m) => m.isSpeechOrTts),
        isTrue,
      );
      expect(curatedTranslatorHfModels, isNotEmpty);
      expect(
        curatedTranslatorHfModels.every((m) => m.isTranslator),
        isTrue,
      );
    });
  });
}
