import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';

/// Sustained llama.cpp benchmark on a real device. Prints one `BENCH {json}`
/// line per run so a script can collect results and read the battery
/// temperature around it.
///
///   adb push model.gguf /data/local/tmp/bench-model.gguf
///   flutter test integration_test/llama_bench_test.dart -d DEVICE \
///     --dart-define=MODEL_NAME=qwen3-0.6b --dart-define=ROUNDS=4 \
///     --dart-define=TOKENS=160 --dart-define=CTX=2048
///
/// Rounds run back to back, so a falling tokens-per-second figure shows
/// thermal throttling.
const _source = '/data/local/tmp/bench-model.gguf';
const _name = String.fromEnvironment('MODEL_NAME', defaultValue: 'bench');
const _rounds = int.fromEnvironment('ROUNDS', defaultValue: 4);
const _tokens = int.fromEnvironment('TOKENS', defaultValue: 160);
const _ctx = int.fromEnvironment('CTX', defaultValue: 2048);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sustained generation benchmark', (tester) async {
    final source = File(_source);
    expect(await source.exists(), isTrue, reason: 'push a GGUF to $_source');

    final documents = await getApplicationDocumentsDirectory();
    final modelDir = Directory(p.join(documents.path, 'models', 'bench-model'))
      ..createSync(recursive: true);
    final target = File(p.join(modelDir.path, 'bench-model.gguf'));
    if (!await target.exists() ||
        await target.length() != await source.length()) {
      await source.copy(target.path);
    }

    final service = LlamaCppInferenceService(contextSize: _ctx);
    final loadWatch = Stopwatch()..start();
    await service.loadModel('bench-model');
    loadWatch.stop();

    final rounds = <Map<String, Object>>[];
    for (var i = 0; i < _rounds; i++) {
      final watch = Stopwatch()..start();
      var firstMs = -1;
      final out = StringBuffer();
      await for (final token in service.chatStream(
        ChatRequest(
          modelId: 'bench-model',
          messages: [
            ChatRequestMessage(
              role: 'user',
              content: 'Write a long, detailed story about a lighthouse '
                  'keeper and a storm. Round ${i + 1}. /no_think',
            ),
          ],
          maxTokens: _tokens,
          temperature: 0.7,
        ),
      )) {
        if (firstMs < 0) firstMs = watch.elapsedMilliseconds;
        if (!token.isThinking) out.write(token.text);
      }
      watch.stop();
      final metrics = await service.getMetrics();
      rounds.add({
        'round': i + 1,
        'ttftMs': firstMs,
        'totalMs': watch.elapsedMilliseconds,
        'tokens': metrics.completionTokens,
        'tps': double.parse(metrics.tokensPerSecond.toStringAsFixed(2)),
        'chars': out.length,
      });
    }

    // ignore: avoid_print
    print('BENCH ${jsonEncode({
          'model': _name,
          'loadMs': loadWatch.elapsedMilliseconds,
          'ctx': _ctx,
          'rounds': rounds,
        })}');
    expect(rounds.every((r) => (r['tokens'] as int) > 0), isTrue);
    await service.unloadAll();
  }, timeout: const Timeout(Duration(minutes: 30)));
}
