import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart'
    show ToolCallingService;

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('llama_service_test_');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  File writeGguf(String relative, {int extraBytes = 16}) {
    final file = File(p.join(root.path, relative))
      ..createSync(recursive: true)
      ..writeAsBytesSync([...'GGUF'.codeUnits, ...List.filled(extraBytes, 1)]);
    return file;
  }

  LlamaCppInferenceService service() =>
      LlamaCppInferenceService(modelsDirectory: () async => root);

  test('discovers GGUF folders and loose files, ignores other formats',
      () async {
    writeGguf('qwen3-0.6b/Qwen3-0.6B-Q4_K_M.gguf');
    writeGguf('loose-model.gguf');
    File(p.join(root.path, 'cactus-bundle', 'config.txt'))
      ..createSync(recursive: true)
      ..writeAsStringSync('precision=INT8');
    File(p.join(root.path, 'cactus-bundle', 'a.weights'))
        .writeAsBytesSync([1, 2, 3]);

    final models = await service().listModels();
    expect(models.map((m) => m.id).toSet(), {'qwen3-0.6b', 'loose-model'});
    expect(models.every((m) => m.isDownloaded), isTrue);
    expect(models.every((m) => m.backend == InferenceBackend.local), isTrue);
    final qwen = models.firstWhere((m) => m.id == 'qwen3-0.6b');
    expect(qwen.quantizationBits, 4);
  });

  test('never picks a vision projector as the main model', () {
    final main = writeGguf('m/model-Q4_K_M.gguf', extraBytes: 10);
    final projector = writeGguf('m/mmproj-model.gguf', extraBytes: 5000);
    expect(pickPrimaryGguf([projector, main])?.path, main.path);
  });

  test('uses the first shard of a split model as the entry point', () {
    final shard2 = writeGguf('s/model-00002-of-00003.gguf', extraBytes: 900);
    final shard1 = writeGguf('s/model-00001-of-00003.gguf', extraBytes: 100);
    expect(pickPrimaryGguf([shard2, shard1])?.path, shard1.path);
  });

  test('returns null when only a projector is present', () {
    final projector = writeGguf('m/mmproj-only.gguf');
    expect(pickPrimaryGguf([projector]), isNull);
  });

  test('rejects a file that is not really a GGUF before loading', () async {
    File(p.join(root.path, 'fake.gguf')).writeAsBytesSync([0, 1, 2, 3, 4]);
    var loaderCalled = false;
    final fake = LlamaCppInferenceService(
      modelsDirectory: () async => root,
      loader: (_, __, ___) async {
        loaderCalled = true;
        throw StateError('should not be reached');
      },
    );
    await expectLater(
      fake.loadModel('fake'),
      throwsA(isA<ModelCorruptedError>()),
    );
    expect(loaderCalled, isFalse);
  });

  test('reports a clear error for a model that is not installed', () async {
    await expectLater(
      service().loadModel('missing'),
      throwsA(isA<InferenceError>()),
    );
  });

  test('computes decode speed from llama.cpp usage timings', () {
    final metrics = LlamaCppInferenceService.metricsFromUsage(
      const LlamaGenerationUsage(
        promptTokens: 20,
        completionTokens: 50,
        timeToFirstToken: Duration(milliseconds: 500),
        duration: Duration(milliseconds: 5500),
      ),
    );
    expect(metrics.tokensPerSecond, closeTo(10, 0.001));
    expect(metrics.completionTokens, 50);
    expect(metrics.promptTokens, 20);
  });

  group('ThinkTagWrapper', () {
    test('wraps reasoning in think tags and closes before the answer', () {
      final wrapper = ThinkTagWrapper();
      final out = StringBuffer()
        ..write(wrapper.feed(thinking: 'Let me '))
        ..write(wrapper.feed(thinking: 'think.'))
        ..write(wrapper.feed(content: 'Answer'))
        ..write(wrapper.feed(content: ' here.'))
        ..write(wrapper.finish());
      expect(out.toString(), '<think>Let me think.</think>Answer here.');
    });

    test('plain answers pass through untouched', () {
      final wrapper = ThinkTagWrapper();
      expect(wrapper.feed(content: 'Hello'), 'Hello');
      expect(wrapper.finish(), '');
    });

    test('reasoning with no answer is still closed', () {
      final wrapper = ThinkTagWrapper();
      final out = wrapper.feed(thinking: 'hmm') + wrapper.finish();
      expect(out, '<think>hmm</think>');
    });
  });

  group('toolCallToText', () {
    test('turns a structured call into the JSON the parser reads', () {
      final text = toolCallToText('calculator', '{"expression":"2+2"}');
      expect(jsonDecode(text), {
        'tool': 'calculator',
        'arguments': {'expression': '2+2'},
      });
    });

    test('bad or missing arguments become an empty object', () {
      expect(jsonDecode(toolCallToText('notes', null))['arguments'], isEmpty);
      expect(
          jsonDecode(toolCallToText('notes', '{oops'))['arguments'], isEmpty);
      expect(
          jsonDecode(toolCallToText('notes', '[1,2]'))['arguments'], isEmpty);
    });
  });

  group('vision models', () {
    test('a projector beside the model marks it as a vision model', () async {
      writeGguf('smolvlm/model-Q8_0.gguf', extraBytes: 400);
      writeGguf('smolvlm/mmproj-model-Q8_0.gguf', extraBytes: 100);
      writeGguf('plain/model.gguf', extraBytes: 300);
      final models = await service().listModels();
      final byId = {for (final m in models) m.id: m};
      expect(byId['smolvlm']!.supportsVision, isTrue);
      expect(byId['plain']!.supportsVision, isFalse);
    });

    test('the projector is never picked as the main model', () async {
      writeGguf('v/mmproj-only-bigger.gguf', extraBytes: 5000);
      writeGguf('v/main.gguf', extraBytes: 10);
      final location = (await service().discover()).single;
      expect(p.basename(location.file.path), 'main.gguf');
      expect(p.basename(location.projector!.path), 'mmproj-only-bigger.gguf');
    });

    test('findProjector ignores ordinary model files', () {
      final a = writeGguf('x/a.gguf');
      expect(findProjector([a]), isNull);
    });
  });

  group('tool schema conversion for llamadart', () {
    test(
        'every registered tool converts cleanly without LlamaUnsupportedException',
        () {
      final schemas = ToolCallingService().toolSchemas();
      expect(schemas, isNotEmpty);

      for (final schema in schemas) {
        final def = LlamaCppInferenceService.toLlamaToolDefinition(schema);
        final json = def.toJson();
        expect(json['type'], 'function');
        final fn = json['function'] as Map<String, dynamic>;
        expect(fn['name'], schema.name);
        expect(fn['parameters'], isA<Map<String, dynamic>>());
      }
    });

    test(
        'sanitizeJsonSchemaForLlama strips unsupported keywords and clamps lengths',
        () {
      final cleaned = LlamaCppInferenceService.sanitizeJsonSchemaForLlama({
        'type': 'object',
        'properties': {
          'code': {
            'type': 'string',
            'pattern': r'^\d+$',
            'maxLength': 5000,
          },
          'count': {
            'type': 'integer',
            'minimum': 1,
            'maximum': 10,
          },
          'nested': {
            'type': 'object',
            'properties': {
              'tag': {'type': 'string', 'format': 'uuid'},
            },
          },
        },
        'required': ['code'],
      });

      final def = ToolDefinition.fromJsonSchema(
        name: 'custom_nested',
        description: 'Nested test',
        schema: cleaned,
      );
      final encoded = def.toJsonSchema();
      final props = encoded['properties'] as Map<String, dynamic>;
      expect((props['code'] as Map).containsKey('pattern'), isFalse);
      expect((props['code'] as Map)['maxLength'], 2000);
      expect((props['count'] as Map).containsKey('minimum'), isFalse);
      expect((props['count'] as Map).containsKey('maximum'), isFalse);
      expect(
        (((props['nested'] as Map)['properties'] as Map)['tag'] as Map)
            .containsKey('format'),
        isFalse,
      );
    });
  });
}
