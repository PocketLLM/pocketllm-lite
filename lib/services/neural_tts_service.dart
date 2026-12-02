import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';
import '../core/providers.dart';
import 'storage_service.dart';

enum NeuralTtsFamily { pocketTts, qwen3Tts, lfm3Audio, chatterbox, soprano }

class LocalNeuralTtsModel {
  final String id;
  final String name;
  final String modelPath;
  final String? projectorPath;
  final NeuralTtsFamily family;
  final int sizeBytes;

  const LocalNeuralTtsModel({
    required this.id,
    required this.name,
    required this.modelPath,
    this.projectorPath,
    required this.family,
    required this.sizeBytes,
  });

  TextToSpeechAdapter get adapter => switch (family) {
        NeuralTtsFamily.pocketTts => const PocketTtsAdapter(),
        NeuralTtsFamily.qwen3Tts => const Qwen3TtsAdapter(),
        NeuralTtsFamily.lfm3Audio => const Lfm3AudioTtsAdapter(),
        NeuralTtsFamily.chatterbox => const ChatterboxTtsAdapter(),
        NeuralTtsFamily.soprano => const SopranoTtsAdapter(),
      };
}

class NeuralTtsSynthesisOutput {
  final Uint8List wavBytes;
  final int sampleRateHz;
  final Duration duration;

  const NeuralTtsSynthesisOutput({
    required this.wavBytes,
    required this.sampleRateHz,
    required this.duration,
  });
}

abstract class NeuralTtsRunner {
  Future<NeuralTtsSynthesisOutput> synthesize({
    required LocalNeuralTtsModel model,
    required String text,
    String? language,
    String? voice,
  });
  Future<void> dispose();
}

class LlamadartNeuralTtsRunner implements NeuralTtsRunner {
  TextToSpeechEngine? _engine;
  String? _loadedModelId;

  Future<TextToSpeechEngine> _ensureEngine(LocalNeuralTtsModel model) async {
    if (_engine != null && _loadedModelId == model.id) {
      return _engine!;
    }
    await dispose();
    final ttsModel = TextToSpeechModel(
      ModelSource.path(model.modelPath),
      projector: model.projectorPath == null
          ? null
          : ModelSource.path(model.projectorPath!),
      adapter: model.adapter,
    );
    final params = model.family == NeuralTtsFamily.chatterbox
        ? const ModelParams(maxParallelSequences: 2)
        : const ModelParams();
    final engine = await TextToSpeechEngine.load(ttsModel, params: params);
    _engine = engine;
    _loadedModelId = model.id;
    return engine;
  }

  @override
  Future<NeuralTtsSynthesisOutput> synthesize({
    required LocalNeuralTtsModel model,
    required String text,
    String? language,
    String? voice,
  }) async {
    final engine = await _ensureEngine(model);
    final caps = await engine.capabilities;
    final reqLanguage =
        (caps.supportsLanguage && language != null && language.isNotEmpty)
            ? language
            : null;
    final reqVoice = (caps.supportsVoice && voice != null && voice.isNotEmpty)
        ? voice
        : null;
    final result = await engine.synthesizeOnce(
      TextToSpeechRequest(
        text: text,
        language: reqLanguage,
        voice: reqVoice,
      ),
    );
    return NeuralTtsSynthesisOutput(
      wavBytes: result.toWavBytes(),
      sampleRateHz: result.sampleRateHz,
      duration: result.duration,
    );
  }

  @override
  Future<void> dispose() async {
    final engine = _engine;
    _engine = null;
    _loadedModelId = null;
    if (engine != null) await engine.dispose();
  }
}

/// On-device neural speech synthesis backed by `llamadart`'s
/// [TextToSpeechEngine] (Pocket TTS, Qwen3-TTS, LFM3-Audio, Chatterbox,
/// Soprano), with clean discovery and preference storage.
class NeuralTtsService {
  final NeuralTtsRunner _runner;
  final StorageService? _storage;
  final Future<Directory> Function() _documentsDirectory;

  NeuralTtsService({
    NeuralTtsRunner? runner,
    StorageService? storage,
    Future<Directory> Function()? documentsDirectory,
  })  : _runner = runner ?? LlamadartNeuralTtsRunner(),
        _storage = storage,
        _documentsDirectory =
            documentsDirectory ?? getApplicationDocumentsDirectory;

