import '../services/llama_cpp_inference_service.dart';
import '../services/model_bundle_validator.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/providers.dart';
import '../core/constants/app_constants.dart';
import '../models/local_model.dart';
import '../models/model_manifest.dart';
import '../services/model_storage_service.dart';

class ModelManagerState {
  static const _unset = Object();

  final Map<String, LocalModel> models;
  final String? activeDownloadId;
  final String? activeLoadedId;
  final String? error;

  const ModelManagerState({
    required this.models,
    this.activeDownloadId,
    this.activeLoadedId,
    this.error,
  });

  ModelManagerState copyWith({
    Map<String, LocalModel>? models,
    Object? activeDownloadId = _unset,
    Object? activeLoadedId = _unset,
    Object? error = _unset,
  }) {
    return ModelManagerState(
      models: models ?? this.models,
      activeDownloadId: identical(activeDownloadId, _unset)
          ? this.activeDownloadId
          : activeDownloadId as String?,
      activeLoadedId: identical(activeLoadedId, _unset)
          ? this.activeLoadedId
          : activeLoadedId as String?,
      error: identical(error, _unset) ? this.error : error as String?,
    );
  }
}

class ModelManagerNotifier extends Notifier<ModelManagerState> {
  @override
  ModelManagerState build() {
    Future.microtask(scanLocalModels);
    return const ModelManagerState(models: {});
  }

  Future<void> scanLocalModels() async {
    try {
      final modelDirectory =
          await ModelStorageService.instance.getModelDirectory();
      final persisted = _loadPersistedManifests();
      final discovered = <String, LocalModel>{};
      await for (final entity in modelDirectory.list(followLinks: false)) {
        try {
          if (entity is Directory) {
            if (p.basename(entity.path).startsWith('.')) continue;
            final inspection =
                await const ModelBundleValidator().inspect(entity);
            final id = p.basename(entity.path);
            if (inspection.isRunnable) {
              // A Cactus bundle. `config.txt` stands in as the registered file so
              // removing the model deletes the whole folder.
              final manifest = persisted[id]?.copyWith(
                    status: persisted[id]!.status ==
                            ModelSupportStatus.backendUnsupported
                        ? ModelSupportStatus.installedUntested
                        : persisted[id]!.status,
                  ) ??
                  _manifestForLocalFile(
                    id: id,
                    filename: id,
                    sizeBytes: inspection.totalBytes,
                    status: ModelSupportStatus.installedUntested,
                  );
              discovered[id] = _localModelFromManifest(
                manifest,
                localPath: p.join(entity.path, 'config.txt'),
                customImport: manifest.source != 'cactus-download',
              );
            } else if (inspection.format == LocalModelFormat.gguf) {
              // GGUF folders run through llama.cpp. Use the exact same primary
              // file selection as LlamaCppInferenceService so a folder with
              // only an mmproj projector never aborts scanning other models.
              final files = await entity
                  .list(recursive: true, followLinks: false)
                  .where((item) => item is File)
                  .cast<File>()
                  .where((file) => !ModelBundleValidator.isArchiveJunk(
                      p.relative(file.path, from: entity.path)))
                  .toList();
              final ggufFile = pickPrimaryGguf(files);
              if (ggufFile == null) continue;
              final manifest = (persisted[id] ??
                      _manifestForLocalFile(
                        id: id,
                        filename: p.basename(ggufFile.path),
                        sizeBytes: inspection.totalBytes,
                        status: ModelSupportStatus.installedUntested,
                        isGguf: true,
                      ))
                  .copyWith(
                      status: _upgradeLegacyStatus(persisted[id]?.status));
              // A projector file next to the model means it can read images.
              final hasProjector = findProjector(files) != null;
              discovered[id] = _localModelFromManifest(
                hasProjector
                    ? manifest.copyWith(
                        supportsVision: true,
                        capabilities: {...manifest.capabilities, 'Vision'}
                            .toList(growable: false),
                      )
                    : manifest,
                localPath: ggufFile.path,
                customImport: true,
              );
            } else if (inspection.format == LocalModelFormat.liteRtLm) {
              final files = await entity
                  .list(recursive: true, followLinks: false)
                  .where((item) => item is File)
                  .cast<File>()
                  .where((file) => !ModelBundleValidator.isArchiveJunk(
                      p.relative(file.path, from: entity.path)))
                  .toList();
              final bundleFile = pickPrimaryLiteRtLm(files);
              if (bundleFile == null) continue;
              final manifest = (persisted[id] ??
                      _manifestForLocalFile(
                        id: id,
                        filename: p.basename(bundleFile.path),
                        sizeBytes: inspection.totalBytes,
                        status: ModelSupportStatus.installedUntested,
                        isLiteRtLm: true,
                      ))
                  .copyWith(
                      status: _upgradeLegacyStatus(persisted[id]?.status));
              discovered[id] = _localModelFromManifest(
                manifest,
                localPath: bundleFile.path,
                customImport: true,
              );
            }
          } else if (entity is File &&
              entity.path.toLowerCase().endsWith('.gguf') &&
              !p.basename(entity.path).toLowerCase().contains('mmproj')) {
            // Older builds stored GGUF files directly in /models. llama.cpp can
            // open loose files directly, so they are runnable too.
            final id = p.basenameWithoutExtension(entity.path);
            final existing = persisted[id];
            final manifest = (existing ??
                    _manifestForLocalFile(
                      id: id,
                      filename: p.basename(entity.path),
                      sizeBytes: await entity.length(),
                      status: ModelSupportStatus.installedUntested,
                      isGguf: true,
                    ))
                .copyWith(status: _upgradeLegacyStatus(existing?.status));
            discovered[id] = _localModelFromManifest(
              manifest,
              localPath: entity.path,
              customImport: true,
            );
          } else if (entity is File &&
              entity.path.toLowerCase().endsWith('.litertlm')) {
            final id = p.basenameWithoutExtension(entity.path);
            final existing = persisted[id];
            final manifest = (existing ??
                    _manifestForLocalFile(
                      id: id,
                      filename: p.basename(entity.path),
                      sizeBytes: await entity.length(),
                      status: ModelSupportStatus.installedUntested,
                      isLiteRtLm: true,
                    ))
                .copyWith(status: _upgradeLegacyStatus(existing?.status));
            discovered[id] = _localModelFromManifest(
              manifest,
              localPath: entity.path,
              customImport: true,
            );
          }
        } catch (entryError) {
          // One unreadable or incomplete model entry must never hide valid models.
          debugPrint(
              'Skipping malformed model entry ${entity.path}: $entryError');
        }
      }
      state = state.copyWith(models: discovered, error: null);
      await _persistManifests(
        discovered.values.map((model) => model.manifest!).toList(),
      );
    } catch (error) {
      debugPrint('Error scanning local models: $error');
      state = state.copyWith(
        error: 'Installed models could not be scanned: $error',
      );
    }
  }

