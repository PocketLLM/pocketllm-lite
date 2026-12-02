import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/llamadart.dart' show KvCacheType;
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/gguf_header_parser.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/memory_estimator.dart';
import 'package:pocketllm_lite/services/model_bundle_validator.dart';

Uint8List _buildSyntheticGguf({
  required String arch,
  required int layers,
  required int embd,
  required int heads,
  required int kvHeads,
  required int contextLength,
  int? slidingWindow,
  int vocabCount = 32000,
}) {
  final builder = BytesBuilder();
  void writeU32(int v) {
    final bd = ByteData(4)..setUint32(0, v, Endian.little);
    builder.add(bd.buffer.asUint8List());
  }

  void writeU64(int v) {
    final bd = ByteData(8)
      ..setUint32(0, v & 0xFFFFFFFF, Endian.little)
      ..setUint32(4, (v >> 32) & 0xFFFFFFFF, Endian.little);
    builder.add(bd.buffer.asUint8List());
  }

  void writeStr(String s) {
    final bytes = utf8.encode(s);
    writeU64(bytes.length);
    builder.add(bytes);
  }

  void writeKvString(String k, String v) {
    writeStr(k);
    writeU32(8); // string
    writeStr(v);
  }

  void writeKvU32(String k, int v) {
    writeStr(k);
    writeU32(4); // uint32
    writeU32(v);
  }

  builder.add(ascii.encode('GGUF'));
  writeU32(3); // version 3
  writeU64(42); // tensor count
  final kvEntries = 7 + (slidingWindow != null ? 1 : 0);
  writeU64(kvEntries);

  writeKvString('general.architecture', arch);
  writeKvU32('$arch.block_count', layers);
  writeKvU32('$arch.embedding_length', embd);
  writeKvU32('$arch.attention.head_count', heads);
  writeKvU32('$arch.attention.head_count_kv', kvHeads);
  writeKvU32('$arch.context_length', contextLength);
  if (slidingWindow != null) {
    writeKvU32('$arch.attention.sliding_window', slidingWindow);
  }
  writeKvU32('$arch.vocab_size', vocabCount);
  return builder.toBytes();
}

void main() {
  group('GgufHeaderParser', () {
    test('parses architecture, KV geometry, sliding window, and vocab', () {
      final bytes = _buildSyntheticGguf(
        arch: 'qwen3',
        layers: 28,
        embd: 2048,
        heads: 16,
        kvHeads: 8,
        contextLength: 32768,
        slidingWindow: 4096,
        vocabCount: 151936,
      );
      final meta = const GgufHeaderParser().parseBytes(bytes);
      expect(meta, isNotNull);
      expect(meta!.version, 3);
      expect(meta.architecture, 'qwen3');
      expect(meta.layerCount, 28);
      expect(meta.embeddingLength, 2048);
      expect(meta.headDim, 128);
      expect(meta.effectiveKvHeads, 8);
      expect(meta.contextLength, 32768);
      expect(meta.slidingWindow, 4096);
      expect(meta.vocabSize, 151936);
      expect(meta.hasKvGeometry, isTrue);
    });

    test('returns null for non-GGUF bytes', () {
      expect(
        const GgufHeaderParser().parseBytes(Uint8List.fromList([1, 2, 3, 4])),
        isNull,
      );
    });
  });

  group('RuntimeMemoryEstimator', () {
    const header = GgufHeaderMetadata(
      version: 3,
      tensorCount: 100,
      kvCount: 12,
      architecture: 'gemma3',
      layerCount: 32,
      embeddingLength: 2048,
      attentionHeadCount: 16,
      attentionHeadCountKv: 4,
      contextLength: 32768,
      slidingWindow: 4096,
      vocabSize: 64000,
    );

    const flagshipPhone = DeviceHardwareProfile(
      totalRamGB: 12.0,
      availableRamGB: 6.5,
      cpuArchitecture: 'arm64',
      cpuCores: 8,
      hasGpuAcceleration: true,
      availableStorageGB: 40.0,
      thermalState: 'nominal',
    );

    test('caps KV cache at sliding window and scales with KV cache quant', () {
      const estimator = RuntimeMemoryEstimator();
      final f16 = estimator.estimate(
        modelBytes: 2 * 1024 * 1024 * 1024,
        contextSize: 16384,
        header: header,
        device: flagshipPhone,
        cacheTypeK: KvCacheType.f16,
        cacheTypeV: KvCacheType.f16,
      );
      final q8 = estimator.estimate(
        modelBytes: 2 * 1024 * 1024 * 1024,
        contextSize: 16384,
        header: header,
        device: flagshipPhone,
        cacheTypeK: KvCacheType.q8_0,
        cacheTypeV: KvCacheType.q8_0,
      );
      final q4 = estimator.estimate(
        modelBytes: 2 * 1024 * 1024 * 1024,
        contextSize: 16384,
        header: header,
        device: flagshipPhone,
        cacheTypeK: KvCacheType.q4_0,
        cacheTypeV: KvCacheType.q4_0,
      );

      expect(f16.effectiveKvContext, 4096);
      expect(f16.usedHeaderMetadata, isTrue);
      expect(q8.kvCacheBytes, lessThan(f16.kvCacheBytes));
      expect(q4.kvCacheBytes, lessThan(q8.kvCacheBytes));
      expect(f16.computeBufferBytes, (64000 + 2048) * 512 * 4);
      expect(f16.deviceTier, DeviceMemoryTier.highMemory);
      expect(f16.verdict, MemoryFitVerdict.safe);
    });

    test('flags overflow on constrained device RAM', () {
      const lowRam = DeviceHardwareProfile(
        totalRamGB: 3.5,
        availableRamGB: 1.4,
        cpuArchitecture: 'arm64',
        cpuCores: 8,
        hasGpuAcceleration: false,
        availableStorageGB: 8.0,
        thermalState: 'nominal',
      );
      final est = const RuntimeMemoryEstimator().estimate(
        modelBytes: 2500 * 1024 * 1024,
        contextSize: 8192,
        device: lowRam,
      );
      expect(est.deviceTier, DeviceMemoryTier.constrained);
      expect(est.verdict, MemoryFitVerdict.overflow);
    });
  });

  group('LiteRT-LM discovery & validation', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('litertlm_test_');
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test(
        'discovers .litertlm folders and loose files and marks multimodal Gemma 4',
        () async {
      File(p.join(root.path, 'gemma4-e2b', 'gemma-4-e2b-it.litertlm'))
        ..createSync(recursive: true)
        ..writeAsBytesSync([...ascii.encode('LITERTLM'), 0, 1, 2, 3]);
      File(p.join(root.path, 'qwen25-1.5b.litertlm'))
          .writeAsBytesSync([...ascii.encode('LITERTLM'), 4, 5, 6, 7]);

      final inspection = await const ModelBundleValidator()
          .inspect(Directory(p.join(root.path, 'gemma4-e2b')));
      expect(inspection.format, LocalModelFormat.liteRtLm);
      expect(inspection.liteRtLmFileCount, 1);

      final svc = LlamaCppInferenceService(modelsDirectory: () async => root);
      final models = await svc.listModels();
      final byId = {for (final m in models) m.id: m};
      expect(byId.keys, containsAll(['gemma4-e2b', 'qwen25-1.5b']));
      expect(byId['gemma4-e2b']!.supportsVision, isTrue);
      expect(byId['qwen25-1.5b']!.supportsVision, isFalse);
    });
  });
}
