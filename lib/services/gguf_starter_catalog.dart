import '../features/model_browser/domain/model_store_model.dart';

/// One hand-checked GGUF model the app can download without any catalog
/// server. Sizes, SHA-256 digests and licenses were read from the Hugging Face
/// Hub API on 2026-11-26 (`/api/models/<repo>?blobs=true`). They are pinned
/// here so a download is verified byte for byte and the license shown to the
/// user is the one the Hub reported, never a guess.
///
/// Only [verifiedOnDevice] models have been loaded and run through the
/// llama.cpp runtime by the project's smoke test. The rest use the same
/// runtime and the same Q4_K_M quantization but have not been run here.
class GgufStarterModel {
  final String id;
  final String name;
  final String repo;
  final String filename;
  final int sizeBytes;
  final String sha256;
  final String license;
  final String description;

  /// Companion file (the vision projector of an image model), or null.
  final GgufCompanionFile? companion;

  /// Shown first in onboarding.
  final bool featured;

  /// Ran end to end in `integration_test/llama_smoke_test.dart`.
  final bool verifiedOnDevice;

  const GgufStarterModel({
    required this.id,
    required this.name,
    required this.repo,
    required this.filename,
    required this.sizeBytes,
    required this.sha256,
    required this.license,
    required this.description,
    this.featured = false,
    this.verifiedOnDevice = false,
    this.companion,
  });

  String get downloadUrl =>
      'https://huggingface.co/$repo/resolve/main/$filename';
  String get repoUrl => 'https://huggingface.co/$repo';

  ModelStoreModel toStoreModel() => ModelStoreModel(
        id: id,
        name: name,
        runtime: ModelStoreRuntime.onDevice,
        sizeMb: (sizeBytes / (1024 * 1024)).ceil(),
        downloadUrl: downloadUrl,
        archiveFilename: filename,
        quantizationBits: 4,
        capabilities:
            companion == null ? const {'Text'} : const {'Text', 'Vision'},
        source: verifiedOnDevice
            ? 'Hugging Face · llama.cpp · run on a test device'
            : 'Hugging Face · llama.cpp · not yet run on a test device',
        license: license,
        licenseUrl: repoUrl,
        isGguf: true,
        sha256: sha256,
        description: description,
        featured: featured,
        sizeBytes: sizeBytes,
        companionFilename: companion?.filename,
        companionUrl: companion == null
            ? null
            : 'https://huggingface.co/$repo/resolve/main/${companion!.filename}',
        companionSizeBytes: companion?.sizeBytes,
        companionSha256: companion?.sha256,
      );
}

/// A file downloaded next to the main model.
class GgufCompanionFile {
  final String filename;
  final int sizeBytes;
  final String sha256;

  const GgufCompanionFile({
    required this.filename,
    required this.sizeBytes,
    required this.sha256,
  });
}