  /// Builds before v1.1 marked every GGUF file as unsupported on-device. They
  /// run through llama.cpp now, so that stale status becomes "untested" until
  /// a real load succeeds. Other statuses are kept as they are.
  ModelSupportStatus _upgradeLegacyStatus(ModelSupportStatus? previous) {
    if (previous == null || previous == ModelSupportStatus.backendUnsupported) {
      return ModelSupportStatus.installedUntested;
    }
    return previous;
  }

  Future<void> triggerDownload(String id) async {
    final model = state.models[id];
    if (model == null) return;
    state = state.copyWith(
      error: 'Direct catalog download is unavailable for this entry. '
          'Use Explore Hugging Face, verify a GGUF file, and import it.',
    );
  }

  void cancelActiveDownload() {
    state = state.copyWith(activeDownloadId: null);
  }

  void addCustomImport(
    String path,
    String name, {
    ModelManifest? manifest,
  }) {
    final file = File(path);
    final id = p.basename(p.dirname(path));
    final resolvedManifest = manifest ??
        _manifestForLocalFile(
          id: id,
          filename: name,
          sizeBytes: file.existsSync() ? file.lengthSync() : 0,
          status: ModelSupportStatus.installedUntested,
        );
    final model = _localModelFromManifest(
      resolvedManifest,
      localPath: path,
      customImport: true,
    );
    state = state.copyWith(
      models: Map<String, LocalModel>.from(state.models)..[id] = model,
      error: null,
    );
    unawaited(_persistManifests(
      state.models.values
          .map((entry) => entry.manifest)
          .whereType<ModelManifest>()
          .toList(),
    ));
  }

  Future<bool> loadModelToRAM(String id) async {
    final model = state.models[id];
    if (model == null || model.status != DownloadStatus.downloaded) {
      state = state.copyWith(error: 'Model "$id" is not installed.');
      return false;
    }
    try {
      final localService = ref.read(inferenceServiceFactoryProvider).local();
      await localService.loadModel(id);
      final verifiedManifest = model.manifest!.copyWith(
        status: ModelSupportStatus.tested,
        capabilities: {
          ...model.manifest!.capabilities,
          'Text generation',
        }.toList(growable: false),
        lastVerified: DateTime.now().toUtc(),
      );
      final verifiedModel = model.copyWith(
        manifest: verifiedManifest,
        capabilities: verifiedManifest.capabilities,
      );
      state = state.copyWith(
        activeLoadedId: id,
        models: Map<String, LocalModel>.from(state.models)
          ..[id] = verifiedModel,
        error: null,
      );
      await _persistManifests(
        state.models.values.map((entry) => entry.manifest!).toList(),
      );
      return true;
    } catch (error) {
      state = state.copyWith(
        error: 'Failed to load model context: $error',
      );
      return false;
    }
  }

  /// Records that [id] is currently loaded in the local runtime without
  /// triggering a reload.
  void markModelLoaded(String id) {
    if (state.activeLoadedId == id) return;
    state = state.copyWith(activeLoadedId: id);
  }

  void unloadActiveModel() {
    final modelId = state.activeLoadedId;
    if (modelId != null) {
      unawaited(
        ref.read(inferenceServiceFactoryProvider).local().unloadModel(modelId),
      );
    }
    state = state.copyWith(activeLoadedId: null);
  }

