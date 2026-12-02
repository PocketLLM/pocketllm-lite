import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/character_card_parser.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/prompt_template_engine.dart';
import 'package:pocketllm_lite/services/search/base.dart';
import 'package:pocketllm_lite/services/search/router.dart';
import 'package:pocketllm_lite/services/search/search_schema.dart';
import 'package:pocketllm_lite/services/search/search_settings.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

class _MultiSearchInference implements InferenceService {
  int round = 0;

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    round++;
    if (round <= 3) {
      yield ChatToken(
        text: '{"tool":"web_search","arguments":{"query":"query $round"}}',
      );
      return;
    }
    yield const ChatToken(text: 'Done with results.');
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

class _FakeExtractor extends ContentExtractor {
  int calls = 0;

  @override
  ProviderInfo get info => const ProviderInfo(
        id: 'fake_reader',
        name: 'Fake Reader',
        tier: SearchTier.free,
        priority: 1,
        blurb: 'Fake',
        hosts: ['fake.local'],
      );

  @override
  Future<String> extract(Uri url, ProviderConfig config) async {
    calls++;
    return 'Markdown content from ${url.host} ' * 30;
  }
}

Uint8List _buildPngWithCharaChunk(Map<String, dynamic> cardJson) {
  final out = BytesBuilder();
  // PNG magic
  out.add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

  void addChunk(String type, List<int> data) {
    final len = ByteData(4)..setUint32(0, data.length, Endian.big);
    out.add(len.buffer.asUint8List());
    out.add(ascii.encode(type));
    out.add(data);
    out.add(const [0, 0, 0, 0]); // dummy CRC
  }

  final payload = base64Encode(utf8.encode(jsonEncode(cardJson)));
  final textData = [...ascii.encode('chara'), 0, ...ascii.encode(payload)];
  addChunk('tEXt', textData);
  addChunk('IEND', const []);
  return out.toBytes();
}

void main() {
  group('SearchSettings allowlist & SearchRouter.fetchPage', () {
    test(
        'allows exact domain and subdomains, blocks unlisted hosts before fetch',
        () async {
      final extractor = _FakeExtractor();
      final source = StaticSearchConfigSource(
        SearchRuntimeConfig(
          settings: SearchSettings(
            readUrlAllowlist: SearchSettings.normalizeAllowlist(
              const ['https://Wikipedia.org/wiki/Test', 'docs.flutter.dev'],
            ),
          ),
          credentials: const {},
        ),
      );
      final router = SearchRouter(
        providers: const [],
        extractors: [extractor],
        configSource: source,
      );

      final ok = await router.fetchPage(
        Uri.parse('https://en.wikipedia.org/wiki/Dart'),
      );
      expect(ok.markdown, contains('en.wikipedia.org'));
      expect(extractor.calls, 1);

      await expectLater(
        () => router.fetchPage(Uri.parse('https://evil.example.com/secret')),
        throwsA(
          isA<SearchUnavailableError>().having(
            (e) => e.message,
            'message',
            contains('allowlist'),
          ),
        ),
      );
      // Blocked before extractor was even called.
      expect(extractor.calls, 1);
      router.dispose();
    });
  });

  group('Per-turn search budget', () {
    test('blocks web_search once maxSearchCallsPerTurn is exhausted', () async {
      final toolService = ToolCallingService();
      toolService.registerTool(
        ToolDefinition(
          name: 'web_search',
          description: 'Mock search',
          parameters: {
            'type': 'object',
            'properties': {
              'query': {'type': 'string'},
            },
            'required': ['query'],
          },
          handler: (args) async => 'Result for ${args['query']}',
        ),
      );
      final pipeline = GenerationPipeline(
        resolveInference: (_) async => _MultiSearchInference(),
        toolService: toolService,
      );

      final result = await pipeline.complete(
        const ChatRequest(
          modelId: 'test',
          messages: [ChatRequestMessage(role: 'user', content: 'Research x')],
        ),
        options: const GenerationOptions(
          enableTools: true,
          allowedTools: {'web_search'},
          maxSearchCallsPerTurn: 2,
        ),
      );

      expect(result.toolResults, hasLength(3));
      expect(result.toolResults[0].success, isTrue);
      expect(result.toolResults[1].success, isTrue);
      expect(result.toolResults[2].success, isFalse);
      expect(result.toolResults[2].blockedByPolicy, isTrue);
      expect(result.toolResults[2].error, contains('budget reached'));
    });
  });

  group('CharacterCardParser', () {
    test('parses Character Card V2 embedded in PNG tEXt chara chunk', () {
      final pngBytes = _buildPngWithCharaChunk({
        'spec': 'chara_card_v2',
        'data': {
          'name': 'Ada',
          'creator': 'Lovelace Lab',
          'description': '{{char}} is a sharp analytical engine mathematician.',
          'personality': 'Curious, precise',
          'tags': ['math', 'history'],
        },
      });

      final card = const CharacterCardParser().parseBytes(pngBytes);
      expect(card, isNotNull);
      expect(card!.name, 'Ada');
      expect(card.creator, 'Lovelace Lab');
      expect(card.systemPrompt, contains('Ada is a sharp analytical engine'));
      expect(card.tags, ['math', 'history']);

      final persona = card.toPersona();
      expect(persona.avatarSeed, startsWith('av1_'));
      expect(persona.name, 'Ada');
    });
  });

  group('PromptTemplateEngine', () {
    test('extracts custom select/text params and resolves built-in tags', () {
      const engine = PromptTemplateEngine();
      const tpl = 'Hello {user_name}, today is {date} ({weekday}). '
          'Respond in a {tone:concise|detailed} tone for {audience}.';

      final params = engine.extractParameters(tpl);
      expect(params.map((p) => p.name), ['tone', 'audience']);
      expect(params.first.isSelect, isTrue);
      expect(params.first.options, ['concise', 'detailed']);

      final rendered = engine.render(
        tpl,
        userName: 'Prashant',
        values: const {'audience': 'engineers'},
        now: DateTime(2026, 12, 1, 9, 5),
      );
      expect(
        rendered,
        'Hello Prashant, today is 2026-12-01 (Tuesday). '
        'Respond in a concise tone for engineers.',
      );
    });
  });
}
