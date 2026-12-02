import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/llamadart.dart'
    show
        ChatterboxTtsAdapter,
        ImageGenerationCapabilities,
        Lfm3AudioTtsAdapter,
        PocketTtsAdapter,
        Qwen3TtsAdapter,
        SopranoTtsAdapter;
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/image_studio_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/neural_tts_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/tiny_tool_router_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

class _MemStorage extends StorageService {
  final Map<String, dynamic> _map = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      _map.containsKey(key) ? _map[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    _map[key] = value;
  }
}

class _FakeImageRunner implements ImageGenerationRunner {
  String? lastPrompt;
  String? lastTaesdPath;
  bool cancelled = false;

  @override
  Future<ImageGenerationCapabilities> checkRuntime() async =>
      const ImageGenerationCapabilities(
        isSupported: true,
        backendName: 'CPU',
        supportsCancellation: true,
        maxConcurrentTasks: 1,
      );

  @override
  Future<GeneratedImageOutput> generate({
    required LocalImageModel model,
    required String prompt,
    required String negativePrompt,
    required int width,
    required int height,
    required int steps,
    required double guidanceScale,
    int? seed,
    required Directory outputDirectory,
    void Function(ImageStudioProgress progress)? onProgress,
  }) async {
    lastPrompt = prompt;
    lastTaesdPath = model.taesdPath;
    onProgress?.call(
      const ImageStudioProgress(status: 'Sampling step 1/4…', fraction: 0.25),
    );
    final outFile = File(p.join(outputDirectory.path, 'fake_gen.png'));
    await outFile.writeAsBytes([137, 80, 78, 71]);
    return GeneratedImageOutput(
      filePath: outFile.path,
      width: width,
      height: height,
      seed: seed ?? 42,
      elapsed: const Duration(milliseconds: 1200),
    );
  }

  @override
  void cancel() => cancelled = true;
}

class _FakeBgPlatform implements BackgroundRemovalPlatform {
  @override
  Future<Map<String, dynamic>> removeBackground({
    required String inputPath,
    required String outputPath,
  }) async {
    await File(outputPath).writeAsBytes([137, 80, 78, 71]);
    return {'path': outputPath, 'width': 512, 'height': 512};
  }
}

class _FakeNeuralTtsRunner implements NeuralTtsRunner {
  String? lastText;
  String? lastVoice;
  bool disposed = false;

  @override
  Future<NeuralTtsSynthesisOutput> synthesize({
    required LocalNeuralTtsModel model,
    required String text,
    String? language,
    String? voice,
  }) async {
    lastText = text;
    lastVoice = voice;
    return NeuralTtsSynthesisOutput(
      wavBytes: Uint8List.fromList([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0]),
      sampleRateHz: 24000,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  Future<void> dispose() async => disposed = true;
}

class _RouterBackend implements InferenceService {
  final String output;
  ChatRequest? captured;

  _RouterBackend(this.output);

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    captured = request;
    yield ChatToken(text: output);
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [];
  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics();
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<List<LLMModel>> listModels() async => const [];
  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}
  @override
  Future<void> unloadModel(String modelId) async {}
}

class _MainChatBackend implements InferenceService {
  ChatRequest? captured;

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    captured = request;
    final hasCalcResult = request.messages.any((m) => m.content.contains('42'));
    yield ChatToken(
      text:
          hasCalcResult ? 'The answer is 42.' : 'No tool result was provided.',
    );
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [];
  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics();
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<List<LLMModel>> listModels() async => const [];
  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}
  @override
  Future<void> unloadModel(String modelId) async {}
}