  Future<void> purgeModel(String id) async {
    final model = state.models[id];
    if (state.activeLoadedId == id) unloadActiveModel();
    final localPath = model?.localPath;
    if (localPath != null) {
      await ModelStorageService.instance.deleteRegisteredModel(localPath);
    } else {
      // Also clean up bundle folders (e.g. Cactus / LiteRT-LM) by id when the
      // manifest was not in memory yet.
      final root = await ModelStorageService.instance.getModelDirectory();
      final candidate = Directory(p.join(root.path, id));
      if (await candidate.exists() &&
          p.isWithin(
              p.canonicalize(root.path), p.canonicalize(candidate.path))) {
        await candidate.delete(recursive: true);
      }
    }
    final updated = Map<String, LocalModel>.from(state.models)..remove(id);
    state = state.copyWith(models: updated, error: null);
    await _persistManifests(
      updated.values
          .where((entry) => entry.manifest != null)
          .map((entry) => entry.manifest!)
          .toList(),
    );
  }

  Future<void> purgeAllModels() async {
    unloadActiveModel();
    final ids = state.models.keys.toList(growable: false);
    for (final id in ids) {
      final localPath = state.models[id]?.localPath;
      if (localPath != null) {
        try {
          await ModelStorageService.instance.deleteRegisteredModel(localPath);
        } catch (_) {}
      }
    }
    // Remove any remaining subdirectories inside app models storage.
    try {
      final root = await ModelStorageService.instance.getModelDirectory();
      if (await root.exists()) {
        for (final entity in root.listSync()) {
          if (p.basename(entity.path).startsWith('.')) continue;
          try {
            entity.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
    state = state.copyWith(models: const {}, activeLoadedId: null, error: null);
    await _persistManifests(const []);
  }

  Map<String, ModelManifest> _loadPersistedManifests() {
    final raw = ref.read(storageServiceProvider).getSetting(
      AppConstants.modelManifestRegistryKey,
      defaultValue: const [],
    );
    if (raw is! List) return {};
    final manifests = <String, ModelManifest>{};
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        final manifest = ModelManifest.fromJson(
          Map<String, dynamic>.from(item),
        );
        manifests[manifest.id] = manifest;
      } catch (_) {
        // A malformed manifest cannot make valid installed models disappear.
      }
    }
    return manifests;
  }

  Future<void> _persistManifests(List<ModelManifest> manifests) {
    return ref.read(storageServiceProvider).saveSetting(
          AppConstants.modelManifestRegistryKey,
          manifests
              .map((manifest) => manifest.toJson())
              .toList(growable: false),
        );
  }

  ModelManifest _manifestForLocalFile({
    required String id,
    required String filename,
    required int sizeBytes,
    required ModelSupportStatus status,
    bool isGguf = false,
    bool isLiteRtLm = false,
  }) {
    final lower = filename.toLowerCase();
    final detectedLiteRt = isLiteRtLm || lower.endsWith('.litertlm');
    final detectedGguf = isGguf || lower.endsWith('.gguf');
    final quantization = RegExp(
      r'(I?Q\d(?:_[A-Z0-9]+)+|BF16|FP16|FP32|F16|F32|INT[48])',
      caseSensitive: false,
    ).firstMatch(filename)?.group(0)?.toUpperCase();
    final isMultimodalLiteRt = detectedLiteRt &&
        (lower.contains('gemma-4') ||
            lower.contains('gemma4') ||
            lower.contains('gemma-3n') ||
            lower.contains('gemma3n') ||
            lower.contains('vision') ||
            lower.contains('vl'));
    return ModelManifest(
      id: id,
      displayName: p.basenameWithoutExtension(filename),
      source: 'local-import',
      quantization: quantization,
      fileSizeBytes: sizeBytes,
      supportsVision: isMultimodalLiteRt,
      capabilities: isMultimodalLiteRt
          ? const ['Text generation', 'Vision']
          : const ['Text generation'],
      backendCompatibility: detectedLiteRt
          ? const ['LiteRT-LM (.litertlm)']
          : detectedGguf
              ? const ['llama.cpp (GGUF)']
              : const ['Cactus bundle runtime'],
      minimumBackendVersion:
          (detectedLiteRt || detectedGguf) ? '0.21.0' : '1.3.0',
      status: status,
      lastVerified: DateTime.now().toUtc(),
    );
  }

  LocalModel _localModelFromManifest(
    ModelManifest manifest, {
    required String localPath,
    required bool customImport,
  }) {
    return LocalModel(
      id: manifest.id,
      name: manifest.displayName,
      downloadUrl: '',
      fileSizeInBytes: manifest.fileSizeBytes,
      localPath: localPath,
      status: DownloadStatus.downloaded,
      downloadProgress: 1,
      isCustomImport: customImport,
      description: manifest.status.label,
      provider: manifest.provider,
      family: manifest.family,
      capabilities: manifest.capabilities,
      manifest: manifest,
    );
  }
}

final modelManagerProvider =
    NotifierProvider<ModelManagerNotifier, ModelManagerState>(
  ModelManagerNotifier.new,
);
