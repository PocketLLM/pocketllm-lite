import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:llamadart/llamadart.dart' show ComputeDevice, KvCacheType;
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/load_recovery_guard.dart';
import 'package:pocketllm_lite/services/local_inference_service.dart';
import 'package:pocketllm_lite/services/local_ocr_service.dart';
import 'package:pocketllm_lite/services/local_runtime_router.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/offline_translator_service.dart';
import 'package:pocketllm_lite/services/openai_server_service.dart';

class _FakeTranslatorPlatform implements OfflineTranslatorPlatform {
  final Set<String> downloaded;
  final List<String> downloadCalls = [];
  String? detectedCode;

  _FakeTranslatorPlatform({Set<String>? initialDownloaded})
      : downloaded = Set.of(initialDownloaded ?? const {'en', 'es'});

  @override
  Future<void> deleteModel(String languageCode) async {
    downloaded.remove(languageCode);
  }

  @override
  Future<void> downloadModel(String languageCode,
      {bool wifiOnly = false}) async {
    downloadCalls.add(languageCode);
    downloaded.add(languageCode);
  }

  @override
  Future<String?> identifyLanguage(String text) async => detectedCode ?? 'en';

  @override
  Future<List<String>> listDownloadedModels() async =>
      downloaded.toList()..sort();

  @override
  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final missing = <String>[
      if (!downloaded.contains(sourceLanguage)) sourceLanguage,
      if (!downloaded.contains(targetLanguage)) targetLanguage,
    ];
    if (missing.isNotEmpty) {
      throw PlatformException(
        code: 'PACK_MISSING',
        message: 'Missing packs',
        details: missing,
      );
    }
    return '[$sourceLanguage->$targetLanguage] $text';
  }
}

class _FakeOcrPlatform implements OcrPlatform {
  final String text;
  _FakeOcrPlatform(this.text);

  @override
  Future<Map<String, dynamic>> recognize(String imagePath) async => {
        'text': text,
        'confidence': 0.98,
      };
}

class _StrictOfflinePolicy extends NetworkPolicyService {
  bool offline;
  _StrictOfflinePolicy(this.offline) : super.test();

  @override
  bool get isStrictOfflineMode => offline;
}

