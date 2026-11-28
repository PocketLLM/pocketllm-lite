import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/features/model_browser/domain/hf_model.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';

void main() {
  group('ModelStorageService.folderIdForFilename', () {
    test('normalizes nested Hugging Face GGUF paths consistently', () {
      expect(
        ModelStorageService.folderIdForFilename(
          'Q4_K_M/Qwen3-1.7B-Q4_K_M.gguf',
        ),
        'qwen3-1.7b-q4_k_m',
      );
      expect(
        ModelStorageService.folderIdForFilename(
          'SmolVLM-500M-Instruct-Q8_0.gguf',
        ),
        'smolvlm-500m-instruct-q8_0',
      );
    });
  });

  group('HFModelFile quantization extraction', () {
    test('detects Q4_K_M, Q4_K_S, IQ4_XS, BF16, F16', () {
      for (final entry in {
        'Qwen3-1.7B-Q4_K_M.gguf': 'Q4_K_M',
        'Llama-3.2-1B-Q4_K_S.gguf': 'Q4_K_S',
        'DeepSeek-IQ4_XS.gguf': 'IQ4_XS',
        'Model-BF16.gguf': 'BF16',
        'Model-F16.gguf': 'F16',
      }.entries) {
        final file = HFModelFile.fromJson(
          {
            'path': entry.key,
            'size': 1024,
            'oid': 'abc',
          },
          'owner/repo',
        );
        expect(file.type, entry.value);
      }
    });
  });

  group('LlamaCppInferenceService discovery resilience', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocketllm_gguf_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('skips mmproj-only folder without hiding valid GGUF models', () async {
      // Folder 1: mmproj-only folder (previously crashed ModelManager scan!)
      final mmprojDir = Directory(p.join(tempDir.path, 'mmproj-only'))
        ..createSync(recursive: true);
      File(p.join(mmprojDir.path, 'mmproj-model-f16.gguf'))
          .writeAsBytesSync([0x47, 0x47, 0x55, 0x46, 0, 0, 0, 0]);

      // Folder 2: valid GGUF model + companion projector
      final validDir = Directory(p.join(tempDir.path, 'qwen3-1.7b-q4_k_m'))
        ..createSync(recursive: true);
      File(p.join(validDir.path, 'Qwen3-1.7B-Q4_K_M.gguf'))
          .writeAsBytesSync([0x47, 0x47, 0x55, 0x46, 1, 2, 3, 4]);
      File(p.join(validDir.path, 'mmproj-qwen.gguf'))
          .writeAsBytesSync([0x47, 0x47, 0x55, 0x46, 5, 6]);

      final service = LlamaCppInferenceService(
        modelsDirectory: () async => tempDir,
      );

      final found = await service.discover();
      expect(found.length, 1);
      expect(found.single.id, 'qwen3-1.7b-q4_k_m');
      expect(found.single.projector, isNotNull);
    });
  });
}
