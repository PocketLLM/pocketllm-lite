import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';

/// Loads a real GGUF through the llama.cpp runtime and generates text.
///
///   adb push Qwen3-0.6B-Q4_K_M.gguf /data/local/tmp/smoke-model.gguf
///   flutter test integration_test/llama_smoke_test.dart -d DEVICE_ID
///
/// This proves the native runtime loads and decodes on the device it runs on.
/// An emulator result is not a physical-phone result.
const _source = '/data/local/tmp/smoke-model.gguf';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads a GGUF and streams a real completion', (tester) async {
    final source = File(_source);
    expect(await source.exists(), isTrue,
        reason: 'adb push a GGUF to $_source first');

    final documents = await getApplicationDocumentsDirectory();
    final modelDir = Directory(p.join(documents.path, 'models', 'smoke-model'))
      ..createSync(recursive: true);
    final target = File(p.join(modelDir.path, 'smoke-model.gguf'));
    if (!await target.exists() ||
        await target.length() != await source.length()) {
      await source.copy(target.path);
    }

    final service = LlamaCppInferenceService(contextSize: 1024);
    final models = await service.listModels();
    expect(models.map((m) => m.id), contains('smoke-model'));

    final loadWatch = Stopwatch()..start();
    await service.loadModel('smoke-model');
    loadWatch.stop();

    final output = StringBuffer();
    var firstTokenMs = -1;
    final genWatch = Stopwatch()..start();
    await for (final token in service.chatStream(
      const ChatRequest(
        modelId: 'smoke-model',
        messages: [
          ChatRequestMessage(
            role: 'user',
            content: 'Reply with one short sentence about the sea. /no_think',
          ),
        ],
        maxTokens: 48,
        temperature: 0.2,
      ),
    )) {
      if (firstTokenMs < 0) firstTokenMs = genWatch.elapsedMilliseconds;
      if (!token.isThinking) output.write(token.text);
    }
    genWatch.stop();
    final metrics = await service.getMetrics();

    // ignore: avoid_print
    print('SMOKE load=${loadWatch.elapsedMilliseconds}ms '
        'firstToken=${firstTokenMs}ms total=${genWatch.elapsedMilliseconds}ms '
        'tokens=${metrics.completionTokens} tps=${metrics.tokensPerSecond.toStringAsFixed(2)}');
    // ignore: avoid_print
    print('SMOKE output=${output.toString().replaceAll('\n', ' ')}');

    expect(output.toString().trim(), isNotEmpty);
    expect(metrics.completionTokens, greaterThan(0));
    await service.unloadAll();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