class _StubServerInference implements InferenceService {
  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    yield const ChatToken(text: 'hello from ui');
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [0.1];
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
  group('Gap 1: LiteRT-LM runtime routing & audio capability', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocketllm_litert_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test(
        'LocalRuntimeRouter distinguishes liteRtLm vs llamaCpp and exposes Gemma 4 audio',
        () async {
      final litertDir = Directory(p.join(tempDir.path, 'gemma-4-e2b-it'))
        ..createSync(recursive: true);
      File(p.join(litertDir.path, 'gemma-4-e2b-it-int4.litertlm'))
          .writeAsBytesSync(utf8.encode('LITERTLM01234567'));

      final ggufDir = Directory(p.join(tempDir.path, 'qwen3-1.7b'))
        ..createSync(recursive: true);
      File(p.join(ggufDir.path, 'qwen3-1.7b-Q4_K_M.gguf'))
          .writeAsBytesSync(utf8.encode('GGUF01234567'));

      final llama = LlamaCppInferenceService(
        modelsDirectory: () async => tempDir,
      );
      final router = LocalRuntimeRouter(
        llama: llama,
        cactus: LocalInferenceService(),
      );

      expect(await router.runtimeFor('gemma-4-e2b-it'), LocalRuntime.liteRtLm);
      expect(await router.runtimeFor('qwen3-1.7b'), LocalRuntime.llamaCpp);

      final models = await llama.listModels();
      final gemma4 = models.firstWhere((m) => m.id == 'gemma-4-e2b-it');
      final qwen = models.firstWhere((m) => m.id == 'qwen3-1.7b');
      expect(gemma4.supportsVision, isTrue);
      expect(gemma4.supportsAudio, isTrue);
      expect(qwen.supportsAudio, isFalse);
    });
  });

  group('Gap 2: Crash-learned context limit & load recovery', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('pocketllm_recovery_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    test(
        'detects unclosed crash sentinel on restart, steps down params, and persists ceiling',
        () {
      final stateFile = File(p.join(tempDir.path, 'recovery.json'));

      // Run 1: begins loading at 8192 / f16 / gpu and gets OOM-killed before markLoadSucceeded.
      final firstRun = LoadRecoveryGuard(stateFile: stateFile);
      final plan1 = firstRun.beginLoad(
        modelId: 'llama-3.2-3b',
        contextSize: 8192,
        kvCacheType: KvCacheType.f16,
        computeDevice: ComputeDevice.gpu,
      );
      expect(plan1.contextSize, 8192);
      expect(plan1.recoveryEvent, isNull);
      expect(stateFile.existsSync(), isTrue);

      // Run 2 (fresh process after crash): reads sentinel and auto-steps down.
      final secondRun = LoadRecoveryGuard(stateFile: stateFile);
      final plan2 = secondRun.beginLoad(
        modelId: 'llama-3.2-3b',
        contextSize: 8192,
        kvCacheType: KvCacheType.f16,
        computeDevice: ComputeDevice.gpu,
      );
      expect(plan2.contextSize, 4096);
      expect(plan2.kvCacheType, KvCacheType.q8_0);
      expect(plan2.computeDevice, ComputeDevice.cpu);
      expect(plan2.recoveryEvent, isNotNull);
      expect(plan2.recoveryEvent!.recoveredFromCrash, isTrue);

      secondRun.markLoadSucceeded('llama-3.2-3b');

      // Run 3: learned ceiling stays active even after clean restart.
      final thirdRun = LoadRecoveryGuard(stateFile: stateFile);
      final plan3 = thirdRun.beginLoad(
        modelId: 'llama-3.2-3b',
        contextSize: 8192,
        kvCacheType: KvCacheType.f16,
        computeDevice: ComputeDevice.gpu,
      );
      expect(plan3.contextSize, 4096);
      expect(plan3.recoveryEvent?.recoveredFromCrash, isFalse);

      // Explicit user override clears the learned ceiling.
      thirdRun.markLoadSucceeded('llama-3.2-3b');
      thirdRun.clearCeiling('llama-3.2-3b');
      expect(thirdRun.ceilingFor('llama-3.2-3b'), isNull);
    });
  });

  group('Gap 4: ML Kit offline & camera translator', () {
    test(
        'translates offline, flags missing packs, gates downloads by Strict Offline, and supports Camera OCR',
        () async {
      final platform = _FakeTranslatorPlatform(initialDownloaded: {'en', 'es'});
      final policy = _StrictOfflinePolicy(true);
      final tempDir =
          Directory.systemTemp.createTempSync('pocketllm_ocr_trans_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final ocr = LocalOcrService(
        platform: _FakeOcrPlatform('Hola mundo'),
        isSupported: () => true,
        temporaryDirectory: () async => tempDir,
      );
      final service = OfflineTranslatorService(
        platform: platform,
        ocrService: ocr,
        networkPolicy: policy,
        isSupported: () => true,
      );

      // Instant offline translation with downloaded packs.
      final res = await service.translate(
        text: 'Hello',
        sourceLanguage: OfflineTranslatorService.autoDetectCode,
        targetLanguage: 'es',
      );
      expect(res.translatedText, '[en->es] Hello');
      expect(res.autoDetected, isTrue);
      expect(res.sourceLanguage, 'en');

      // Missing pack throws typed TranslationPackMissingError (never auto-downloads).
      await expectLater(
        () => service.translate(
          text: 'Hello',
          sourceLanguage: 'en',
          targetLanguage: 'ja',
        ),
        throwsA(
          isA<TranslationPackMissingError>()
              .having((e) => e.missingLanguageCodes, 'missing', contains('ja')),
        ),
      );
      expect(platform.downloadCalls, isEmpty);

      // Strict Offline blocks explicit pack download.
      await expectLater(
        () => service.downloadLanguagePack('ja'),
        throwsA(isA<NetworkPolicyError>()),
      );
      expect(platform.downloadCalls, isEmpty);

      // Disabling Strict Offline allows download, then offline translate works.
      policy.offline = false;
      await service.downloadLanguagePack('ja');
      expect(platform.downloadCalls, ['ja']);

      // Camera / photo OCR + offline translate.
      platform.detectedCode = 'es';
      final camRes = await service.translateImageBytes(
        imageBytes: Uint8List.fromList([1, 2, 3, 4]),
        targetLanguage: 'en',
      );
      expect(camRes.sourceText, 'Hola mundo');
      expect(camRes.translatedText, '[es->en] Hola mundo');
    });
  });

  group('Gap 5: LAN browser chat UI at /ui', () {
    late OpenAiServerService server;
    late Uri baseUri;
    const key = 'lan-ui-secret-key';

    setUp(() async {
      final inference = _StubServerInference();
      server = OpenAiServerService(
        pipeline: GenerationPipeline(resolveInference: (_) async => inference),
        listModels: () async => const [
          LLMModel(
            id: 'gemma-4-e2b',
            name: 'Gemma 4 E2B',
            backend: InferenceBackend.local,
            isDownloaded: true,
          ),
        ],
        embed: inference.generateEmbeddings,
      );
      await server.startServer(
        const OpenAiServerConfig(enabled: true, port: 0, apiKey: key),
      );
      baseUri = Uri.parse('http://127.0.0.1:${server.boundPort}');
    });

    tearDown(() => server.stopServer());

    test(
        'serves self-contained /ui without secrets, enforces Host & Origin hardening',
        () async {
      final uiResp = await http.get(baseUri.resolve('/ui'));
      expect(uiResp.statusCode, 200);
      expect(uiResp.headers['content-type'], contains('text/html'));
      expect(uiResp.headers['x-frame-options'], 'DENY');
      expect(uiResp.headers['content-security-policy'],
          contains("connect-src 'self'"));
      expect(uiResp.body, contains('Blorple'));
      expect(uiResp.body, isNot(contains(key)));

      // Root redirects to /ui.
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final rootReq = await client.getUrl(baseUri.resolve('/'));
      rootReq.followRedirects = false;
      final rootResp = await rootReq.close();
      expect(rootResp.statusCode, 302);
      expect(rootResp.headers.value(HttpHeaders.locationHeader), '/ui');

      // DNS-rebinding Host header is still rejected on /ui.
      final evilHostReq = await client.getUrl(baseUri.resolve('/ui'));
      evilHostReq.headers.host = 'evil.example';
      final evilHostResp = await evilHostReq.close();
      expect(evilHostResp.statusCode, 403);

      // Same-origin fetch from /ui works with valid Bearer key.
      final sameOriginResp = await http.post(
        baseUri.resolve('/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $key',
          'Content-Type': 'application/json',
          'Origin': 'http://127.0.0.1:${server.boundPort}',
        },
        body: jsonEncode({
          'model': 'gemma-4-e2b',
          'messages': [
            {'role': 'user', 'content': 'hi'}
          ],
        }),
      );
      expect(sameOriginResp.statusCode, 200);
      expect(
        jsonDecode(sameOriginResp.body)['choices'][0]['message']['content'],
        'hello from ui',
      );

      // Cross-origin request is still blocked with 403.
      final crossOriginResp = await http.post(
        baseUri.resolve('/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $key',
          'Content-Type': 'application/json',
          'Origin': 'https://evil.example',
        },
        body: jsonEncode({
          'model': 'gemma-4-e2b',
          'messages': [
            {'role': 'user', 'content': 'hi'}
          ],
        }),
      );
      expect(crossOriginResp.statusCode, 403);
    });
  });
}
