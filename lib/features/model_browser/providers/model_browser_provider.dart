import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';
import '../domain/hf_model.dart';

enum HfFormatFilter { all, gguf, liteRtLm, image, tts, translation }

/// Verified, mobile-friendly Hugging Face repositories that always appear in
/// their respective categories (and merge cleanly with live Hub search results)
/// so LiteRT-LM, Image Gen (SD.cpp), Neural TTS, and Translator tabs are never
/// empty or flooded with incompatible desktop/video repos.
final List<HFModel> curatedImageGenHfModels = [
  HFModel(
    id: 'concedo/sdxs-512-tinySDdistilled-GGUF',
    author: 'concedo',
    name: 'sdxs-512-tinySDdistilled-GGUF',
    downloads: 11200,
    likes: 42,
    tags: const ['gguf', 'stable-diffusion.cpp', 'text-to-image'],
    lastModified: DateTime.utc(2026, 10, 1),
    pipelineTag: 'text-to-image',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'Green-Sky/SD-Turbo-GGUF',
    author: 'Green-Sky',
    name: 'SD-Turbo-GGUF',
    downloads: 24700,
    likes: 58,
    tags: const ['gguf', 'stable-diffusion.cpp', 'text-to-image'],
    lastModified: DateTime.utc(2026, 10, 1),
    pipelineTag: 'text-to-image',
    isGated: false,
    license: 'other',
  ),
  HFModel(
    id: 'samoudi/sd-turbo-gguf',
    author: 'samoudi',
    name: 'sd-turbo-gguf',
    downloads: 15300,
    likes: 29,
    tags: const ['gguf', 'stable-diffusion.cpp', 'text-to-image'],
    lastModified: DateTime.utc(2026, 10, 1),
    pipelineTag: 'text-to-image',
    isGated: false,
    license: 'other',
  ),
  HFModel(
    id: 'leejet/Z-Image-Turbo-GGUF',
    author: 'leejet',
    name: 'Z-Image-Turbo-GGUF',
    downloads: 387000,
    likes: 310,
    tags: const ['gguf', 'stable-diffusion.cpp', 'text-to-image'],
    lastModified: DateTime.utc(2026, 11, 1),
    pipelineTag: 'text-to-image',
    isGated: false,
    license: 'apache-2.0',
  ),
];

final List<HFModel> curatedLiteRtLmHfModels = [
  HFModel(
    id: 'litert-community/gemma-4-E2B-it-litert-lm',
    author: 'litert-community',
    name: 'gemma-4-E2B-it-litert-lm',
    downloads: 1646000,
    likes: 410,
    tags: const ['litert-lm', 'chat', 'text-generation'],
    lastModified: DateTime.utc(2026, 11, 15),
    pipelineTag: 'text-generation',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'litert-community/gemma-4-E4B-it-litert-lm',
    author: 'litert-community',
    name: 'gemma-4-E4B-it-litert-lm',
    downloads: 1211000,
    likes: 360,
    tags: const ['litert-lm', 'chat', 'text-generation'],
    lastModified: DateTime.utc(2026, 11, 15),
    pipelineTag: 'text-generation',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'litert-community/Qwen2.5-1.5B-Instruct',
    author: 'litert-community',
    name: 'Qwen2.5-1.5B-Instruct',
    downloads: 203300,
    likes: 92,
    tags: const ['litert-lm', 'chat', 'text-generation'],
    lastModified: DateTime.utc(2026, 10, 1),
    pipelineTag: 'text-generation',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'litert-community/DeepSeek-R1-Distill-Qwen-1.5B',
    author: 'litert-community',
    name: 'DeepSeek-R1-Distill-Qwen-1.5B',
    downloads: 105900,
    likes: 57,
    tags: const ['litert-lm', 'chat', 'text-generation'],
    lastModified: DateTime.utc(2026, 10, 1),
    pipelineTag: 'text-generation',
    isGated: false,
    license: 'mit',
  ),
];

final List<HFModel> curatedTtsHfModels = [
  HFModel(
    id: 'Serveurperso/Qwen3-TTS-GGUF',
    author: 'Serveurperso',
    name: 'Qwen3-TTS-GGUF',
    downloads: 1775000,
    likes: 185,
    tags: const ['gguf', 'tts', 'qwen3-tts'],
    lastModified: DateTime.utc(2026, 11, 1),
    pipelineTag: 'text-to-speech',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'pnnbao-ump/VieNeu-TTS-v3-Turbo',
    author: 'pnnbao-ump',
    name: 'VieNeu-TTS-v3-Turbo',
    downloads: 2387000,
    likes: 112,
    tags: const ['gguf', 'tts'],
    lastModified: DateTime.utc(2026, 11, 1),
    pipelineTag: 'text-to-speech',
    isGated: false,
    license: 'apache-2.0',
  ),
];

