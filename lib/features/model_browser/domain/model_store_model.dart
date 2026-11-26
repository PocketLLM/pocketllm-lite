enum ModelStoreRuntime { onDevice, speech, huggingFace, ollama }

class ModelStoreModel {
  final String id;
  final String name;
  final ModelStoreRuntime runtime;
  final int sizeMb;
  final String downloadUrl;
  final String archiveFilename;
  final int quantizationBits;
  final Set<String> capabilities;
  final String source;
  final String? license;
  final String? licenseUrl;

  /// True for a single GGUF file served to the llama.cpp runtime (as opposed
  /// to a Cactus archive that is extracted).
  final bool isGguf;

  /// Expected SHA-256 of the downloaded file, when the source publishes one.
  final String? sha256;

  /// One line on what the model is good for. Shown in the store and onboarding.
  final String? description;

  /// Exact size in bytes when the source publishes it (used to verify the
  /// download byte for byte). [sizeMb] is only a rounded figure for display.
  final int? sizeBytes;

  /// A second file that must be installed beside the model, such as the
  /// vision projector of an image model. Same folder, verified the same way.
  final String? companionFilename;
  final String? companionUrl;
  final int? companionSizeBytes;
  final String? companionSha256;

  /// Offered first in onboarding.
  final bool featured;

  const ModelStoreModel({
    required this.id,
    required this.name,
    required this.runtime,
    required this.sizeMb,
    required this.downloadUrl,
    required this.archiveFilename,
    required this.quantizationBits,
    required this.capabilities,
    required this.source,
    this.license,
    this.licenseUrl,
    this.isGguf = false,
    this.sha256,
    this.description,
    this.featured = false,
    this.sizeBytes,
    this.companionFilename,
    this.companionUrl,
    this.companionSizeBytes,
    this.companionSha256,
  });

  bool get hasCompanion => companionFilename != null;

  bool get isEmbedding => capabilities.contains('Embeddings');
  bool get isSpeech => runtime == ModelStoreRuntime.speech;
}