const ggufStarterCatalog = <GgufStarterModel>[
  GgufStarterModel(
    id: 'smolvlm-500m-instruct-q8_0',
    name: 'SmolVLM 500M (images)',
    repo: 'ggml-org/SmolVLM-500M-Instruct-GGUF',
    filename: 'SmolVLM-500M-Instruct-Q8_0.gguf',
    sizeBytes: 436806912,
    sha256: '9d4612de6a42214499e301494a3ecc2be0abdd9de44e663bda63f1152fad1bf4',
    license: 'Apache-2.0',
    description:
        'Reads photos and screenshots: describe, extract text, answer questions. Small.',
    companion: GgufCompanionFile(
      filename: 'mmproj-SmolVLM-500M-Instruct-Q8_0.gguf',
      sizeBytes: 108783360,
      sha256:
          'd1eb8b6b23979205fdf63703ed10f788131a3f812c7b1f72e0119d5d81295150',
    ),
  ),
  GgufStarterModel(
    id: 'smollm2-360m-instruct-q4_k_m',
    name: 'SmolLM2 360M Instruct',
    repo: 'unsloth/SmolLM2-360M-Instruct-GGUF',
    filename: 'SmolLM2-360M-Instruct-Q4_K_M.gguf',
    sizeBytes: 270590560,
    sha256: '16c7f1667fea34bacad196a57b548effcb37614db4ab5677a20c8c7b823b9e63',
    license: 'Apache-2.0',
    description: 'Tiny and quick. For phones with about 2 GB of RAM.',
  ),
  GgufStarterModel(
    id: 'qwen3-0.6b-q4_k_m',
    name: 'Qwen3 0.6B',
    repo: 'unsloth/Qwen3-0.6B-GGUF',
    filename: 'Qwen3-0.6B-Q4_K_M.gguf',
    sizeBytes: 396705472,
    sha256: 'ac2d97712095a558e31573f62f466a3f9d93990898b0ec79d7c974c1780d524a',
    license: 'Apache-2.0',
    description:
        'Small and fast with good multilingual chat. A good first model.',
    featured: true,
    verifiedOnDevice: true,
  ),
  GgufStarterModel(
    id: 'gemma-3-1b-it-q4_k_m',
    name: 'Gemma 3 1B',
    repo: 'unsloth/gemma-3-1b-it-GGUF',
    filename: 'gemma-3-1b-it-Q4_K_M.gguf',
    sizeBytes: 806058272,
    sha256: '8270790f3ab69fdfe860b7b64008d9a19986d8df7e407bb018184caa08798ebd',
    license: 'Gemma Terms of Use',
    description: 'Balanced writing and answers for phones with 4 GB or more.',
    featured: true,
  ),
  GgufStarterModel(
    id: 'llama-3.2-1b-instruct-q4_k_m',
    name: 'Llama 3.2 1B Instruct',
    repo: 'unsloth/Llama-3.2-1B-Instruct-GGUF',
    filename: 'Llama-3.2-1B-Instruct-Q4_K_M.gguf',
    sizeBytes: 807694368,
    sha256: '3f5a22426976ab26cfe84dba63c1d08391717abb1af893e10f1b2968d862dcc1',
    license: 'Llama 3.2 Community License',
    description: 'Reliable general chat in a small size.',
  ),
  GgufStarterModel(
    id: 'qwen3-1.7b-q4_k_m',
    name: 'Qwen3 1.7B',
    repo: 'unsloth/Qwen3-1.7B-GGUF',
    filename: 'Qwen3-1.7B-Q4_K_M.gguf',
    sizeBytes: 1107409472,
    sha256: 'b139949c5bd74937ad8ed8c8cf3d9ffb1e99c866c823204dc42c0d91fa181897',
    license: 'Apache-2.0',
    description: 'A clear step up in reasoning. Best for 6 GB phones.',
    featured: true,
  ),
  GgufStarterModel(
    id: 'llama-3.2-3b-instruct-q4_k_m',
    name: 'Llama 3.2 3B Instruct',
    repo: 'unsloth/Llama-3.2-3B-Instruct-GGUF',
    filename: 'Llama-3.2-3B-Instruct-Q4_K_M.gguf',
    sizeBytes: 2019377600,
    sha256: '6c99cc00ae910f6a532a80022cb4bc1939094527a089c29294b841c0bd87f74d',
    license: 'Llama 3.2 Community License',
    description: 'Stronger answers and summaries. Wants 6 GB of RAM or more.',
  ),
  GgufStarterModel(
    id: 'qwen3-4b-q4_k_m',
    name: 'Qwen3 4B',
    repo: 'unsloth/Qwen3-4B-GGUF',
    filename: 'Qwen3-4B-Q4_K_M.gguf',
    sizeBytes: 2497281312,
    sha256: 'f6f851777709861056efcdad3af01da38b31223a3ba26e61a4f8bf3a2195813a',
    license: 'Apache-2.0',
    description: 'The most capable pick here. Wants 8 GB of RAM or more.',
    featured: true,
  ),
  GgufStarterModel(
    id: 'phi-4-mini-instruct-q4_k_m',
    name: 'Phi-4 mini Instruct',
    repo: 'unsloth/Phi-4-mini-instruct-GGUF',
    filename: 'Phi-4-mini-instruct-Q4_K_M.gguf',
    sizeBytes: 2491874272,
    sha256: '88c00229914083cd112853aab84ed51b87bdf6b9ce42f532d8c85c7c63b1730a',
    license: 'MIT',
    description: 'Strong at reasoning and maths. Wants 8 GB of RAM or more.',
  ),
  GgufStarterModel(
    id: 'gemma-3-4b-it-q4_k_m',
    name: 'Gemma 3 4B',
    repo: 'unsloth/gemma-3-4b-it-GGUF',
    filename: 'gemma-3-4b-it-Q4_K_M.gguf',
    sizeBytes: 2489894016,
    sha256: '04a43a22e8d2003deda5acc262f68ec1005fa76c735a9962a8c77042a74a7d19',
    license: 'Gemma Terms of Use',
    description: 'High quality writing. Runs as text only here. 8 GB or more.',
  ),
];

/// The starter models as store entries, featured ones first.
List<ModelStoreModel> ggufStarterStoreModels() {
  final sorted = [...ggufStarterCatalog]..sort((a, b) {
      if (a.featured != b.featured) return a.featured ? -1 : 1;
      return a.sizeBytes.compareTo(b.sizeBytes);
    });
  return [for (final model in sorted) model.toStoreModel()];
}
