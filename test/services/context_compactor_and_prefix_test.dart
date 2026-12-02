import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/services/context_budget_manager.dart';
import 'package:pocketllm_lite/services/context_compactor.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/prompt_composer.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

class _TruncatedToolBackend implements InferenceService {
  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    yield const ChatToken(text: 'Checking that for you.\n');
    yield const ChatToken(
      text: '{"tool":"calculator","arguments":{"expression":"(12+8)*',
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
  group('ContextCompactor contract', () {
    List<ChatMessage> makeTurns(int count, int repeatWords) {
      return List.generate(
        count,
        (i) => ChatMessage(
          role: i.isEven ? 'user' : 'assistant',
          content: 'Turn $i ${'context filler word ' * repeatWords}',
          timestamp: DateTime.utc(2026, 12, 1, 0, i),
        ),
      );
    }

    test('proactively compacts via summarization above 75% threshold',
        () async {
      final events = <CompactionEvent>[];
      final compactor = ChainedContextCompactor();
      // ~8 turns * ~110 tokens = ~880 tokens > 75% of 1024 (768 tokens),
      // even though under 100% of 1024 when reservation is small.
      final messages = makeTurns(8, 22);

      final result = await compactor.compact(
        CompactionRequest(
          messages: messages,
          maxContextTokens: 1024,
          conversationId: 'conv-75',
          responseReservationTokens: 128,
        ),
        summarizer: (older, prev) async =>
            '{"facts":["User asked 6 earlier turns"],"unresolved_questions":[],"decisions":[],"references":[],"task_state":[]}',
        onEvent: events.add,
      );

      expect(result.status, CompactionStatus.compacted);
      expect(result.rollingSummary, contains('User asked 6 earlier turns'));
      expect(result.tokensAfter, lessThan(result.tokensBefore));
      expect(events.first.isRunning, isTrue);
      expect(events.last.isRunning, isFalse);
      expect(events.last.status, CompactionStatus.compacted);
    });

    test('falls back to TruncationContextCompactor when summarizer fails',
        () async {
      final compactor = ChainedContextCompactor();
      final messages = makeTurns(12, 40);

      final result = await compactor.compact(
        CompactionRequest(
          messages: messages,
          maxContextTokens: 800,
          conversationId: 'conv-fallback',
          toolSchemaCount: 2,
          responseReservationTokens: 128,
        ),
        summarizer: (_, __) async =>
            throw const ContextSummaryError('summarizer failed'),
      );

      expect(result.status, CompactionStatus.truncatedFallback);
      expect(result.omittedMessageCount, greaterThan(0));
      expect(result.fittedMessages.last.content, messages.last.content);
    });
  });

  group('PromptComposer prefix stability', () {
    test(
        'keeps stableSystemPrompt byte-identical when memory/docs/runtime vary',
        () {
      const composer = PromptComposer();
      final turn1 = composer.composePrefixStable(
        basePolicy: 'Be honest.',
        persona: 'You are a concise helper.',
        skillIndex: const ['- zeta: Z skill', '- alpha: A skill'],
        toolInstructions: '### TOOLS\n- calculator',
        memoryContext: '- likes coffee',
        documentContext: 'Doc excerpt A',
        runtimeContext: '[RUNTIME_CONTEXT]\ntime: 10:00\n[/RUNTIME_CONTEXT]',
      );
      final turn2 = composer.composePrefixStable(
        basePolicy: 'Be honest.',
        persona: 'You are a concise helper.',
        skillIndex: const ['- alpha: A skill', '- zeta: Z skill'],
        toolInstructions: '### TOOLS\n- calculator',
        memoryContext: '- likes tea instead',
        documentContext: 'Completely different PDF excerpt B',
        runtimeContext: '[RUNTIME_CONTEXT]\ntime: 10:05\n[/RUNTIME_CONTEXT]',
      );

      expect(turn1.stableSystemPrompt, equals(turn2.stableSystemPrompt));
      expect(turn1.stableSystemPrompt, isNot(contains('likes coffee')));
      expect(turn1.stableSystemPrompt, isNot(contains('Doc excerpt A')));
      expect(turn1.ephemeralTurnContext, contains('likes coffee'));
      expect(turn1.ephemeralTurnContext, contains('Doc excerpt A'));
    });
  });

  group('Truncated tool JSON detection', () {
    test('detects incomplete JSON objects as truncated', () {
      expect(isTruncatedToolArgsJson('{"expression":"2+2"}'), isFalse);
      expect(isTruncatedToolArgsJson('{"expression":"2+2'), isTrue);
      expect(isTruncatedToolArgsJson('{"nested":{"a":1}'), isTrue);
      expect(isTruncatedToolArgsJson('plain text'), isFalse);
    });

    test(
        'GenerationPipeline raises ContextExhaustedError preserving partial prose',
        () async {
      final pipeline = GenerationPipeline(
        resolveInference: (_) async => _TruncatedToolBackend(),
        toolService: ToolCallingService(),
      );

      await expectLater(
        () => pipeline.complete(
          const ChatRequest(
            modelId: 'test-model',
            messages: [ChatRequestMessage(role: 'user', content: 'Calculate')],
          ),
          options: const GenerationOptions(
            enableTools: true,
            allowedTools: {'calculator'},
            contextLength: 2048,
          ),
        ),
        throwsA(
          isA<ContextExhaustedError>()
              .having((e) => e.truncatedToolCall, 'truncatedToolCall', isTrue)
              .having(
                (e) => e.partialOutput,
                'partialOutput',
                contains('Checking that for you.'),
              ),
        ),
      );
    });
  });
}
