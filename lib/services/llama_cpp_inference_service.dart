import 'context_fit.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'error_log_service.dart';
import 'inference_service.dart';
import 'model_bundle_validator.dart';

/// Loads a llama.cpp engine for a GGUF file. Injectable so the model
/// discovery and lifecycle logic can be tested without the native library.
typedef LlamaEngineLoader = Future<LlamaEngine> Function(
  String modelPath,
  int contextSize,
  String? projectorPath,
);

/// Where a GGUF model lives and what it is called.
class GgufModelLocation {
  final String id;
  final File file;
  final int totalBytes;

  /// The vision projector (`mmproj*.gguf`) that sits next to a vision model,
  /// or null for a text-only model.
  final File? projector;

  const GgufModelLocation({
    required this.id,
    required this.file,
    required this.totalBytes,
    this.projector,
  });
}

/// Finds the vision projector among the files of one model folder.
File? findProjector(Iterable<File> files) {
  for (final file in files) {
    final name = p.basename(file.path).toLowerCase();
    if (name.startsWith('mmproj') && name.endsWith('.gguf')) return file;
  }
  return null;
}

/// Picks the file llama.cpp should open from a folder of GGUF files.
///
/// Vision projectors (`mmproj*.gguf`) are never the main model. For split
/// models the first shard (`-00001-of-0000N`) is the entry point, because
/// llama.cpp finds the remaining shards itself. Otherwise the largest file wins.
File? pickPrimaryGguf(Iterable<File> files) {
  final candidates = files
      .where((file) => file.path.toLowerCase().endsWith('.gguf'))
      .where((file) => !p.basename(file.path).toLowerCase().contains('mmproj'))
      .toList();
  if (candidates.isEmpty) return null;
  final firstShard = candidates.where(
    (file) => RegExp(r'-0*1-of-\d+\.gguf$', caseSensitive: false)
        .hasMatch(p.basename(file.path)),
  );
  if (firstShard.isNotEmpty) return firstShard.first;
  candidates.sort((a, b) => b.lengthSync().compareTo(a.lengthSync()));
  return candidates.first;
}

/// Turns llama.cpp's separate "thinking" and "content" deltas into one text
/// stream with `<think>...</think>` around the reasoning, which is the form
/// the chat pipeline already parses. Without this, a reasoning model's
/// private thoughts would be shown as part of the answer.
class ThinkTagWrapper {
  bool _open = false;

  /// Text to emit for one delta. Either argument may be null or empty.
  String feed({String? thinking, String? content}) {
    final out = StringBuffer();
    if (thinking != null && thinking.isNotEmpty) {
      if (!_open) {
        out.write('<think>');
        _open = true;
      }
      out.write(thinking);
    }
    if (content != null && content.isNotEmpty) {
      if (_open) {
        out.write('</think>');
        _open = false;
      }
      out.write(content);
    }
    return out.toString();
  }

  /// Closes a reasoning block that never produced an answer.
  String finish() {
    if (!_open) return '';
    _open = false;
    return '</think>';
  }
}

/// Writes a structured tool call in the form the tool parser reads:
/// `{"tool":"name","arguments":{...}}`. [argumentsJson] is the JSON text the
/// runtime produced; anything that is not a JSON object becomes empty
/// arguments, which the tool's schema then rejects.
String toolCallToText(String name, String? argumentsJson) {
  Object? arguments;
  try {
    arguments = argumentsJson == null || argumentsJson.trim().isEmpty
        ? const <String, Object?>{}
        : jsonDecode(argumentsJson);
  } on FormatException {
    arguments = null;
  }
  return jsonEncode({
    'tool': name,
    'arguments': arguments is Map ? arguments : const <String, Object?>{},
  });
}

/// On-device inference for GGUF models through llama.cpp (llamadart).
///
/// This is the maintained replacement for the archived Cactus runtime. Cactus
/// bundles keep working through [LocalInferenceService]; the two are combined
/// by `LocalRuntimeRouter`.
class LlamaCppInferenceService implements InferenceService {
  final ErrorLogService? _errorLogService;
  final int contextSize;
  final Future<Directory> Function()? _modelsDirectoryOverride;
  final LlamaEngineLoader _loader;

  LlamaEngine? _engine;
  String? _loadedModelId;
  bool _isGenerating = false;
  bool _visionReady = false;

  /// Whether the loaded model can read images (its projector loaded).
  bool get visionReady => _visionReady;
  InferenceMetrics _lastMetrics = const InferenceMetrics();

