import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';

void main() {
  group('parseThinking', () {
    test('extracts a single closed think block', () {
      final result = parseThinking('<think>Plan first</think>\nFinal answer');
      expect(result.thinking, 'Plan first');
      expect(result.mainContent, 'Final answer');
    });

    test('handles unclosed streaming think tag', () {
      final result = parseThinking('<think>Still reasoning');
      expect(result.thinking, 'Still reasoning');
      expect(result.mainContent, isEmpty);
    });

    test('merges multiple think blocks from multi-round tool calls', () {
      const raw = '<think>Step 1: check calculator</think>'
          '<think>Step 2: summarize answer</think>'
          'The result is 42.';
      final result = parseThinking(raw);
      expect(
        result.thinking,
        'Step 1: check calculator\n\nStep 2: summarize answer',
      );
      expect(result.mainContent, 'The result is 42.');
    });

    test('preserves prefix-based thinking fallback', () {
      final result = parseThinking(
        'Thought: Check facts carefully.\n\nHere is the answer.',
      );
      expect(result.thinking, 'Check facts carefully.');
      expect(result.mainContent, 'Here is the answer.');
    });
  });

  test('speed counts reasoning and is hidden for a window too short to judge',
      () {
    expect(
      estimateTokensPerSecond(
        'one two three four five',
        'six seven eight nine ten',
        const Duration(seconds: 1),
      ),
      13,
    );
    expect(
      estimateTokensPerSecond('', 'hello', const Duration(milliseconds: 20)),
      0,
    );
  });
}
