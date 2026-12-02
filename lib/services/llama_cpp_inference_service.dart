import 'context_fit.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'error_log_service.dart';
import 'gguf_header_parser.dart';
import 'inference_service.dart';
import 'load_recovery_guard.dart';
import 'model_bundle_validator.dart';

/// Loads a llama.cpp or LiteRT-LM engine for a local model file. Injectable so
/// the model discovery and lifecycle logic can be tested without the native
/// library.
typedef LlamaEngineLoader = Future<LlamaEngine> Function(
  String modelPath,
  int contextSize,
  String? projectorPath,
);

/// Extended loader that also receives KV cache quantization and compute
/// accelerator settings. LiteRT-LM models honor `auto/cpu/gpu/npu`; GGUF
/// models honor `auto/cpu/gpu` plus KV cache quantization.
typedef LlamaConfiguredEngineLoader = Future<LlamaEngine> Function(
  String modelPath,
  int contextSize,
  String? projectorPath, {
  KvCacheType cacheTypeK,
  KvCacheType cacheTypeV,
  ComputeDevice computeDevice,
  bool isLiteRtLm,
});

/// Where a GGUF or LiteRT-LM model lives and what it is called.
class GgufModelLocation {
  final String id;
  final File file;
  final int totalBytes;

  /// The vision projector (`mmproj*.gguf`) that sits next to a vision model,
  /// or null for a text-only model.
  final File? projector;

  /// True when [file] is a Google LiteRT-LM (`.litertlm`) bundle rather than
  /// a GGUF file.
  final bool isLiteRtLm;

  const GgufModelLocation({
    required this.id,
    required this.file,
    required this.totalBytes,
    this.projector,
    this.isLiteRtLm = false,
  });
}

