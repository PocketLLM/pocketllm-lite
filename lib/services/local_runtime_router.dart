import 'inference_service.dart';
import 'llama_cpp_inference_service.dart';
import 'local_inference_service.dart';

/// Which on-device runtime serves a model.
enum LocalRuntime { llamaCpp, liteRtLm, cactus }

/// One local `InferenceService` over all on-device runtimes.
///
/// GGUF models run through llama.cpp and `.litertlm` bundles run through
/// LiteRT-LM (with Android GPU/NPU delegates) via `llamadart`'s unified
/// `NativeAutoBackend`. Cactus-format bundles keep using the Cactus runtime.
/// Only one runtime holds a model in memory at a time: switching runtimes
/// unloads the other first so a phone is never asked to keep two models
/// resident.
class LocalRuntimeRouter implements InferenceService {
  final LlamaCppInferenceService llama;
  final LocalInferenceService cactus;

  LocalRuntimeRouter({required this.llama, required this.cactus});

  @override
  Future<bool> isAvailable() async =>
      await llama.isAvailable() || await cactus.isAvailable();

  @override
  Future<List<LLMModel>> listModels() async {
    final ggufModels = await llama.listModels();
    final cactusModels = await cactus.listModels();
    final ggufIds = ggufModels.map((model) => model.id).toSet();
    return [
      ...ggufModels,
      // A folder is either one format or the other; the ID filter is only a
      // guard against a name clash between a loose file and a bundle folder.
      ...cactusModels.where((model) => !ggufIds.contains(model.id)),
    ];
  }

  /// Which runtime owns [modelId], or null when neither has it installed.
  Future<LocalRuntime?> runtimeFor(String modelId) async {
    final location = await llama.findLocation(modelId);
    if (location != null) {
      return location.isLiteRtLm
          ? LocalRuntime.liteRtLm
          : LocalRuntime.llamaCpp;
    }
    final lower = modelId.toLowerCase();
    final gguf = await llama.listModels();
    if (gguf.any(
        (model) => model.id == modelId || model.id.toLowerCase() == lower)) {
      return LocalRuntime.llamaCpp;
    }
    final bundles = await cactus.listModels();
    if (bundles.any(
        (model) => model.id == modelId || model.id.toLowerCase() == lower)) {
      return LocalRuntime.cactus;
    }
    return null;
  }

  LocalRuntime? _lastUsed;

  Future<InferenceService> _serviceFor(String modelId) async {
    final runtime = await runtimeFor(modelId);
    _lastUsed = runtime;
    switch (runtime) {
      case LocalRuntime.llamaCpp:
      case LocalRuntime.liteRtLm:
        if (cactus.hasLoadedModel) await cactus.unloadAll();
        return llama;
      case LocalRuntime.cactus:
        if (llama.hasLoadedModel) await llama.unloadAll();
        return cactus;
      case null:
        throw const InferenceError(
          'This model is not installed on the device. Download it from the '
          'Model Store first.',
        );
    }
  }

  @override
  Future<void> loadModel(String modelId, {ProgressCallback? onProgress}) async {
    final service = await _serviceFor(modelId);
    await service.loadModel(modelId, onProgress: onProgress);
  }

  @override
  Future<void> unloadModel(String modelId) async {
    await llama.unloadModel(modelId);
    await cactus.unloadModel(modelId);
  }

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    final service = await _serviceFor(request.modelId);
    yield* service.chatStream(request);
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async {
    final service = await _serviceFor(modelId);
    return service.generateEmbeddings(text, modelId);
  }

  @override
  Future<InferenceMetrics> getMetrics() async {
    return _lastUsed == LocalRuntime.cactus
        ? cactus.getMetrics()
        : llama.getMetrics();
  }
}
