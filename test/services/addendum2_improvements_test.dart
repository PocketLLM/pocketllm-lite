import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:llamadart/llamadart.dart' show ComputeDevice;
import 'package:pocketllm_lite/core/constants/system_prompt_presets.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/model_browser/domain/hf_model.dart';
import 'package:pocketllm_lite/services/context_compactor.dart';
import 'package:pocketllm_lite/services/huggingface_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/prompt_template_engine.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Rolling-merge compaction checkpoints', () {
    test('CompactionCheckpoint roundtrips JSON and reads legacy string', () {
      final cp = CompactionCheckpoint(
        summary: 'User chose SQLite over Hive.',
        compactedMessageCount: 6,
        summaryTokens: 12,
        updatedAt: DateTime.utc(2026, 12, 1, 21, 0),
      );
      final decoded = CompactionCheckpoint.fromRaw(cp.toJson());
      expect(decoded, isNotNull);
      expect(decoded!.summary, cp.summary);
      expect(decoded.compactedMessageCount, 6);
      expect(decoded.summaryTokens, 12);

      final legacy = CompactionCheckpoint.fromRaw('Legacy plain summary');
      expect(legacy, isNotNull);
      expect(legacy!.summary, 'Legacy plain summary');
      expect(legacy.compactedMessageCount, 0);
      expect(CompactionCheckpoint.fromRaw('   '), isNull);
    });

    test(
        'second compaction only passes new delta turns and merges into previous summary',
        () async {
      final compactor = SummarizationContextCompactor();
      // 12 total messages: turns 0..3 already compacted, turns 4..11 (8 active
      // turns * ~120 tokens ≈ 960 tokens) exceed 75% of 1024.
      final messages = List.generate(
        12,
        (i) => ChatMessage(
          role: i.isEven ? 'user' : 'assistant',
          content: 'Turn $i ${'delta compaction detail ' * 28}',
          timestamp: DateTime.utc(2026, 12, 1, 0, i),
        ),
      );

      final capturedTurns = <String>[];
      String? capturedPrevious;

      final result = await compactor.compact(
        CompactionRequest(
          messages: messages,
          maxContextTokens: 1024,
          conversationId: 'conv-rolling-merge',
          rollingSummary: 'Earlier summary covering turns 0..3.',
          previouslyCompactedCount: 4,
          responseReservationTokens: 128,
        ),
        summarizer: (older, prev) async {
          capturedPrevious = prev;
          capturedTurns.addAll(older.map((m) => m.content));
          return 'Merged summary covering turns 0..9.';
        },
      );

      expect(result.status, CompactionStatus.compacted);
      expect(capturedPrevious, 'Earlier summary covering turns 0..3.');
      expect(capturedTurns, isNotEmpty);
      // Turns 0..3 must NOT be re-sent to the summarizer.
      for (final sent in capturedTurns) {
        expect(sent, isNot(startsWith('Turn 0 ')));
        expect(sent, isNot(startsWith('Turn 1 ')));
        expect(sent, isNot(startsWith('Turn 2 ')));
        expect(sent, isNot(startsWith('Turn 3 ')));
      }
      expect(result.compactedMessageCount, greaterThan(4));
      expect(result.rollingSummary, 'Merged summary covering turns 0..9.');
    });
  });

  group('ComputeDevice selection & parsing', () {
    test('parses valid accelerator keys and defaults unknown values to auto',
        () {
      expect(
        LlamaCppInferenceService.parseComputeDevice('cpu'),
        ComputeDevice.cpu,
      );
      expect(
        LlamaCppInferenceService.parseComputeDevice('GPU'),
        ComputeDevice.gpu,
      );
      expect(
        LlamaCppInferenceService.parseComputeDevice('npu'),
        ComputeDevice.npu,
      );
      expect(
        LlamaCppInferenceService.parseComputeDevice('unknown'),
        ComputeDevice.auto,
      );
      expect(
        LlamaCppInferenceService.parseComputeDevice(null),
        ComputeDevice.auto,
      );
    });

    test('configureRuntime updates computeDevice without breaking defaults',
        () {
      final service = LlamaCppInferenceService();
      expect(service.computeDevice, ComputeDevice.auto);
      service.configureRuntime(computeDevice: ComputeDevice.npu);
      expect(service.computeDevice, ComputeDevice.npu);
    });
  });

  group('Web search citation grounding', () {
    test('tool instructions forbid inventing URLs and stay compact', () {
      final service = ToolCallingService();
      final prompt = service.getToolSystemInstructions(
        allowedTools: const {'web_search', 'fetch_url', 'calculator'},
      );
      expect(prompt, contains('Cite ONLY returned tool URLs'));
      expect(prompt, contains('unanswered'));
    });
  });

  group('Hugging Face LiteRT-LM discovery', () {
    test('HFModelFile extracts LITERTLM quantization tags cleanly', () {
      final int4 = HFModelFile.fromJson(
        const {'path': 'gemma-4-e2b-it-int4.litertlm', 'size': 2048},
        'google/gemma-4-E2B-it-litert-lm',
      );
      expect(int4.type, 'LITERTLM INT4');

      final generic = HFModelFile.fromJson(
        const {'path': 'qwen3-1.7b.litertlm', 'size': 1024},
        'litert-community/Qwen3',
      );
      expect(generic.type, 'LITERTLM');
    });

    test('getModelFiles returns .litertlm alongside standalone .gguf weights',
        () async {
      FlutterSecureStorage.setMockInitialValues(const {});
      Uri? requestedSearchUri;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/models') {
          requestedSearchUri = request.url;
          return http.Response(jsonEncode(const []), 200);
        }
        return http.Response(
          jsonEncode([
            {
              'type': 'file',
              'path': 'gemma-4-e2b-int4.litertlm',
              'size': 2100000000,
              'oid': 'a1',
            },
            {
              'type': 'file',
              'path': 'gemma-4-e2b-Q4_K_M.gguf',
              'size': 2400000000,
              'oid': 'a2',
            },
            {
              'type': 'file',
              'path': 'mmproj-gemma-f16.gguf',
              'size': 400000000,
              'oid': 'a3',
            },
            {
              'type': 'file',
              'path': 'split-00002-of-00002.gguf',
              'size': 900000000,
              'oid': 'a4',
            },
          ]),
          200,
        );
      });

      final policy = NetworkPolicyService.test();
      final service = HuggingFaceService(
        network: NetworkGateway(client: mockClient, policy: policy),
      );

      final files = await service.getModelFiles('litert-community/demo');
      expect(files.map((f) => f.filename), [
        'gemma-4-e2b-int4.litertlm',
        'gemma-4-e2b-Q4_K_M.gguf',
      ]);

      await service.searchModels(query: 'litert', library: 'all');
      expect(requestedSearchUri, isNotNull);
      expect(requestedSearchUri!.queryParameters.containsKey('library'), false);
    });
  });

  group('Concise & Offline Translator presets', () {
    test('includes concise assistant and template-driven offline translator',
        () {
      const engine = PromptTemplateEngine();
      final titles =
          SystemPromptPresets.presets.map((p) => p['title']).toList();
      expect(titles, contains('Concise Personal Assistant'));
      expect(titles, contains('Offline Translator'));

      final translator = SystemPromptPresets.presets
          .firstWhere((p) => p['title'] == 'Offline Translator')['content']!;
      final expandedDefault = engine.render(translator);
      expect(expandedDefault, contains('English'));

      final expandedJapanese = engine.render(
        translator,
        values: const {'target_language': 'Japanese'},
      );
      expect(expandedJapanese, contains('Japanese'));
    });
  });
}