final List<HFModel> curatedTranslatorHfModels = [
  HFModel(
    id: 'pfnet/plamo-3-translate-0.8b-GGUF',
    author: 'pfnet',
    name: 'plamo-3-translate-0.8b-GGUF',
    downloads: 120300,
    likes: 64,
    tags: const ['gguf', 'translation'],
    lastModified: DateTime.utc(2026, 11, 1),
    pipelineTag: 'translation',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'pfnet/plamo-3-translate-2b-GGUF',
    author: 'pfnet',
    name: 'plamo-3-translate-2b-GGUF',
    downloads: 94900,
    likes: 51,
    tags: const ['gguf', 'translation'],
    lastModified: DateTime.utc(2026, 11, 1),
    pipelineTag: 'translation',
    isGated: false,
    license: 'apache-2.0',
  ),
  HFModel(
    id: 'IndexTeam/Index-Translate-9B-GGUF',
    author: 'IndexTeam',
    name: 'Index-Translate-9B-GGUF',
    downloads: 79000,
    likes: 38,
    tags: const ['gguf', 'translation'],
    lastModified: DateTime.utc(2026, 11, 1),
    pipelineTag: 'translation',
    isGated: false,
    license: 'apache-2.0',
  ),
];

class ModelBrowserState {
  final bool isLoading;
  final List<HFModel> models;
  final String query;
  final String sort;
  final HfFormatFilter formatFilter;
  final String? error;

  ModelBrowserState({
    this.isLoading = false,
    this.models = const [],
    this.query = '',
    this.sort = 'downloads',
    this.formatFilter = HfFormatFilter.all,
    this.error,
  });

  ModelBrowserState copyWith({
    bool? isLoading,
    List<HFModel>? models,
    String? query,
    String? sort,
    HfFormatFilter? formatFilter,
    String? error,
  }) {
    return ModelBrowserState(
      isLoading: isLoading ?? this.isLoading,
      models: models ?? this.models,
      query: query ?? this.query,
      sort: sort ?? this.sort,
      formatFilter: formatFilter ?? this.formatFilter,
      error: error,
    );
  }
}

class ModelBrowserNotifier extends Notifier<ModelBrowserState> {
  int _requestGeneration = 0;

  @override
  ModelBrowserState build() {
    Future.microtask(() => searchModels(''));
    return ModelBrowserState();
  }

  static bool _matchesQuery(HFModel m, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return m.id.toLowerCase().contains(q) ||
        m.name.toLowerCase().contains(q) ||
        m.author.toLowerCase().contains(q) ||
        m.tags.any((t) => t.toLowerCase().contains(q));
  }

  static List<HFModel> _mergeAndSort(
    Iterable<List<HFModel>> lists,
    String sort,
  ) {
    final seen = <String>{};
    final merged = <HFModel>[];
    for (final list in lists) {
      for (final item in list) {
        if (seen.add(item.id)) merged.add(item);
      }
    }
    if (sort == 'likes') {
      merged.sort((a, b) => b.likes.compareTo(a.likes));
    } else if (sort == 'lastModified') {
      merged.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    } else {
      merged.sort((a, b) => b.downloads.compareTo(a.downloads));
    }
    return merged;
  }