void main() {
  group('Gap 3: Image Studio (Stable Diffusion + Background Removal)', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocketllm_img_studio_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test(
        'discovers SD checkpoints with TAESD, unloads LLM before generating, and removes BG',
        () async {
      final modelsDir = Directory(p.join(tempDir.path, 'image_models'))
        ..createSync(recursive: true);
      File(p.join(modelsDir.path, 'sdxs-512-tiny_Q8_0.gguf'))
          .writeAsBytesSync([1, 2, 3, 4]);
      final taesd = File(p.join(modelsDir.path, 'taesd.safetensors'))
        ..writeAsBytesSync([5, 6]);

      var unloadedLlm = false;
      final runner = _FakeImageRunner();
      final studio = ImageStudioService(
        runner: runner,
        bgPlatform: _FakeBgPlatform(),
        unloadActiveLlm: () async => unloadedLlm = true,
        documentsDirectory: () async => tempDir,
        isBgRemovalSupported: () => true,
      );

      final models = await studio.listImageModels();
      expect(models.length, 1);
      expect(models.single.name, 'sdxs-512-tiny_Q8_0');
      expect(models.single.taesdPath, taesd.path);

      final out = await studio.generateImage(
        model: models.single,
        prompt: 'A quiet lantern in snow',
        steps: 4,
        guidanceScale: 1.0,
      );
      expect(unloadedLlm, isTrue);
      expect(runner.lastPrompt, 'A quiet lantern in snow');
      expect(runner.lastTaesdPath, taesd.path);
      expect(File(out.filePath).existsSync(), isTrue);

      final cutout = await studio.removeBackground(out.filePath);
      expect(cutout.width, 512);
      expect(File(cutout.filePath).existsSync(), isTrue);
    });
  });

  group('Gap 6: Neural TTS via llamadart TextToSpeechEngine', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocketllm_neural_tts_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test(
        'infers adapters, discovers model+projector bundles, and synthesizes WAV',
        () async {
      expect(
        NeuralTtsService.inferFamilyFromFilename('qwen3-tts-0.6b.gguf'),
        NeuralTtsFamily.qwen3Tts,
      );
      expect(
        NeuralTtsService.inferFamilyFromFilename('lfm3-audio.gguf'),
        NeuralTtsFamily.lfm3Audio,
      );
      expect(
        NeuralTtsService.inferFamilyFromFilename('chatterbox-turbo.gguf'),
        NeuralTtsFamily.chatterbox,
      );
      expect(
        NeuralTtsService.inferFamilyFromFilename('soprano-80m.gguf'),
        NeuralTtsFamily.soprano,
      );
      expect(
        NeuralTtsService.inferFamilyFromFilename('pocket-tts-kyutai.gguf'),
        NeuralTtsFamily.pocketTts,
      );

      final bundleDir =
          Directory(p.join(tempDir.path, 'tts_models', 'pocket-tts-en'))
            ..createSync(recursive: true);
      File(p.join(bundleDir.path, 'pocket-tts-en.gguf'))
          .writeAsBytesSync(List.filled(64, 1));
      File(p.join(bundleDir.path, 'mmproj-pocket-tts.gguf'))
          .writeAsBytesSync(List.filled(16, 2));

      final storage = _MemStorage();
      final runner = _FakeNeuralTtsRunner();
      final service = NeuralTtsService(
        runner: runner,
        storage: storage,
        documentsDirectory: () async => tempDir,
      );

      final models = await service.listModels();
      expect(models.length, 1);
      expect(models.single.projectorPath, isNotNull);
      expect(models.single.adapter, isA<PocketTtsAdapter>());

      // Adapter mapping smoke check for all supported families.
      expect(
        LocalNeuralTtsModel(
          id: 'q',
          name: 'q',
          modelPath: 'q.gguf',
          family: NeuralTtsFamily.qwen3Tts,
          sizeBytes: 1,
        ).adapter,
        isA<Qwen3TtsAdapter>(),
      );
      expect(
        LocalNeuralTtsModel(
          id: 'l',
          name: 'l',
          modelPath: 'l.gguf',
          family: NeuralTtsFamily.lfm3Audio,
          sizeBytes: 1,
        ).adapter,
        isA<Lfm3AudioTtsAdapter>(),
      );
      expect(
        LocalNeuralTtsModel(
          id: 'c',
          name: 'c',
          modelPath: 'c.gguf',
          family: NeuralTtsFamily.chatterbox,
          sizeBytes: 1,
        ).adapter,
        isA<ChatterboxTtsAdapter>(),
      );
      expect(
        LocalNeuralTtsModel(
          id: 's',
          name: 's',
          modelPath: 's.gguf',
          family: NeuralTtsFamily.soprano,
          sizeBytes: 1,
        ).adapter,
        isA<SopranoTtsAdapter>(),
      );

      // Unselected returns null (system TTS fallback).
      expect(await service.synthesize('Hello'), isNull);

      // Selected neural model synthesizes WAV bytes.
      await service.setSelectedModel('pocket-tts-en', voice: 'alba');
      final wav = await service.synthesize('Hello world');
      expect(wav, isNotNull);
      expect(wav!.wavBytes.length, greaterThan(4));
      expect(runner.lastText, 'Hello world');
      expect(runner.lastVoice, 'alba');
    });
  });

  group('Gap 7: Tiny Function-Calling Router (FunctionGemma 270M)', () {
    test(
        'routes first-pass tool call through tiny sidecar and hands result to main model',
        () async {
      final routerBackend = _RouterBackend(
        '{"tool":"calculator","arguments":{"expression":"6 * 7"}}',
      );
      final mainBackend = _MainChatBackend();

      final pipeline = GenerationPipeline(
        resolveInference: (modelId) async =>
            modelId == 'functiongemma-270m' ? routerBackend : mainBackend,
        toolService: ToolCallingService(),
      );

      final result = await pipeline.complete(
        const ChatRequest(
          modelId: 'main-chat-model',
          messages: [
            ChatRequestMessage(role: 'user', content: 'What is 6 times 7?'),
          ],
        ),
        options: const GenerationOptions(
          enableMemory: false,
          enableTools: true,
          allowedTools: {'calculator'},
          toolRouterModelId: 'functiongemma-270m',
        ),
      );

      // Tiny router ran with deterministic zero-temp, no-thinking settings.
      expect(routerBackend.captured, isNotNull);
      expect(routerBackend.captured!.temperature, 0.0);
      expect(routerBackend.captured!.enableThinking, isFalse);

      // Tool executed and main model received the grounded result directly.
      expect(result.toolResults.length, 1);
      expect(result.toolResults.single.call.name, 'calculator');
      expect(result.text, 'The answer is 42.');
      expect(mainBackend.captured!.requireToolCall, isFalse);
    });

    test('persists router model id cleanly in storage', () async {
      final storage = _MemStorage();
      final service = TinyToolRouterService(storage: storage);
      expect(service.configuredModelId, isNull);
      await service.setConfiguredModelId('functiongemma-270m');
      expect(service.configuredModelId, 'functiongemma-270m');
      await service.setConfiguredModelId(null);
      expect(service.configuredModelId, isNull);
    });
  });
}