  static NeuralTtsFamily inferFamilyFromFilename(String filename) {
    final lower = filename.toLowerCase();
    if (lower.contains('qwen3') || lower.contains('qwen-3')) {
      return NeuralTtsFamily.qwen3Tts;
    }
    if (lower.contains('lfm3') || lower.contains('lfm-3')) {
      return NeuralTtsFamily.lfm3Audio;
    }
    if (lower.contains('chatterbox')) {
      return NeuralTtsFamily.chatterbox;
    }
    if (lower.contains('soprano')) {
      return NeuralTtsFamily.soprano;
    }
    return NeuralTtsFamily.pocketTts;
  }

  String? get selectedModelId {
    final raw = _storage?.getSetting(AppConstants.neuralTtsModelIdKey);
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  String? get selectedVoice {
    final raw = _storage?.getSetting(AppConstants.neuralTtsVoiceKey);
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  Future<void> setSelectedModel(String? modelId, {String? voice}) async {
    final storage = _storage;
    if (storage == null) return;
    await storage.saveSetting(
      AppConstants.neuralTtsModelIdKey,
      modelId?.trim() ?? '',
    );
    if (voice != null) {
      await storage.saveSetting(AppConstants.neuralTtsVoiceKey, voice.trim());
    }
    if (modelId == null || modelId.trim().isEmpty) {
      await _runner.dispose();
    }
  }

  Future<Directory> getTtsModelsDirectory() async {
    final docs = await _documentsDirectory();
    final dir = Directory(p.join(docs.path, 'tts_models'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Discovers installed neural TTS GGUF + projector bundles under `tts_models/`.
  Future<List<LocalNeuralTtsModel>> listModels() async {
    final root = await getTtsModelsDirectory();
    if (!await root.exists()) return const [];
    final found = <LocalNeuralTtsModel>[];
    final entries = root.listSync();

    // Support both per-model subfolders and loose GGUFs in tts_models/.
    for (final entry in entries) {
      if (entry is Directory) {
        final files = entry
            .listSync()
            .whereType<File>()
            .where((f) => f.path.toLowerCase().endsWith('.gguf'))
            .toList();
        if (files.isEmpty) continue;
        File? projector;
        final primaries = <File>[];
        for (final f in files) {
          final lower = p.basename(f.path).toLowerCase();
          if (lower.contains('mmproj') || lower.contains('projector')) {
            projector ??= f;
          } else {
            primaries.add(f);
          }
        }
        if (primaries.isEmpty) continue;
        primaries.sort((a, b) => b.lengthSync().compareTo(a.lengthSync()));
        final main = primaries.first;
        final id = p.basename(entry.path).toLowerCase();
        found.add(
          LocalNeuralTtsModel(
            id: id,
            name: p.basename(entry.path),
            modelPath: main.path,
            projectorPath: projector?.path,
            family: inferFamilyFromFilename(p.basename(main.path)),
            sizeBytes: main.lengthSync() + (projector?.lengthSync() ?? 0),
          ),
        );
      } else if (entry is File &&
          entry.path.toLowerCase().endsWith('.gguf') &&
          !p.basename(entry.path).toLowerCase().contains('mmproj')) {
        final base = p.basenameWithoutExtension(entry.path);
        found.add(
          LocalNeuralTtsModel(
            id: base.toLowerCase(),
            name: base,
            modelPath: entry.path,
            family: inferFamilyFromFilename(base),
            sizeBytes: entry.lengthSync(),
          ),
        );
      }
    }
    found.sort((a, b) => a.name.compareTo(b.name));
    return found;
  }

  /// Resolves the currently configured neural TTS model, or null if none is
  /// selected / installed (in which case callers fall back to system TTS).
  Future<LocalNeuralTtsModel?> resolveActiveModel() async {
    final targetId = selectedModelId;
    if (targetId == null) return null;
    final models = await listModels();
    for (final m in models) {
      if (m.id == targetId.toLowerCase()) return m;
    }
    return null;
  }

  /// Synthesizes [text] into WAV bytes using the active (or specified) neural
  /// TTS model. Returns `null` when no neural TTS model is active.
  Future<NeuralTtsSynthesisOutput?> synthesize(
    String text, {
    LocalNeuralTtsModel? modelOverride,
    String? language,
    String? voice,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;
    final model = modelOverride ?? await resolveActiveModel();
    if (model == null) return null;
    return _runner.synthesize(
      model: model,
      text: clean,
      language: language,
      voice: voice ?? selectedVoice,
    );
  }

  Future<void> dispose() => _runner.dispose();
}

final neuralTtsServiceProvider = Provider<NeuralTtsService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final service = NeuralTtsService(storage: storage);
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
});