/// Picks the `.litertlm` bundle file in a model folder, if any.
/// Prefers universal mobile bundles over browser `-web` or desktop/NPU variants.
File? pickPrimaryLiteRtLm(Iterable<File> files) {
  final candidates = files
      .where((file) => file.path.toLowerCase().endsWith('.litertlm'))
      .toList();
  if (candidates.isEmpty) return null;
  int score(File f) {
    final lower = p.basename(f.path).toLowerCase();
    if (LlamaCppInferenceService.incompatibleLiteRtBundleReason(lower) !=
        null) {
      return 2;
    }
    if (lower.contains('-gpu.') || lower.contains('_gpu.')) return 1;
    return 0;
  }

  candidates.sort((a, b) {
    final s = score(a).compareTo(score(b));
    if (s != 0) return s;
    return b.lengthSync().compareTo(a.lengthSync());
  });
  return candidates.first;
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

/// Returns true when a tool-call arguments string appears truncated mid-JSON
/// (unbalanced braces/brackets or unterminated string), which commonly signals
/// that generation hit the active context limit (PocketPal heuristic).
bool isTruncatedToolArgsJson(String? raw) {
  if (raw == null) return false;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return false;
  try {
    jsonDecode(trimmed);
    return false;
  } on FormatException {
    if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) return false;
    var braceDepth = 0;
    var bracketDepth = 0;
    var inString = false;
    var escaped = false;
    for (var i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\') {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == '{') braceDepth++;
      if (ch == '}') braceDepth--;
      if (ch == '[') bracketDepth++;
      if (ch == ']') bracketDepth--;
    }
    return inString || braceDepth > 0 || bracketDepth > 0;
  }
}

/// On-device inference for GGUF (llama.cpp) and `.litertlm` (LiteRT-LM) models
/// through `llamadart`.
///
/// This is the maintained replacement for the archived Cactus runtime. Cactus
/// bundles keep working through [LocalInferenceService]; the two are combined
/// by `LocalRuntimeRouter`.
class LlamaCppInferenceService implements InferenceService {
  final ErrorLogService? _errorLogService;
  int _contextSize;
  KvCacheType _cacheTypeK;
  KvCacheType _cacheTypeV;
  ComputeDevice _computeDevice;
  final Future<Directory> Function()? _modelsDirectoryOverride;
  final LlamaConfiguredEngineLoader _loader;
  LoadRecoveryGuard? _recoveryGuard;
  LoadRecoveryEvent? _lastRecoveryEvent;

  LlamaEngine? _engine;
  String? _loadedModelId;
  bool _loadedIsLiteRtLm = false;
  bool _isGenerating = false;
  bool _visionReady = false;
  bool _audioReady = false;

  int get contextSize => _contextSize;
  KvCacheType get cacheTypeK => _cacheTypeK;
  KvCacheType get cacheTypeV => _cacheTypeV;
  ComputeDevice get computeDevice => _computeDevice;
  String? get loadedModelId => _loadedModelId;
  bool get loadedIsLiteRtLm => _loadedIsLiteRtLm;
  LoadRecoveryEvent? get lastRecoveryEvent => _lastRecoveryEvent;

  static ComputeDevice parseComputeDevice(String? raw) =>
      switch (raw?.toLowerCase()) {
        'cpu' => ComputeDevice.cpu,
        'gpu' => ComputeDevice.gpu,
        'npu' => ComputeDevice.npu,
        _ => ComputeDevice.auto,
      };

  /// Whether the loaded model can read images (its projector loaded or it is
  /// a multimodal LiteRT-LM bundle such as Gemma 4 E2B/E4B).
  bool get visionReady => _visionReady;

  /// Whether the loaded model supports native audio input (such as Gemma 4 /
  /// Gemma 3n `.litertlm` bundles).
  bool get audioReady => _audioReady;
  InferenceMetrics _lastMetrics = const InferenceMetrics();

  LlamaCppInferenceService({
    ErrorLogService? errorLogService,
    int contextSize = 8192,
    KvCacheType cacheTypeK = KvCacheType.q8_0,
    KvCacheType cacheTypeV = KvCacheType.q8_0,
    ComputeDevice computeDevice = ComputeDevice.auto,
    Future<Directory> Function()? modelsDirectory,
    LoadRecoveryGuard? recoveryGuard,
    LlamaEngineLoader? loader,
    LlamaConfiguredEngineLoader? configuredLoader,
  })  : _errorLogService = errorLogService,
        _contextSize = contextSize,
        _cacheTypeK = cacheTypeK,
        _cacheTypeV = cacheTypeV,
        _computeDevice = computeDevice,
        _modelsDirectoryOverride = modelsDirectory,
        _recoveryGuard = recoveryGuard,
        _loader = configuredLoader ??
            (loader != null
                ? (path, ctx, proj,
                        {cacheTypeK = KvCacheType.f16,
                        cacheTypeV = KvCacheType.f16,
                        computeDevice = ComputeDevice.auto,
                        isLiteRtLm = false}) =>
                    loader(path, ctx, proj)
                : _defaultLoader);

  Future<LoadRecoveryGuard> _resolveRecoveryGuard() async {
    final existing = _recoveryGuard;
    if (existing != null) return existing;
    final dir = await _modelsDirectory();
    final guard = LoadRecoveryGuard(
      stateFile: File(p.join(dir.path, '.load_recovery_state.json')),
    );
    _recoveryGuard = guard;
    return guard;
  }

  /// Returns the crash-learned safe ceiling for [modelId], if one exists.
  Future<LearnedSafeConfig?> learnedSafeConfigFor(String modelId) async {
    final guard = await _resolveRecoveryGuard();
    return guard.ceilingFor(modelId);
  }

  /// Updates runtime parameters for subsequent loads. Call [reloadWithRuntimeConfig]
  /// to apply immediately to an already-loaded model.
  void configureRuntime({
    int? contextSize,
    KvCacheType? cacheTypeK,
    KvCacheType? cacheTypeV,
    ComputeDevice? computeDevice,
  }) {
    if (contextSize != null && contextSize >= 512) {
      _contextSize = contextSize;
    }
    if (cacheTypeK != null) _cacheTypeK = cacheTypeK;
    if (cacheTypeV != null) _cacheTypeV = cacheTypeV;
    if (computeDevice != null) _computeDevice = computeDevice;
  }

  /// Applies new context / KV cache / accelerator settings and reloads [modelId]
  /// (or the currently loaded model) cleanly from disk.
  Future<void> reloadWithRuntimeConfig({
    String? modelId,
    int? contextSize,
    KvCacheType? cacheTypeK,
    KvCacheType? cacheTypeV,
    ComputeDevice? computeDevice,
    bool clearLearnedLimit = true,
    ProgressCallback? onProgress,
  }) async {
    configureRuntime(
      contextSize: contextSize,
      cacheTypeK: cacheTypeK,
      cacheTypeV: cacheTypeV,
      computeDevice: computeDevice,
    );
    final target = modelId ?? _loadedModelId;
    if (clearLearnedLimit && target != null && target.isNotEmpty) {
      final guard = await _resolveRecoveryGuard();
      guard.clearCeiling(target);
    }
    await _disposeEngine();
    if (target != null && target.isNotEmpty) {
      await loadModel(target, onProgress: onProgress);
    }
  }

  /// Parses GGUF header metadata (layers, head dim, KV heads, sliding window,
  /// vocab size) for [modelId] without loading tensor weights into memory.
  Future<GgufHeaderMetadata?> inspectModelHeader(String modelId) async {
    final location = await findLocation(modelId);
    if (location == null || location.isLiteRtLm) return null;
    return const GgufHeaderParser().parseFile(location.file);
  }

  /// Finds the on-disk location for [modelId], if installed.
  Future<GgufModelLocation?> findLocation(String modelId) async {
    final discovered = await discover();
    final lowerModelId = modelId.toLowerCase();
    for (final model in discovered) {
      if (model.id == modelId) return model;
    }
    for (final model in discovered) {
      if (model.id.toLowerCase() == lowerModelId ||
          p.basenameWithoutExtension(model.file.path).toLowerCase() ==
              lowerModelId) {
        return model;
      }
    }
    return null;
  }

  /// Returns a user-facing reason when [filePath] is a known non-mobile or
  /// unrunnable `.litertlm` bundle (for example a browser WebGPU `-web.litertlm`
  /// file or an Intel desktop NPU build), or null when it can run natively.
  static String? incompatibleLiteRtBundleReason(String filePath) {
    final name = p.basename(filePath);
    final lower = name.toLowerCase();
    if (!lower.endsWith('.litertlm')) return null;
    if (RegExp(r'[-_]web\.litertlm$').hasMatch(lower)) {
      return 'This file ($name) is a browser WebGPU bundle and cannot run on '
          'Android\'s native LiteRT-LM runtime. Delete it and download the '
          'standard mobile .litertlm variant (without "-web") or a GGUF model '
          'from Model Store.';
    }
    if (lower.contains('_intel_') || lower.contains('-intel-')) {
      return 'This file ($name) is compiled for Intel desktop NPUs and cannot '
          'run on mobile devices. Delete it and download the standard mobile '
          '.litertlm variant instead.';
    }
    if (lower.contains('npu_uncompiled') || lower.contains('npu-uncompiled')) {
      return 'This file ($name) is an uncompiled NPU archive and cannot run '
          'directly on device. Delete it and download the standard mobile '
          '.litertlm variant instead.';
    }
    return null;
  }

  static bool _isLiteRtAcceleratorFailure(Object error) {
    final lower = error.toString().toLowerCase();
    // Unsupported generation options (thinking budget, penalties) are not a
    // GPU/NPU problem. Treating them as one reloaded the model on CPU on
    // every turn.
    if (lower.contains('thinkingbudget') ||
        lower.contains('thinking token budget') ||
        lower.contains('penalty') ||
        lower.contains('speculative')) {
      return false;
    }
    if (error is LlamaUnsupportedException) return true;
    return lower.contains('litert-lm engine creation failed') ||
        lower.contains('no available engine for backend') ||
        lower.contains('gpu_artisan') ||
        lower.contains('gpu delegate') ||
        lower.contains('npu delegate') ||
        lower.contains('backend "gpu"') ||
        lower.contains('backend "npu"') ||
        lower.contains('cachedir');
  }

  static Future<String?> _resolveLiteRtCacheDir() async {
    try {
      final tmp = await getTemporaryDirectory();
      final dir = Directory(p.join(tmp.path, 'litert_lm_cache'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir.path;
    } catch (_) {
      try {
        final dir =
            Directory(p.join(Directory.systemTemp.path, 'litert_lm_cache'));
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        return dir.path;
      } catch (_) {
        return null;
      }
    }
  }

  static Future<LlamaEngine> _defaultLoader(
    String path,
    int contextSize,
    String? projectorPath, {
    KvCacheType cacheTypeK = KvCacheType.f16,
    KvCacheType cacheTypeV = KvCacheType.f16,
    ComputeDevice computeDevice = ComputeDevice.auto,
    bool isLiteRtLm = false,
  }) async {
    if (isLiteRtLm) {
      final cacheDir = await _resolveLiteRtCacheDir();
      return LlamaEngine.load(
        LlamaModel(ModelSource.path(path)),
        params: LiteRtLmModelParams(
          contextSize: contextSize,
          device: computeDevice,
          cacheDir: cacheDir,
        ),
      );
    }
    // llama.cpp does not support Android NPU delegate; fall back cleanly to auto.
    final effectiveDevice =
        computeDevice == ComputeDevice.npu ? ComputeDevice.auto : computeDevice;
    final quantizedKv =
        cacheTypeK != KvCacheType.f16 || cacheTypeV != KvCacheType.f16;
    return LlamaEngine.load(
      LlamaModel(
        ModelSource.path(path),
        projector:
            projectorPath == null ? null : ModelSource.path(projectorPath),
      ),
      params: ModelParams(
        contextSize: contextSize,
        device: effectiveDevice,
        gpuLayers:
            effectiveDevice == ComputeDevice.cpu ? 0 : ModelParams.maxGpuLayers,
        cacheTypeK: cacheTypeK,
        cacheTypeV: cacheTypeV,
        flashAttention:
            quantizedKv ? FlashAttention.enabled : FlashAttention.auto,
      ),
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

  /// Every GGUF or LiteRT-LM model in app storage, as folders or loose files.
  Future<List<GgufModelLocation>> discover() async {
    final root = await _modelsDirectory();
    if (!await root.exists()) return const [];
    final found = <GgufModelLocation>[];
    await for (final entity in root.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (name.startsWith('.')) continue;
      if (entity is Directory) {
        final inspection = await const ModelBundleValidator().inspect(entity);
        if (inspection.format != LocalModelFormat.gguf &&
            inspection.format != LocalModelFormat.liteRtLm) {
          continue;
        }
        final files = await entity
            .list(recursive: true, followLinks: false)
            .where((item) => item is File)
            .cast<File>()
            .where((file) => !ModelBundleValidator.isArchiveJunk(
                p.relative(file.path, from: entity.path)))
            .toList();
        if (inspection.format == LocalModelFormat.liteRtLm) {
          final bundle = pickPrimaryLiteRtLm(files);
          if (bundle == null) continue;
          found.add(GgufModelLocation(
            id: name,
            file: bundle,
            totalBytes: inspection.totalBytes,
            isLiteRtLm: true,
          ));
          continue;
        }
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
      } else if (entity is File && name.toLowerCase().endsWith('.litertlm')) {
        found.add(GgufModelLocation(
          id: p.basenameWithoutExtension(name),
          file: entity,
          totalBytes: await entity.length(),
          isLiteRtLm: true,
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
            supportsVision: model.projector != null ||
                (model.isLiteRtLm && _looksMultimodalLiteRt(model.file.path)),
            supportsAudio:
                model.isLiteRtLm && _looksAudioCapableLiteRt(model.file.path),
            quantizationBits: _quantizationBitsFromName(model.file.path),
          ),
      ];
    } catch (error, stackTrace) {
      await _log(error, stackTrace, 'Failed to list local models');
      throw InferenceError('Failed to scan installed local models.', error);
    }
  }

  static bool _looksMultimodalLiteRt(String path) {
    final lower = p.basename(path).toLowerCase();
    return lower.contains('gemma-4') ||
        lower.contains('gemma4') ||
        lower.contains('gemma-3n') ||
        lower.contains('gemma3n') ||
        lower.contains('vision') ||
        lower.contains('vl');
  }

  static bool _looksAudioCapableLiteRt(String path) {
    final lower = p.basename(path).toLowerCase();
    return lower.contains('gemma-4') ||
        lower.contains('gemma4') ||
        lower.contains('gemma-3n') ||
        lower.contains('gemma3n') ||
        lower.contains('audio');
  }

  @override
  Future<void> loadModel(String modelId, {ProgressCallback? onProgress}) async {
    if (_engine != null &&
        (_loadedModelId == modelId ||
            _loadedModelId?.toLowerCase() == modelId.toLowerCase())) {
      onProgress?.call(
        const InferenceProgress(progress: 1, status: 'Model already loaded'),
      );
      return;
    }
    LoadRecoveryGuard? guard;
    var resolvedLiteRt = false;
    try {
      final location = await findLocation(modelId);
      if (location == null) {
        throw const InferenceError(
          'This local model is not installed in the app model directory.',
        );
      }
      resolvedLiteRt = location.isLiteRtLm;
      if (location.isLiteRtLm) {
        final incompatibleReason =
            incompatibleLiteRtBundleReason(location.file.path);
        if (incompatibleReason != null) {
          throw ModelFormatUnsupportedError(incompatibleReason);
        }
        if (!await _hasLiteRtLmMagic(location.file)) {
          throw const ModelCorruptedError(
            'This file is not a valid LiteRT-LM (.litertlm) bundle. The '
            'download may be incomplete. Delete it and download it again.',
          );
        }
      } else if (!await _hasGgufMagic(location.file)) {
        throw const ModelCorruptedError(
          'This file is not a valid GGUF model. The download may be '
          'incomplete. Delete it and download it again.',
        );
      }
      guard = await _resolveRecoveryGuard();
      final plan = guard.beginLoad(
        modelId: modelId,
        contextSize: _contextSize,
        kvCacheType: _cacheTypeK,
        computeDevice: _computeDevice,
        isLiteRtLm: location.isLiteRtLm,
      );
      _lastRecoveryEvent = plan.recoveryEvent;
      final loadContext = plan.contextSize;
      final loadKv = plan.kvCacheType;
      final loadDevice = plan.computeDevice;
      _contextSize = loadContext;
      if (!location.isLiteRtLm) {
        _cacheTypeK = loadKv;
        _cacheTypeV = loadKv;
      }
      _computeDevice = loadDevice;
      onProgress?.call(
        InferenceProgress(
          progress: 0.2,
          status: plan.recoveryEvent?.message ?? 'Preparing model',
        ),
      );
      await _disposeEngine();
      _visionReady = false;
      _audioReady = false;
      final projector = location.projector;
      if (!location.isLiteRtLm && projector != null) {
        // A projector that fails to load must not take the whole model down:
        // log it and load the text model alone.
        try {
          _engine = await _loader(
            location.file.path,
            loadContext,
            projector.path,
            cacheTypeK: loadKv,
            cacheTypeV: loadKv,
            computeDevice: loadDevice,
            isLiteRtLm: false,
          );
          _visionReady = true;
        } catch (error, stackTrace) {
          await _log(error, stackTrace, 'Vision projector failed to load');
        }
      }
      if (_engine == null) {
        try {
          _engine = await _loader(
            location.file.path,
            loadContext,
            null,
            cacheTypeK: loadKv,
            cacheTypeV: loadKv,
            computeDevice: loadDevice,
            isLiteRtLm: location.isLiteRtLm,
          );
          if (location.isLiteRtLm &&
              _looksMultimodalLiteRt(location.file.path)) {
            _visionReady = true;
          }
          if (location.isLiteRtLm &&
              _looksAudioCapableLiteRt(location.file.path)) {
            _audioReady = true;
          }
        } catch (error, stackTrace) {
          if (error is LlamaUnsupportedException &&
              loadDevice != ComputeDevice.auto) {
            await _log(
              error,
              stackTrace,
              'Selected accelerator ${loadDevice.name} unavailable; retrying with auto',
            );
            _engine = await _loader(
              location.file.path,
              loadContext,
              null,
              cacheTypeK: loadKv,
              cacheTypeV: loadKv,
              computeDevice: ComputeDevice.auto,
              isLiteRtLm: location.isLiteRtLm,
            );
            if (location.isLiteRtLm &&
                _looksMultimodalLiteRt(location.file.path)) {
              _visionReady = true;
            }
            if (location.isLiteRtLm &&
                _looksAudioCapableLiteRt(location.file.path)) {
              _audioReady = true;
            }
          } else {
            // If a large model exhausts memory at >2048 context, retry once
            // with a 2048 context window before surfacing an error.
            final msg = error.toString().toLowerCase();
            final looksLikeMemory = msg.contains('memory') ||
                msg.contains('alloc') ||
                msg.contains('mmap') ||
                msg.contains('context');
            if (looksLikeMemory && loadContext > 2048) {
              await _log(
                error,
                stackTrace,
                'Retrying local model load with 2048 context window',
              );
              _engine = await _loader(
                location.file.path,
                2048,
                null,
                cacheTypeK: loadKv,
                cacheTypeV: loadKv,
                computeDevice: loadDevice,
                isLiteRtLm: location.isLiteRtLm,
              );
              _contextSize = 2048;
            } else {
              rethrow;
            }
          }
        }
      }
      _loadedModelId = modelId;
      _loadedIsLiteRtLm = location.isLiteRtLm;
      guard.markLoadSucceeded(modelId);
      onProgress?.call(
        const InferenceProgress(progress: 1, status: 'Model loaded'),
      );
    } catch (error, stackTrace) {
      final lower = error.toString().toLowerCase();
      final looksMemOrDriver = lower.contains('memory') ||
          lower.contains('alloc') ||
          lower.contains('mmap') ||
          lower.contains('oom') ||
          lower.contains('vulkan') ||
          lower.contains('gpu') ||
          lower.contains('npu') ||
          error is LlamaUnsupportedException;
      guard?.markLoadFailed(
        modelId,
        looksLikeMemoryOrDriverFailure: looksMemOrDriver,
        isLiteRtLm: resolvedLiteRt,
      );
      await _log(error, stackTrace, 'Failed to load local model');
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
    final initialEngine = _engine;
    if (initialEngine == null) {
      throw const InferenceError('Model is not loaded.');
    }
    LlamaEngine engine = initialEngine;
    final hasImages =
        request.messages.any((m) => m.images?.isNotEmpty ?? false);
    final hasAudio =
        request.messages.any((m) => m.audioPaths?.isNotEmpty ?? false);
    if (hasImages && !_visionReady) {
      throw const InferenceError(
        'This model cannot read images. Pick a vision model such as SmolVLM '
        'or a Gemma 4 LiteRT-LM bundle, or remove the image.',
      );
    }
    if (hasAudio && !_audioReady) {
      throw const InferenceError(
        'This model cannot process direct audio input. Pick a multimodal '
        'LiteRT-LM model such as Gemma 4 E2B/E4B, or transcribe audio first.',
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
      // and never for longer than a safe fraction of [effectiveMaxTokens], so
      // room always stays free for tool calls and the final answer.
      var thinkingOn = request.enableThinking;
      final requestedBudget = request.thinkingBudgetTokens;
      final maxSafeThink = (effectiveMaxTokens * 0.42).round().clamp(96, 512);
      final budget = requestedBudget == null
          ? maxSafeThink
          : requestedBudget.clamp(96, maxSafeThink);
      var useNativeBudget = thinkingOn && !hasImages;
      final thinkGuardTokens = budget + 48;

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
                      maxTokens: budget,
                      // LiteRT-LM closes an exhausted thinking channel with
                      // its own end marker and rejects a forced message.
                      forcedMessage: _loadedIsLiteRtLm
                          ? null
                          : '\n\nI have enough to answer now.',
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
      final emittedBuffer = StringBuffer();
      var emittedAny = false;
      var usedTools = llamaTools;
      var retriedLiteRtOnCpu = false;
      var retriedWithoutThinking = false;
      while (true) {
        var thinkingChars = 0;
        var contentStarted = false;
        var forceAnswer = false;
        var insideInlineThinkTag = false;
        try {
          await for (final chunk in openStream(messages, usedTools)) {
            for (final choice in chunk.choices) {
              final thought = choice.delta.thinking;
              if (thought != null && thought.isNotEmpty) {
                thinkingChars += thought.length;
              }
              final rawContent = choice.delta.content;
              if (rawContent != null && rawContent.isNotEmpty) {
                if (rawContent.contains('<think>') ||
                    rawContent.contains('<thought>')) {
                  insideInlineThinkTag = true;
                }
                if (insideInlineThinkTag) {
                  thinkingChars += rawContent.length;
                  if (rawContent.contains('</think>') ||
                      rawContent.contains('</thought>')) {
                    insideInlineThinkTag = false;
                  }
                } else if (rawContent.trim().isNotEmpty) {
                  contentStarted = true;
                }
              }
              if (choice.delta.toolCalls?.isNotEmpty ?? false) {
                contentStarted = true;
              }
              final calls = choice.delta.toolCalls;
              if (calls != null) {
                for (final call in calls) {
                  final name = call.function?.name;
                  if (name == null || name.isEmpty) continue;
                  final rawArgs = call.function?.arguments;
                  if (isTruncatedToolArgsJson(rawArgs)) {
                    throw ContextExhaustedError(
                      'Tool call "$name" was truncated because the context window filled up.',
                      partialOutput: emittedBuffer.toString(),
                      currentContextSize: _contextSize,
                      truncatedToolCall: true,
                      truncatedToolName: name,
                    );
                  }
                  emittedAny = true;
                  final encoded = toolCallToText(name, rawArgs);
                  emittedBuffer.write(encoded);
                  yield ChatToken(text: encoded);
                }
              }
              final text = thinkWrapper.feed(
                thinking: choice.delta.thinking,
                content: choice.delta.content,
              );
              if (text.isNotEmpty) {
                emittedAny = true;
                emittedBuffer.write(text);
                yield ChatToken(text: text);
              }
            }
            if (chunk.usage != null) usage = chunk.usage;
            // ~3 chars per token for Qwen3/Gemma tokenizers. Stop a runaway
            // thinking pass early and re-run with thinking off so the model
            // emits the actual tool call or answer.
            if (thinkingOn &&
                !contentStarted &&
                thinkingChars ~/ 3 > thinkGuardTokens) {
              forceAnswer = true;
              break;
            }
          }
          // Also recover if the stream ended while still thinking (zero prose
          // and zero tool calls emitted): run one non-thinking pass so the user
          // gets a real response/tool call instead of an empty reply.
          if ((forceAnswer ||
                  (thinkingOn && !contentStarted && thinkingChars > 0)) &&
              !retriedWithoutThinking) {
            retriedWithoutThinking = true;
            final tail = thinkWrapper.finish();
            if (tail.isNotEmpty) yield ChatToken(text: tail);
            thinkingOn = false;
            useNativeBudget = false;
            continue;
          }
          break;
        } catch (error, stackTrace) {
          // LiteRT-LM defers native engine creation until the first generate
          // call. If GPU/NPU delegate creation fails, cleanly reload on CPU
          // once before surfacing an error.
          if (_loadedIsLiteRtLm &&
              !emittedAny &&
              !retriedLiteRtOnCpu &&
              _computeDevice != ComputeDevice.cpu &&
              _isLiteRtAcceleratorFailure(error)) {
            await _log(
              error,
              stackTrace,
              'LiteRT-LM accelerator failed on first turn; retrying on CPU',
            );
            retriedLiteRtOnCpu = true;
            final location = await findLocation(request.modelId);
            if (location != null) {
              await _disposeEngine();
              _computeDevice = ComputeDevice.cpu;
              _engine = await _loader(
                location.file.path,
                _contextSize,
                null,
                cacheTypeK: _cacheTypeK,
                cacheTypeV: _cacheTypeV,
                computeDevice: ComputeDevice.cpu,
                isLiteRtLm: true,
              );
              _loadedModelId = request.modelId;
              _loadedIsLiteRtLm = true;
              if (_looksMultimodalLiteRt(location.file.path)) {
                _visionReady = true;
              }
              if (_looksAudioCapableLiteRt(location.file.path)) {
                _audioReady = true;
              }
              engine = _engine!;
              continue;
            }
          }
          if (error is LlamaException) {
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
                final fallbackTools =
                    _compactPromptToolsFallback(request.tools);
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
          }
          rethrow;
        }
      }
      final tail = thinkWrapper.finish();
      if (tail.isNotEmpty) yield ChatToken(text: tail);
      if (usage != null) _lastMetrics = metricsFromUsage(usage);
    } catch (error, stackTrace) {
      await _log(error, stackTrace, 'Local inference failed');
      if (error is InferenceException) rethrow;
      throw _friendly(
        error,
        'Local inference failed.',
        partialOutput: '',
      );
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
    final audioPaths = message.audioPaths;
    final hasImages = images != null && images.isNotEmpty;
    final hasAudio = audioPaths != null && audioPaths.isNotEmpty;
    if (!hasImages && !hasAudio) {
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
        if (hasImages)
          for (final image in images)
            LlamaImageContent(bytes: base64Decode(image)),
        if (hasAudio)
          for (final audioPath in audioPaths)
            LlamaAudioContent(path: audioPath),
        LlamaTextContent(message.content),
      ],
    );
  }

  Future<void> _disposeEngine() async {
    final engine = _engine;
    _engine = null;
    _loadedModelId = null;
    _loadedIsLiteRtLm = false;
    _visionReady = false;
    _audioReady = false;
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

  static Future<bool> _hasLiteRtLmMagic(File file) async {
    try {
      final handle = await file.open();
      try {
        final bytes = await handle.read(8);
        return bytes.length == 8 && String.fromCharCodes(bytes) == 'LITERTLM';
      } finally {
        await handle.close();
      }
    } catch (_) {
      return false;
    }
  }

  InferenceException _friendly(
    Object error,
    String fallback, {
    String partialOutput = '',
  }) {
    final text = error.toString().toLowerCase();
    if (text.contains('context is full') ||
        text.contains('context_full') ||
        text.contains('context window') ||
        text.contains('n_ctx') ||
        text.contains('kv cache is full') ||
        text.contains('prompt is too long')) {
      return ContextExhaustedError(
        'The conversation reached the active $_contextSize-token context window.',
        partialOutput: partialOutput,
        currentContextSize: _contextSize,
        cause: error,
      );
    }
    if (text.contains('worker stopped before native cleanup') ||
        text.contains('restart the process')) {
      return InferenceError(
        'The model engine stopped. Close Blorple completely, open it again '
        'and resend your message.',
        error,
      );
    }
    if (text.contains('gpu_artisan') ||
        text.contains('klegacytflite') ||
        text.contains('kadvancedlegacytflite') ||
        text.contains('no available engine for backend')) {
      return ModelFormatUnsupportedError(
        'This LiteRT-LM bundle is built for a different runtime (such as '
        'browser WebGPU or another device NPU) and cannot run on this phone. '
        'Delete it and download the standard mobile .litertlm variant or a '
        'GGUF model from Model Store.',
        error,
      );
    }
    if (text.contains('memory') ||
        text.contains('alloc') ||
        text.contains('mmap') ||
        text.contains('oom') ||
        text.contains('bad_alloc')) {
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
