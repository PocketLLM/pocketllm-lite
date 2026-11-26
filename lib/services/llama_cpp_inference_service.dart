import 'context_fit.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
    this.contextSize = 2048,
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
      final location = (await discover())
          .where((model) => model.id == modelId)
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
      _engine ??= await _loader(location.file.path, contextSize, null);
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
      // Leave room for the reply and the chat template's own tokens, then
      // drop the oldest turns that do not fit.
      final systemCost = estimateTokens(request.systemPrompt ?? '');
      final budget = contextSize - request.maxTokens - systemCost - 64;
      final fitted = fitToContext(
        request.messages,
        budget: budget < 256 ? 256 : budget,
        cost: (m) => estimateTokens(m.content) + (m.images?.length ?? 0) * 600,
      );
      _lastDroppedTurns = fitted.droppedCount;
      final messages = <LlamaChatMessage>[
        if (request.systemPrompt?.isNotEmpty ?? false)
          LlamaChatMessage(role: 'system', content: request.systemPrompt!),
        for (final message in fitted.kept) _toLlamaMessage(message),
      ];
      LlamaGenerationUsage? usage;
      final stream = engine.create(
        messages,
        params: GenerationParams(
          maxTokens: request.maxTokens,
          temp: request.temperature,
          topK: request.topK,
          topP: request.topP,
        ),
        // Structured tool definitions let llama.cpp constrain the model's
        // output to a valid call, which small models need to call tools
        // reliably.
        tools: request.tools.isEmpty
            ? null
            : [
                for (final tool in request.tools)
                  ToolDefinition.fromJsonSchema(
                    name: tool.name,
                    description: tool.description,
                    schema: tool.parameters,
                  ),
              ],
      );
      final thinkWrapper = ThinkTagWrapper();
      await for (final chunk in stream) {
        for (final choice in chunk.choices) {
          final calls = choice.delta.toolCalls;
          if (calls != null) {
            for (final call in calls) {
              final name = call.function?.name;
              if (name == null || name.isEmpty) continue;
              yield ChatToken(
                text: toolCallToText(name, call.function?.arguments),
              );
            }
          }
          final text = thinkWrapper.feed(
            thinking: choice.delta.thinking,
            content: choice.delta.content,
          );
          if (text.isNotEmpty) yield ChatToken(text: text);
        }
        if (chunk.usage != null) usage = chunk.usage;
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