  Future<void> searchModels(
    String query, {
    HfFormatFilter? formatOverride,
  }) async {
    final activeFilter = formatOverride ?? state.formatFilter;
    final gen = ++_requestGeneration;
    final trimmed = query.trim();

    // Seed immediately with curated entries for specialized tabs so switching
    // tabs never flashes an empty screen even while live HF search loads.
    final seed = switch (activeFilter) {
      HfFormatFilter.liteRtLm => curatedLiteRtLmHfModels
          .where((m) => _matchesQuery(m, trimmed))
          .toList(growable: false),
      HfFormatFilter.image => curatedImageGenHfModels
          .where((m) => _matchesQuery(m, trimmed))
          .toList(growable: false),
      HfFormatFilter.tts => curatedTtsHfModels
          .where((m) => _matchesQuery(m, trimmed))
          .toList(growable: false),
      HfFormatFilter.translation => curatedTranslatorHfModels
          .where((m) => _matchesQuery(m, trimmed))
          .toList(growable: false),
      _ =>
        state.formatFilter == activeFilter ? state.models : const <HFModel>[],
    };

    state = state.copyWith(
      isLoading: true,
      query: query,
      formatFilter: activeFilter,
      models: seed,
      error: null,
    );

    try {
      final hfService = ref.read(huggingFaceServiceProvider);
      List<HFModel> models;

      switch (activeFilter) {
        case HfFormatFilter.gguf:
          models = await hfService.searchModels(
            query: trimmed,
            sort: state.sort,
            library: 'gguf',
            limit: 40,
          );
        case HfFormatFilter.liteRtLm:
          // Use Hugging Face's real `filter=litert-lm` tag + `author=litert-community`
          // so every official LiteRT-LM model (Gemma 4, Qwen, DeepSeek, etc.) loads.
          final results = await Future.wait<List<HFModel>>([
            hfService
                .searchModels(
                  query: trimmed,
                  sort: state.sort,
                  library: 'all',
                  filter: 'litert-lm',
                  limit: 30,
                )
                .catchError((_) => const <HFModel>[]),
            hfService
                .searchModels(
                  query: trimmed,
                  sort: state.sort,
                  library: 'all',
                  author: 'litert-community',
                  limit: 25,
                )
                .catchError((_) => const <HFModel>[]),
          ]);
          models = _mergeAndSort([results[0], results[1], seed], state.sort);
        case HfFormatFilter.image:
          final results = await Future.wait<List<HFModel>>([
            hfService
                .searchModels(
                  query: trimmed,
                  sort: state.sort,
                  library: 'all',
                  filter: 'stable-diffusion.cpp',
                  limit: 30,
                )
                .catchError((_) => const <HFModel>[]),
            if (trimmed.isNotEmpty)
              hfService
                  .searchModels(
                    query: '$trimmed gguf',
                    sort: state.sort,
                    library: 'all',
                    limit: 16,
                  )
                  .catchError((_) => const <HFModel>[]),
          ]);
          final filteredRemote = results
              .expand((l) => l)
              .where((m) =>
                  !m.tags.contains('text-to-video') &&
                  !m.tags.contains('image-to-video') &&
                  (m.tags.contains('gguf') ||
                      m.id.toLowerCase().contains('gguf') ||
                      m.tags.contains('stable-diffusion.cpp')))
              .toList(growable: false);
          models = _mergeAndSort([seed, filteredRemote], state.sort);
        case HfFormatFilter.tts:
          final q = trimmed.isEmpty ? 'tts' : '$trimmed tts';
          final remote = await hfService
              .searchModels(
                query: q,
                sort: state.sort,
                library: 'gguf',
                limit: 30,
              )
              .catchError((_) => const <HFModel>[]);
          final filteredRemote = remote
              .where((m) =>
                  m.tags.contains('gguf') ||
                  m.id.toLowerCase().contains('gguf'))
              .toList(growable: false);
          models = _mergeAndSort([seed, filteredRemote], state.sort);
        case HfFormatFilter.translation:
          final q = trimmed.isEmpty ? 'translate' : '$trimmed translate';
          final remote = await hfService
              .searchModels(
                query: q,
                sort: state.sort,
                library: 'gguf',
                limit: 30,
              )
              .catchError((_) => const <HFModel>[]);
          final filteredRemote = remote
              .where((m) =>
                  m.tags.contains('gguf') ||
                  m.id.toLowerCase().contains('gguf'))
              .toList(growable: false);
          models = _mergeAndSort([seed, filteredRemote], state.sort);
        case HfFormatFilter.all:
          final results = await Future.wait<List<HFModel>>([
            hfService
                .searchModels(
                  query: trimmed,
                  sort: state.sort,
                  library: 'gguf',
                  limit: 28,
                )
                .catchError((_) => const <HFModel>[]),
            hfService
                .searchModels(
                  query: trimmed,
                  sort: state.sort,
                  library: 'all',
                  filter: 'litert-lm',
                  limit: 16,
                )
                .catchError((_) => const <HFModel>[]),
            Future.value(
              curatedImageGenHfModels
                  .where((m) => _matchesQuery(m, trimmed))
                  .toList(growable: false),
            ),
          ]);
          models = _mergeAndSort(results, state.sort);
      }

      if (gen != _requestGeneration) return;
      state = state.copyWith(isLoading: false, models: models);
    } catch (e) {
      if (gen != _requestGeneration) return;
      state = state.copyWith(
        isLoading: false,
        models: seed.isNotEmpty ? seed : state.models,
        error: seed.isEmpty ? e.toString() : null,
      );
    }
  }

  Future<void> setSort(String sort) async {
    if (sort == state.sort) return;
    state = state.copyWith(sort: sort);
    await searchModels(state.query);
  }

  Future<void> setFormatFilter(HfFormatFilter filter) async {
    if (filter == state.formatFilter && state.models.isNotEmpty) return;
    await searchModels(state.query, formatOverride: filter);
  }
}

final modelBrowserProvider =
    NotifierProvider<ModelBrowserNotifier, ModelBrowserState>(
  ModelBrowserNotifier.new,
);

final modelDetailsProvider = FutureProvider.family<HFModel, String>((
  ref,
  modelId,
) async {
  final hfService = ref.read(huggingFaceServiceProvider);
  return await hfService.getModelDetails(modelId);
});

final modelFilesProvider = FutureProvider.family<List<HFModelFile>, String>((
  ref,
  modelId,
) async {
  final hfService = ref.read(huggingFaceServiceProvider);
  String? socModel;
  try {
    final profile =
        await ref.read(deviceSpecServiceProvider).getHardwareProfile();
    socModel = profile.socModel;
  } catch (_) {
    // Non-critical: fall back to universal mobile filtering.
  }
  return await hfService.getModelFiles(modelId, deviceSocModel: socModel);
});