  LlamaCppInferenceService({
    ErrorLogService? errorLogService,
    this.contextSize = 4096,
    Future<Directory> Function()? modelsDirectory,
    LlamaEngineLoader? loader,
  })  : _errorLogService = errorLogService,
        _modelsDirectoryOverride = modelsDirectory,
        _loader = loader ?? _defaultLoader;

  static Future<LlamaEngine> _defaultLoader(
    String path,
    int contextSize,
    String? projectorPath,
  ) {
    return LlamaEngine.load(
      LlamaModel(
        ModelSource.path(path),
        projector:
            projectorPath == null ? null : ModelSource.path(projectorPath),
      ),
      params: ModelParams(contextSize: contextSize),
    );
  }

  @override
  Future<bool> isAvailable() async {
    try {
      return (await listModels()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Every GGUF model in app storage, as folders or loose files.
  Future<List<GgufModelLocation>> discover() async {
    final root = await _modelsDirectory();
    if (!await root.exists()) return const [];
    final found = <GgufModelLocation>[];
    await for (final entity in root.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (name.startsWith('.')) continue;
      if (entity is Directory) {
        final inspection = await const ModelBundleValidator().inspect(entity);
        if (inspection.format != LocalModelFormat.gguf) continue;
        final files = await entity
            .list(recursive: true, followLinks: false)
            .where((item) => item is File)
            .cast<File>()
            .where((file) => !ModelBundleValidator.isArchiveJunk(
                p.relative(file.path, from: entity.path)))
            .toList();
        final primary = pickPrimaryGguf(files);
        if (primary == null) continue;
        found.add(GgufModelLocation(
          id: name,
          file: primary,
          totalBytes: inspection.totalBytes,
          projector: findProjector(files),
        ));
      } else if (entity is File && name.toLowerCase().endsWith('.gguf')) {
        found.add(GgufModelLocation(
          id: p.basenameWithoutExtension(name),
          file: entity,
          totalBytes: await entity.length(),
        ));
      }
    }
    return found;
  }

  @override
  Future<List<LLMModel>> listModels() async {
    try {
      final models = await discover();
      return [
        for (final model in models)
          LLMModel(
            id: model.id,
            name: model.id,
            backend: InferenceBackend.local,
            sizeBytes: model.totalBytes,
            isDownloaded: true,
            supportsVision: model.projector != null,
            quantizationBits: _quantizationBitsFromName(model.file.path),
          ),
      ];
    } catch (error, stackTrace) {
      await _log(error, stackTrace, 'Failed to list GGUF models');
      throw InferenceError('Failed to scan installed GGUF models.', error);
    }
  }

  @override
  Future<void> loadModel(String modelId, {ProgressCallback? onProgress}) async {
    if (_engine != null && _loadedModelId == modelId) {
      onProgress?.call(
        const InferenceProgress(progress: 1, status: 'Model already loaded'),
      );
      return;
    }
    try {
      final discovered = await discover();
      final lowerModelId = modelId.toLowerCase();
      GgufModelLocation? location;
      for (final model in discovered) {
        if (model.id == modelId) {
          location = model;
          break;
        }
      }
      location ??= discovered
          .where((model) =>
              model.id.toLowerCase() == lowerModelId ||
              p.basenameWithoutExtension(model.file.path).toLowerCase() ==
                  lowerModelId)
          .cast<GgufModelLocation?>()
          .firstWhere((_) => true, orElse: () => null);
      if (location == null) {
        throw const InferenceError(
          'This GGUF model is not installed in the app model directory.',
        );
      }
      if (!await _hasGgufMagic(location.file)) {
        throw const ModelCorruptedError(
          'This file is not a valid GGUF model. The download may be '
          'incomplete. Delete it and download it again.',
        );
      }
      onProgress?.call(
        const InferenceProgress(progress: 0.2, status: 'Preparing model'),
      );
      await _disposeEngine();
      _visionReady = false;
      final projector = location.projector;
      if (projector != null) {
        // A projector that fails to load must not take the whole model down:
        // log it and load the text model alone.
        try {
          _engine = await _loader(
            location.file.path,
            contextSize,
            projector.path,
          );
          _visionReady = true;
        } catch (error, stackTrace) {
          await _log(error, stackTrace, 'Vision projector failed to load');
        }
      }
      if (_engine == null) {
        try {
          _engine = await _loader(location.file.path, contextSize, null);
        } catch (error, stackTrace) {
          // If a large Hugging Face GGUF exhausts memory at 4096 context,
          // retry once with a 2048 context window before surfacing an error.
          final msg = error.toString().toLowerCase();
          final looksLikeMemory = msg.contains('memory') ||
              msg.contains('alloc') ||
              msg.contains('mmap') ||
              msg.contains('context');
          if (looksLikeMemory && contextSize > 2048) {
            await _log(
              error,
              stackTrace,
              'Retrying GGUF model load with 2048 context window',
            );
            _engine = await _loader(location.file.path, 2048, null);
          } else {
            rethrow;
          }
        }
      }
      _loadedModelId = modelId;
      onProgress?.call(
        const InferenceProgress(progress: 1, status: 'Model loaded'),
      );
    } catch (error, stackTrace) {
      await _log(error, stackTrace, 'Failed to load GGUF model');
      if (error is InferenceException) rethrow;
      throw _friendly(error, 'Failed to load model "$modelId".');
    }
  }

  @override
  Future<void> unloadModel(String modelId) async {
    if (_loadedModelId == modelId) await _disposeEngine();
  }

  /// Unloads whatever is loaded. Used when switching runtimes to free memory.
  Future<void> unloadAll() => _disposeEngine();

  bool get hasLoadedModel => _engine != null;

  int _lastDroppedTurns = 0;

  /// How many of the oldest turns were left out of the last request because
  /// they did not fit the context window. Zero when everything fit.
  int get lastDroppedTurns => _lastDroppedTurns;

  /// Converts an internal [ToolSchema] into a `llamadart` [ToolDefinition]
  /// that is guaranteed not to throw [LlamaUnsupportedException] on keywords
  /// such as `pattern`, `minimum`, or `maximum`, or on templates that do not
  /// qualify for canonical JSON Schema grammars.
  ///
  /// Strict constraint checks (`pattern`, numeric ranges, bounds) continue to
  /// be enforced by `ToolCallingService.validateArguments` before execution.
  @visibleForTesting
  static ToolDefinition toLlamaToolDefinition(ToolSchema tool) {
    final schema = tool.parameters;
    final rawProps = schema['properties'];
    final props = rawProps is Map ? rawProps : const <String, dynamic>{};
    final required =
        (schema['required'] as List? ?? const []).whereType<String>().toSet();

    var hasNested = schema.containsKey('anyOf');
    if (!hasNested) {
      for (final value in props.values) {
        if (value is! Map) {
          hasNested = true;
          break;
        }
        final type = value['type'];
        if (type == 'object' ||
            type == 'array' ||
            type is List ||
            value.containsKey('anyOf')) {
          hasNested = true;
          break;
        }
      }
    }

    if (!hasNested) {
      final params = <ToolParam>[];
      for (final entry in props.entries) {
        if (entry.key is! String || (entry.key as String).isEmpty) continue;
        final name = entry.key as String;
        final prop = entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : const <String, dynamic>{};
        final desc = prop['description'] as String?;
        final isReq = required.contains(name);
        final enumVals = prop['enum'];
        if (enumVals is List && enumVals.isNotEmpty) {
          params.add(
            ToolParam.enumType(
              name,
              values: [for (final v in enumVals) v.toString()],
              description: desc,
              required: isReq,
            ),
          );
          continue;
        }
        switch (prop['type']) {
          case 'integer':
            params.add(
              ToolParam.integer(name, description: desc, required: isReq),
            );
          case 'number':
            params.add(
              ToolParam.number(name, description: desc, required: isReq),
            );
          case 'boolean':
            params.add(
              ToolParam.boolean(name, description: desc, required: isReq),
            );
          case 'null':
            params.add(
              ToolParam.nullType(name, description: desc, required: isReq),
            );
          default:
            params.add(
              ToolParam.string(name, description: desc, required: isReq),
            );
        }
      }
      return ToolDefinition(
        name: tool.name,
        description: tool.description,
        parameters: params,
      );
    }

    return ToolDefinition.fromJsonSchema(
      name: tool.name,
      description: tool.description,
      schema: sanitizeJsonSchemaForLlama(schema),
    );
  }

  /// Strips JSON Schema keywords that `llamadart`'s GBNF converter rejects
  /// (`pattern`, `minimum`, `maximum`, `format`, `oneOf`, `allOf`, `$ref`)
  /// and clamps length/item repetition bounds to llama.cpp's 2000 limit.
  @visibleForTesting
  static Map<String, dynamic> sanitizeJsonSchemaForLlama(
    Map<String, dynamic> schema,
  ) {
    const unsupported = {
      'pattern',
      'minimum',
      'maximum',
      'exclusiveMinimum',
      'exclusiveMaximum',
      'multipleOf',
      'format',
      'oneOf',
      'allOf',
      r'$ref',
      r'$defs',
      'definitions',
    };
    const repetitionKeys = {'minLength', 'maxLength', 'minItems', 'maxItems'};

    final out = <String, dynamic>{};
    for (final entry in schema.entries) {
      final key = entry.key;
      final value = entry.value;
      if (unsupported.contains(key)) continue;
      if (repetitionKeys.contains(key) && value is int) {
        out[key] = value.clamp(0, 2000);
        continue;
      }
      if (key == 'properties' && value is Map) {
        out['properties'] = {
          for (final prop in value.entries)
            if (prop.key is String && prop.value is Map)
              prop.key as String: sanitizeJsonSchemaForLlama(
                Map<String, dynamic>.from(prop.value as Map),
              ),
        };
        continue;
      }
      if (key == 'items' && value is Map) {
        out['items'] = sanitizeJsonSchemaForLlama(
          Map<String, dynamic>.from(value),
        );
        continue;
      }
      if (key == 'additionalProperties' && value is Map) {
        out['additionalProperties'] = sanitizeJsonSchemaForLlama(
          Map<String, dynamic>.from(value),
        );
        continue;
      }
      if (key == 'anyOf' && value is List) {
        out['anyOf'] = [
          for (final item in value)
            if (item is Map)
              sanitizeJsonSchemaForLlama(Map<String, dynamic>.from(item)),
        ];
        continue;
      }
      out[key] = value;
    }
    if (schema['type'] == 'object' && !out.containsKey('properties')) {
      out['properties'] = <String, dynamic>{};
    }
    return out;
  }

  static String _compactPromptToolsFallback(List<ToolSchema> tools) {
    final buf = StringBuffer('### TOOLS\n');
    buf.writeln(
      'Use a tool only when the user asks for its action or live data; '
      'otherwise answer normally. To call one, output ONLY JSON: '
      '{"tool":"NAME","arguments":{...}}',
    );
    for (final tool in tools) {
      final props = tool.parameters['properties'] as Map?;
      final required = (tool.parameters['required'] as List? ?? const [])
          .whereType<String>()
          .toSet();
      final paramList = props == null || props.isEmpty
          ? ''
          : props.keys
              .whereType<String>()
              .map((k) => required.contains(k) ? '$k*' : k)
              .join(', ');
      buf.writeln('- ${tool.name}($paramList): ${tool.description}');
    }
    buf.write('### END TOOLS');
    return buf.toString();
  }

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    if (_isGenerating) {
      throw const InferenceError(
        'The local runtime is already generating. Wait or cancel first.',
      );
    }
    await loadModel(request.modelId);
    final engine = _engine;
    if (engine == null) throw const InferenceError('Model is not loaded.');
    final hasImages =
        request.messages.any((m) => m.images?.isNotEmpty ?? false);
    if (hasImages && !_visionReady) {
      throw const InferenceError(
        'This model cannot read images. Pick a vision model such as SmolVLM, '
        'or remove the image.',
      );
    }
    _isGenerating = true;
    try {
      final llamaTools = request.tools.isEmpty
          ? null
          : [for (final tool in request.tools) toLlamaToolDefinition(tool)];

      // Leave room for the reply, structured tool schemas, and the chat
      // template's own tokens, then drop the oldest turns that do not fit.
      final systemCost = estimateTokens(request.systemPrompt ?? '');
      final toolsCost = llamaTools == null
          ? 0
          : estimateTokens(
                jsonEncode([for (final t in llamaTools) t.toJson()]),
              ) +
              64;
      final newestCost = request.messages.isEmpty
          ? 0
          : estimateTokens(request.messages.last.content) +
              (request.messages.last.images?.length ?? 0) * 600;

      final availableWithoutReply = contextSize - systemCost - toolsCost - 64;
      var effectiveMaxTokens = request.maxTokens;
      if (availableWithoutReply - effectiveMaxTokens < newestCost + 32) {
        effectiveMaxTokens = (availableWithoutReply - newestCost - 32)
            .clamp(128, request.maxTokens);
      }
      final rawBudget = availableWithoutReply - effectiveMaxTokens;
      final fitted = fitToContext(
        request.messages,
        budget: rawBudget < 256 ? 256 : rawBudget,
        cost: (m) => estimateTokens(m.content) + (m.images?.length ?? 0) * 600,
      );
      _lastDroppedTurns = fitted.droppedCount;
      final messages = <LlamaChatMessage>[
        if (request.systemPrompt?.isNotEmpty ?? false)
          LlamaChatMessage(role: 'system', content: request.systemPrompt!),
        for (final message in fitted.kept) _toLlamaMessage(message),
      ];
      LlamaGenerationUsage? usage;

      // Thinking control: the model may reason only when the turn needs it,
      // and never for longer than its budget. The native budget closes the
      // reasoning block inside llama.cpp; [thinkGuard] is the fallback for
      // builds or templates that ignore it.
      var thinkingOn = request.enableThinking;
      final budget = request.thinkingBudgetTokens;
      var useNativeBudget = thinkingOn && budget != null && !hasImages;
      final thinkGuardTokens =
          budget == null ? (effectiveMaxTokens * 0.75).round() : budget + 96;

      Stream<LlamaCompletionChunk> openStream(
        List<LlamaChatMessage> msgs,
        List<ToolDefinition>? tools,
      ) =>
          engine.create(
            msgs,
            params: GenerationParams(
              maxTokens: effectiveMaxTokens,
              temp: request.temperature,
              topK: request.topK,
              topP: request.topP,
              thinkingBudget: useNativeBudget
                  ? ThinkingBudget(
                      maxTokens: budget!,
                      forcedMessage: '\n\nI have enough to answer now.',
                    )
                  : null,
            ),
            // Structured tool definitions let llama.cpp constrain the model's
            // output to a valid call, which small models need to call tools
            // reliably.
            tools: tools,
            toolChoice: tools != null && request.requireToolCall
                ? ToolChoice.required
                : null,
            enableThinking: thinkingOn,
          );

      final thinkWrapper = ThinkTagWrapper();
      var emittedAny = false;
      var usedTools = llamaTools;
      while (true) {
        var thinkingChars = 0;
        var contentStarted = false;
        var forceAnswer = false;
        try {
          await for (final chunk in openStream(messages, usedTools)) {
            for (final choice in chunk.choices) {
              final thought = choice.delta.thinking;
              if (thought != null && thought.isNotEmpty) {
                thinkingChars += thought.length;
              }
              if ((choice.delta.content?.isNotEmpty ?? false) ||
                  (choice.delta.toolCalls?.isNotEmpty ?? false)) {
                contentStarted = true;
              }
              final calls = choice.delta.toolCalls;
              if (calls != null) {
                for (final call in calls) {
                  final name = call.function?.name;
                  if (name == null || name.isEmpty) continue;
                  emittedAny = true;
                  yield ChatToken(
                    text: toolCallToText(name, call.function?.arguments),
                  );
                }
              }
              final text = thinkWrapper.feed(
                thinking: choice.delta.thinking,
                content: choice.delta.content,
              );
              if (text.isNotEmpty) {
                emittedAny = true;
                yield ChatToken(text: text);
              }
            }
            if (chunk.usage != null) usage = chunk.usage;
            // About four characters per token. A model that is still
            // thinking past its budget is stopped and asked to answer.
            if (thinkingOn &&
                !contentStarted &&
                thinkingChars ~/ 4 > thinkGuardTokens) {
              forceAnswer = true;
              break;
            }
          }
          if (forceAnswer) {
            final tail = thinkWrapper.finish();
            if (tail.isNotEmpty) yield ChatToken(text: tail);
            thinkingOn = false;
            useNativeBudget = false;
            continue;
          }
          break;
        } on LlamaException catch (error, stackTrace) {
          if (useNativeBudget && !emittedAny) {
            // This build or template cannot apply the native budget; the
            // client-side guard above still bounds the reasoning.
            await _log(error, stackTrace, 'Thinking budget unsupported');
            useNativeBudget = false;
            continue;
          }
          if (usedTools != null && !emittedAny) {
            await _log(
              error,
              stackTrace,
              'GGUF template rejected structured tools; falling back to prompt tools',
            );
            usedTools = null;
            final sys = request.systemPrompt ?? '';
            if (!sys.contains('### TOOLS') && request.tools.isNotEmpty) {
              final fallbackTools = _compactPromptToolsFallback(request.tools);
              final mergedSys =
                  sys.isEmpty ? fallbackTools : '$sys\n\n$fallbackTools';
              if (messages.isNotEmpty &&
                  messages.first.role == LlamaChatRole.system) {
                messages[0] = LlamaChatMessage(
                  role: 'system',
                  content: mergedSys,
                );
              } else {
                messages.insert(
                  0,
                  LlamaChatMessage(role: 'system', content: mergedSys),
                );
              }
            }
            continue;
          }
          rethrow;
        }
      }
      final tail = thinkWrapper.finish();
      if (tail.isNotEmpty) yield ChatToken(text: tail);
      if (usage != null) _lastMetrics = metricsFromUsage(usage);
    } catch (error, stackTrace) {
      await _log(error, stackTrace, 'GGUF inference failed');
      if (error is InferenceException) rethrow;
      throw _friendly(error, 'Local inference failed.');
    } finally {
      _isGenerating = false;
    }
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async {
    if (_isGenerating) {
      throw const InferenceError(
        'Embedding generation cannot run during local chat generation.',
      );
    }
    await loadModel(modelId);
    final engine = _engine;
    if (engine == null) throw const InferenceError('Model is not loaded.');
    try {
      return await engine.embed(text, normalize: true);
    } catch (error, stackTrace) {
      await _log(error, stackTrace, 'GGUF embedding failed');
      throw InferenceError(
        'This GGUF model could not produce embeddings. Use an embedding '
        'model such as a Nomic or Qwen3 embedding GGUF.',
        error,
      );
    }
  }

  @override
  Future<InferenceMetrics> getMetrics() async => _lastMetrics;

  /// Time to first token and decode speed from llama.cpp's own timings.
  static InferenceMetrics metricsFromUsage(LlamaGenerationUsage usage) {
    final total = usage.duration ?? Duration.zero;
    final decode = total - (usage.timeToFirstToken ?? Duration.zero);
    final seconds = decode.inMicroseconds / Duration.microsecondsPerSecond;
    final tps = seconds > 0 && usage.completionTokens > 0
        ? usage.completionTokens / seconds
        : 0.0;
    return InferenceMetrics(
      tokensPerSecond: tps,
      millisecondsPerToken: tps > 0 ? 1000 / tps : 0,
      totalTime: total,
      promptTokens: usage.promptTokens,
      completionTokens: usage.completionTokens,
    );
  }

  /// Plain text messages stay plain. A message with pictures becomes a list
  /// of image and text parts, which llama.cpp feeds through the projector.
  static LlamaChatMessage _toLlamaMessage(ChatRequestMessage message) {
    final images = message.images;
    if (images == null || images.isEmpty) {
      return LlamaChatMessage(role: message.role, content: message.content);
    }
    final role = switch (message.role) {
      'assistant' => LlamaChatRole.assistant,
      'system' => LlamaChatRole.system,
      _ => LlamaChatRole.user,
    };
    return LlamaChatMessage.withContent(
      role: role,
      content: [
        for (final image in images)
          LlamaImageContent(bytes: base64Decode(image)),
        LlamaTextContent(message.content),
      ],
    );
  }

  Future<void> _disposeEngine() async {
    final engine = _engine;
    _engine = null;
    _loadedModelId = null;
    _visionReady = false;
    if (engine != null) await engine.dispose();
  }

  /// Quant bits guessed from names like `Q4_K_M`; null when unknown.
  static int? _quantizationBitsFromName(String path) {
    final match = RegExp(r'[-_.]i?q(\d)', caseSensitive: false)
        .firstMatch(p.basename(path));
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static Future<bool> _hasGgufMagic(File file) async {
    try {
      final handle = await file.open();
      try {
        final bytes = await handle.read(4);
        return bytes.length == 4 && String.fromCharCodes(bytes) == 'GGUF';
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  InferenceException _friendly(Object error, String fallback) {
    final text = error.toString().toLowerCase();
    if (text.contains('memory') ||
        text.contains('alloc') ||
        text.contains('mmap')) {
      return InsufficientMemoryError(
        'Your phone ran out of memory loading this model. Pick a smaller '
        'model or a lower-bit version, or close other apps and try again.',
        error,
      );
    }
    return InferenceError(fallback, error);
  }

  Future<Directory> _modelsDirectory() async {
    final override = _modelsDirectoryOverride;
    if (override != null) return override();
    final documents = await getApplicationDocumentsDirectory();
    return Directory(p.join(documents.path, 'models'));
  }

  Future<void> _log(Object error, StackTrace stackTrace, String message) async {
    await _errorLogService?.logError(
      category: ErrorCategory.inference,
      message: message,
      details: error.toString(),
      stackTrace: stackTrace.toString(),
      suggestedFix:
          'Try a smaller or lower-bit model, reduce context length, or restart the app to free memory.',
    );
  }
}
