import 'dart:async';
import 'dart:io';

import 'package:animations/animations.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;

import '../../../core/design_system/pocket_design_system.dart';
import '../../../core/domain/background_task.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/download_progress_button.dart';
import '../../../core/widgets/model_fit_dialog.dart';
import '../../../design_system/design_system.dart';
import '../../../models/local_model.dart';
import '../../../models/model_manifest.dart';
import '../../../providers/model_manager_provider.dart';
import '../../../services/device_model_fit_service.dart';
import '../../../services/image_studio_service.dart';
import '../../../services/model_storage_service.dart';
import '../../../services/neural_tts_service.dart';
import '../../../services/offline_translator_service.dart';
import '../../chat/presentation/providers/chat_provider.dart';
import '../../chat/presentation/providers/models_provider.dart';
import '../domain/hf_model.dart';
import '../domain/model_store_model.dart';
import '../domain/ollama_command.dart';
import '../providers/model_browser_provider.dart';
import '../providers/model_store_provider.dart';
import 'widgets/company_logo_badge.dart';

enum _StoreCategory {
  all,
  chat,
  liteRtLm,
  gguf,
  speech,
  translator,
  image,
  embeddings,
  installed,
}

/// Removes leading YAML frontmatter (`---\n...\n---`) from Hugging Face README
/// model cards so raw metadata never pollutes the readable Model Card view.
String stripModelCardFrontmatter(String raw) {
  final trimmed = raw.trimLeft();
  if (!trimmed.startsWith('---')) return raw;
  final match = RegExp(
    r'^---\r?\n[\s\S]*?\r?\n---\r?\n?',
  ).firstMatch(trimmed);
  if (match == null) return raw;
  return trimmed.substring(match.end).trimLeft();
}

/// Unified Model Store for every on-device model type (GGUF, LiteRT-LM,
/// Cactus, Image Studio SD, Speech/Neural TTS, Translator packs, Embeddings)
/// with search, format filters, direct local import, load/offload, and
/// confirmation-protected delete.
class ModelStoreScreen extends ConsumerStatefulWidget {
  final String initialQuery;
  final String? initialCategory;

  const ModelStoreScreen({
    super.key,
    this.initialQuery = '',
    this.initialCategory,
  });

  @override
  ConsumerState<ModelStoreScreen> createState() => _ModelStoreScreenState();
}

class _ModelStoreScreenState extends ConsumerState<ModelStoreScreen> {
  final _search = TextEditingController();
  Timer? _hfDebounce;
  _StoreCategory _category = _StoreCategory.all;
  bool _showSearch = false;

  List<LocalImageModel> _installedImageModels = const [];
  List<LocalNeuralTtsModel> _installedTtsModels = const [];
  Set<String> _installedTranslatorPacks = const {};

  static _StoreCategory _parseInitialCategory(String? raw) =>
      switch (raw?.toLowerCase()) {
        'litert' || 'litert-lm' || 'litertlm' => _StoreCategory.liteRtLm,
        'gguf' => _StoreCategory.gguf,
        'image' || 'sd' => _StoreCategory.image,
        'speech' || 'tts' => _StoreCategory.speech,
        'translator' || 'translate' => _StoreCategory.translator,
        'embeddings' => _StoreCategory.embeddings,
        'installed' => _StoreCategory.installed,
        'chat' => _StoreCategory.chat,
        _ => _StoreCategory.all,
      };

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery;
    _showSearch = widget.initialQuery.trim().isNotEmpty;
    _category = _parseInitialCategory(widget.initialCategory);
    _refreshAuxiliaryInstalled();
    if (_category != _StoreCategory.all) {
      Future.microtask(() {
        if (mounted) _selectCategory(_category);
      });
    } else if (widget.initialQuery.trim().isNotEmpty) {
      Future.microtask(
        () => ref
            .read(modelBrowserProvider.notifier)
            .searchModels(widget.initialQuery.trim()),
      );
    }
  }

  @override
  void dispose() {
    _hfDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _refreshAuxiliaryInstalled() async {
    try {
      final results = await Future.wait<Object?>([
        ref.read(imageStudioServiceProvider).listImageModels(),
        ref.read(neuralTtsServiceProvider).listModels(),
        ref.read(offlineTranslatorServiceProvider).listDownloadedLanguages(),
      ]);
      if (!mounted) return;
      setState(() {
        _installedImageModels = results[0] as List<LocalImageModel>;
        _installedTtsModels = results[1] as List<LocalNeuralTtsModel>;
        _installedTranslatorPacks = results[2] as Set<String>;
      });
    } catch (_) {}
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _hfDebounce?.cancel();
    _hfDebounce = Timer(const Duration(milliseconds: 420), () {
      if (mounted) {
        ref.read(modelBrowserProvider.notifier).searchModels(value.trim());
      }
    });
  }

  void _selectCategory(_StoreCategory next) {
    setState(() => _category = next);
    final browser = ref.read(modelBrowserProvider.notifier);
    switch (next) {
      case _StoreCategory.all:
      case _StoreCategory.chat:
      case _StoreCategory.embeddings:
        browser.setFormatFilter(HfFormatFilter.all);
      case _StoreCategory.liteRtLm:
        browser.setFormatFilter(HfFormatFilter.liteRtLm);
      case _StoreCategory.gguf:
        browser.setFormatFilter(HfFormatFilter.gguf);
      case _StoreCategory.image:
        browser.setFormatFilter(HfFormatFilter.image);
      case _StoreCategory.speech:
        browser.setFormatFilter(HfFormatFilter.tts);
      case _StoreCategory.translator:
        browser.setFormatFilter(HfFormatFilter.translation);
      case _StoreCategory.installed:
        _refreshAuxiliaryInstalled();
    }
  }

  Future<void> _importLocalFileDirectly() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any);
      if (result == null || result.files.isEmpty || !mounted) return;
      final picked = result.files.first;
      final lower = picked.name.toLowerCase();

      if (lower.endsWith('.safetensors')) {
        final path = picked.path;
        if (path == null) return;
        await ref.read(imageStudioServiceProvider).importImageModel(path);
        await _refreshAuxiliaryInstalled();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported ${picked.name} into Image Studio.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final importedFile =
          await ModelStorageService.instance.importExternalGGUF(result);
      if (importedFile == null || !mounted) return;
      ref
          .read(modelManagerProvider.notifier)
          .addCustomImport(importedFile.path, picked.name);
      ref.invalidate(installedStoreModelIdsProvider);
      ref.invalidate(unifiedModelsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported ${picked.name}.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmAndDeleteModel(String modelId, String name) async {
    final confirmed = await showAppConfirm(
      context: context,
      title: 'Delete $name?',
      message: 'Removes the model files from device storage.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;
    await ref.read(modelManagerProvider.notifier).purgeModel(modelId);
    ref.invalidate(installedStoreModelIdsProvider);
    ref.invalidate(unifiedModelsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$name deleted.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmAndDeleteAll() async {
    final confirmed = await showAppConfirm(
      context: context,
      title: 'Delete all models?',
      message: 'Removes every downloaded local model from device storage.',
      confirmLabel: 'Delete all',
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;
    await ref.read(modelManagerProvider.notifier).purgeAllModels();
    for (final img in _installedImageModels) {
      try {
        await File(img.filePath).delete();
      } catch (_) {}
    }
    for (final tts in _installedTtsModels) {
      try {
        await File(tts.modelPath).delete();
      } catch (_) {}
    }
    ref.invalidate(installedStoreModelIdsProvider);
    ref.invalidate(unifiedModelsProvider);
    await _refreshAuxiliaryInstalled();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('All local models deleted.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showStoreOptionsSheet() {
    HapticFeedback.selectionClick();
    final hfState = ref.read(modelBrowserProvider);
    final managerState = ref.read(modelManagerProvider);
    var selectedSort = hfState.sort;
    var selectedFormat = hfState.formatFilter;

    showGlassSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final theme = Theme.of(ctx);
          final colors = theme.colorScheme;
          return LiquidGlassSheetBody(
            title: 'Store Options',
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'FORMAT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              PocketGlassSegmentedControl<HfFormatFilter>(
                selected: selectedFormat,
                height: 42,
                options: const [
                  PocketSegmentOption(value: HfFormatFilter.all, label: 'All'),
                  PocketSegmentOption(
                      value: HfFormatFilter.gguf, label: 'GGUF'),
                  PocketSegmentOption(
                      value: HfFormatFilter.liteRtLm, label: 'LiteRT'),
                  PocketSegmentOption(value: HfFormatFilter.image, label: 'SD'),
                  PocketSegmentOption(value: HfFormatFilter.tts, label: 'TTS'),
                ],
                onChanged: (next) {
                  HapticFeedback.selectionClick();
                  setSheetState(() => selectedFormat = next);
                  ref.read(modelBrowserProvider.notifier).setFormatFilter(next);
                  setState(() {
                    _category = switch (next) {
                      HfFormatFilter.all => _StoreCategory.all,
                      HfFormatFilter.gguf => _StoreCategory.gguf,
                      HfFormatFilter.liteRtLm => _StoreCategory.liteRtLm,
                      HfFormatFilter.image => _StoreCategory.image,
                      HfFormatFilter.tts => _StoreCategory.speech,
                      HfFormatFilter.translation => _StoreCategory.translator,
                    };
                  });
                },
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'SORT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              PocketGlassSegmentedControl<String>(
                selected: selectedSort,
                height: 42,
                options: const [
                  PocketSegmentOption(value: 'downloads', label: 'Popular'),
                  PocketSegmentOption(value: 'likes', label: 'Likes'),
                  PocketSegmentOption(value: 'lastModified', label: 'Recent'),
                ],
                onChanged: (next) {
                  HapticFeedback.selectionClick();
                  setSheetState(() => selectedSort = next);
                  ref.read(modelBrowserProvider.notifier).setSort(next);
                },
              ),
              const SizedBox(height: 16),
              LiquidGlassSheetTile(
                title: 'Import Local Model',
                icon: LucideIcons.folderPlus,
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _importLocalFileDirectly();
                },
              ),
              if (managerState.activeLoadedId != null)
                LiquidGlassSheetTile(
                  title: 'Unload Active Model',
                  icon: LucideIcons.powerOff,
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    ref.read(modelManagerProvider.notifier).unloadActiveModel();
                  },
                ),
              LiquidGlassSheetTile(
                title: 'Manage Local Files',
                icon: LucideIcons.hardDrive,
                onTap: () {
                  Navigator.pop(sheetCtx);
                  context.push('/settings/local-models');
                },
              ),
              LiquidGlassSheetTile(
                title: 'Delete All Models',
                icon: LucideIcons.trash2,
                iconTone: GlassIconTone.destructive,
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _confirmAndDeleteAll();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  static String _formatCompactCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final catalogAsync = ref.watch(modelStoreCatalogProvider);
    final hfState = ref.watch(modelBrowserProvider);
    final installedIds =
        ref.watch(installedStoreModelIdsProvider).asData?.value ?? <String>{};
    final managerState = ref.watch(modelManagerProvider);
    final localDownloadedCount = managerState.models.values
        .where((m) => m.status == DownloadStatus.downloaded)
        .length;
    final totalInstalledCount = {
          ...installedIds,
          ...managerState.models.values
              .where((m) => m.status == DownloadStatus.downloaded)
              .map((m) => m.id),
        }.length +
        _installedImageModels.length +
        _installedTtsModels.length +
        _installedTranslatorPacks.length;
    final taskService = ref.watch(backgroundTaskServiceProvider);

    final pageBg = isDark ? colors.surface : colors.surfaceContainerLow;
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      backgroundColor: pageBg,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Model Store',
        onBack: () {
          final r = GoRouter.maybeOf(context);
          if (r != null && r.canPop()) {
            r.pop();
          } else {
            Navigator.of(context).maybePop();
          }
        },
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch && _search.text.isNotEmpty) {
                  _search.clear();
                  _onQueryChanged('');
                }
              });
            },
            icon: Icon(
              _showSearch ? LucideIcons.x : LucideIcons.search,
              size: 19,
            ),
            tooltip: 'Search models',
          ),
          IconButton(
            onPressed: _showStoreOptionsSheet,
            icon: const Icon(LucideIcons.slidersHorizontal, size: 19),
            tooltip: 'Options',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Column(
            children: [
              if (_showSearch)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _search,
                    autofocus: true,
                    onChanged: _onQueryChanged,
                    decoration: InputDecoration(
                      hintText: 'Search GGUF, LiteRT-LM, Gemma, Qwen, SD, TTS…',
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _search.clear();
                                _onQueryChanged('');
                              },
                              icon: const Icon(LucideIcons.x, size: 16),
                            ),
                      filled: true,
                      fillColor: isDark
                          ? colors.surfaceContainerHigh
                          : colors.surfaceContainerLowest,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

              // Unified Category & Format Pills
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: Row(
                  children: [
                    _StoreFilterPill(
                      label: 'All',
                      selected: _category == _StoreCategory.all,
                      onTap: () => _selectCategory(_StoreCategory.all),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label:
                          'Installed (${totalInstalledCount > 0 ? totalInstalledCount : localDownloadedCount})',
                      selected: _category == _StoreCategory.installed,
                      onTap: () => _selectCategory(_StoreCategory.installed),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'LiteRT-LM',
                      selected: _category == _StoreCategory.liteRtLm,
                      onTap: () => _selectCategory(_StoreCategory.liteRtLm),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'GGUF',
                      selected: _category == _StoreCategory.gguf,
                      onTap: () => _selectCategory(_StoreCategory.gguf),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'Chat & Vision',
                      selected: _category == _StoreCategory.chat,
                      onTap: () => _selectCategory(_StoreCategory.chat),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'Speech & TTS',
                      selected: _category == _StoreCategory.speech,
                      onTap: () => _selectCategory(_StoreCategory.speech),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'Translator',
                      selected: _category == _StoreCategory.translator,
                      onTap: () => _selectCategory(_StoreCategory.translator),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'Image',
                      selected: _category == _StoreCategory.image,
                      onTap: () => _selectCategory(_StoreCategory.image),
                    ),
                    const SizedBox(width: 8),
                    _StoreFilterPill(
                      label: 'Embeddings',
                      selected: _category == _StoreCategory.embeddings,
                      onTap: () => _selectCategory(_StoreCategory.embeddings),
                    ),
                  ],
                ),
              ),

              // Active Download Progress Strip
              ValueListenableBuilder<List<BackgroundTask>>(
                valueListenable: taskService.tasks,
                builder: (context, tasks, _) {
                  final downloads = tasks
                      .where(
                        (t) =>
                            t.type == BackgroundTaskType.modelDownload &&
                            t.state == BackgroundTaskState.running,
                      )
                      .toList(growable: false);
                  if (downloads.isEmpty) return const SizedBox.shrink();
                  return Column(
                    children: downloads
                        .take(2)
                        .map(_ActiveDownloadBanner.new)
                        .toList(),
                  );
                },
              ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(modelStoreCatalogProvider);
                    ref.invalidate(installedStoreModelIdsProvider);
                    await Future.wait([
                      ref.read(modelStoreCatalogProvider.future),
                      ref
                          .read(modelBrowserProvider.notifier)
                          .searchModels(_search.text.trim()),
                      ref.read(modelManagerProvider.notifier).scanLocalModels(),
                      _refreshAuxiliaryInstalled(),
                    ]);
                  },
                  child: _category == _StoreCategory.installed
                      ? _buildInstalledUnifiedBody(
                          context: context,
                          installedIds: installedIds,
                          catalogModels: catalogAsync.asData?.value ?? const [],
                        )
                      : _buildUnifiedCatalogBody(
                          context: context,
                          catalogAsync: catalogAsync,
                          hfState: hfState,
                          installed: installedIds,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Unified Installed view showing EVERY downloaded model across all
  /// categories (Chat/GGUF/LiteRT-LM/Cactus, Image Studio SD, Neural TTS,
  /// Offline Translator packs) with Load, Offload, Use, and Delete confirmation.
  Widget _buildInstalledUnifiedBody({
    required BuildContext context,
    required Set<String> installedIds,
    required List<ModelStoreModel> catalogModels,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = _search.text.trim().toLowerCase();
    final managerState = ref.watch(modelManagerProvider);
    final localModels = managerState.models.values
        .where((m) => m.status == DownloadStatus.downloaded)
        .where((m) =>
            query.isEmpty ||
            m.name.toLowerCase().contains(query) ||
            m.id.toLowerCase().contains(query))
        .toList();

    final seenIds = localModels.map((m) => m.id).toSet();
    final storeOnlyModels = catalogModels
        .where((m) => installedIds.contains(m.id) && !seenIds.contains(m.id))
        .where((m) =>
            query.isEmpty ||
            m.name.toLowerCase().contains(query) ||
            m.id.toLowerCase().contains(query))
        .toList();

    final filteredImages = _installedImageModels
        .where((m) => query.isEmpty || m.name.toLowerCase().contains(query))
        .toList();
    final filteredTts = _installedTtsModels
        .where((m) => query.isEmpty || m.name.toLowerCase().contains(query))
        .toList();
    final filteredPacks = _installedTranslatorPacks
        .where((code) =>
            query.isEmpty ||
            OfflineTranslatorService.displayNameFor(code)
                .toLowerCase()
                .contains(query))
        .toList()
      ..sort();

    final isEmpty = localModels.isEmpty &&
        storeOnlyModels.isEmpty &&
        filteredImages.isEmpty &&
        filteredTts.isEmpty &&
        filteredPacks.isEmpty;

    if (isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 72),
          M3EmptyState(
            icon: LucideIcons.packageOpen,
            title: 'No installed models',
            description:
                'Download a model from the store or import one from ⋮.',
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        if (localModels.isNotEmpty || storeOnlyModels.isNotEmpty) ...[
          const M3SectionHeader(title: 'Chat & On-Device Models'),
          for (final local in localModels)
            _buildInstalledLocalRow(
                context, theme, colors, local, managerState),
          for (final storeModel in storeOnlyModels)
            _buildInstalledStoreRow(
              context,
              theme,
              colors,
              storeModel,
              managerState,
            ),
        ],
        if (filteredImages.isNotEmpty) ...[
          const M3SectionHeader(title: 'Image Models'),
          for (final img in filteredImages)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassPanel(
                radius: 22,
                child: ListTile(
                  leading: const LiquidGlassIconBadge(
                    icon: LucideIcons.imagePlus,
                    size: 36,
                  ),
                  title: Text(
                    img.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${img.sizeGb.toStringAsFixed(2)} GB · SD'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => context.push('/image-studio'),
                        child: const Text('Open'),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: Icon(LucideIcons.trash2,
                            size: 18, color: colors.error),
                        onPressed: () async {
                          final ok = await showAppConfirm(
                            context: context,
                            title: 'Delete ${img.name}?',
                            message: 'Removes this image model from storage.',
                            confirmLabel: 'Delete',
                            destructive: true,
                          );
                          if (!ok || !mounted) return;
                          await File(img.filePath).delete();
                          await _refreshAuxiliaryInstalled();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        if (filteredTts.isNotEmpty) ...[
          const M3SectionHeader(title: 'Neural Voices (TTS)'),
          for (final tts in filteredTts)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassPanel(
                radius: 22,
                child: ListTile(
                  leading: const LiquidGlassIconBadge(
                    icon: LucideIcons.volume2,
                    size: 36,
                  ),
                  title: Text(
                    tts.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(tts.adapter.name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () async {
                          await ref
                              .read(neuralTtsServiceProvider)
                              .setSelectedModel(tts.id);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${tts.name} set as active voice.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: const Text('Use'),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: Icon(LucideIcons.trash2,
                            size: 18, color: colors.error),
                        onPressed: () async {
                          final ok = await showAppConfirm(
                            context: context,
                            title: 'Delete ${tts.name}?',
                            message: 'Removes this voice model from storage.',
                            confirmLabel: 'Delete',
                            destructive: true,
                          );
                          if (!ok || !mounted) return;
                          await File(tts.modelPath).delete();
                          await _refreshAuxiliaryInstalled();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        if (filteredPacks.isNotEmpty) ...[
          const M3SectionHeader(title: 'Offline Translator Packs'),
          for (final code in filteredPacks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassPanel(
                radius: 22,
                child: ListTile(
                  leading: const LiquidGlassIconBadge(
                    icon: LucideIcons.languages,
                    size: 36,
                  ),
                  title: Text(
                    OfflineTranslatorService.displayNameFor(code),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => context.push('/translator'),
                        child: const Text('Open'),
                      ),
                      IconButton(
                        tooltip: 'Delete pack',
                        icon: Icon(LucideIcons.trash2,
                            size: 18, color: colors.error),
                        onPressed: () async {
                          final name =
                              OfflineTranslatorService.displayNameFor(code);
                          final ok = await showAppConfirm(
                            context: context,
                            title: 'Delete $name pack?',
                            message: 'You can re-download it later.',
                            confirmLabel: 'Delete',
                            destructive: true,
                          );
                          if (!ok || !mounted) return;
                          await ref
                              .read(offlineTranslatorServiceProvider)
                              .deleteLanguagePack(code);
                          await _refreshAuxiliaryInstalled();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildInstalledLocalRow(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
    LocalModel local,
    ModelManagerState managerState,
  ) {
    final isLoaded = managerState.activeLoadedId == local.id;
    final lowerPath = local.localPath?.toLowerCase() ?? '';
    final format = lowerPath.endsWith('.litertlm')
        ? 'LiteRT-LM'
        : (lowerPath.endsWith('.gguf') ? 'GGUF' : 'Cactus');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CompanyLogoBadge(
                    modelName: local.name,
                    modelId: local.id,
                    source: local.provider ?? format,
                    size: 40,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          local.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${local.formattedSize} · $format${isLoaded ? ' · Loaded' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete model',
                    icon:
                        Icon(LucideIcons.trash2, size: 18, color: colors.error),
                    onPressed: () =>
                        _confirmAndDeleteModel(local.id, local.name),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: LiquidGlassPrimaryButton(
                      height: 40,
                      secondary: true,
                      label: isLoaded ? 'Offload' : 'Load',
                      icon: isLoaded ? LucideIcons.powerOff : LucideIcons.zap,
                      onPressed: () async {
                        final notifier =
                            ref.read(modelManagerProvider.notifier);
                        if (isLoaded) {
                          notifier.unloadActiveModel();
                        } else {
                          await notifier.loadModelToRAM(local.id);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LiquidGlassPrimaryButton(
                      height: 40,
                      label: 'Use in Chat',
                      icon: LucideIcons.messageSquare,
                      onPressed: () {
                        ref.invalidate(unifiedModelsProvider);
                        ref.read(chatProvider.notifier).setModel(local.id);
                        context.go('/chat');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstalledStoreRow(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
    ModelStoreModel model,
    ModelManagerState managerState,
  ) {
    final isLoaded = managerState.activeLoadedId == model.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CompanyLogoBadge(
                    modelName: model.name,
                    modelId: model.id,
                    source: model.source,
                    size: 40,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          model.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${model.sizeMb} MB · ${model.isGguf ? 'GGUF' : 'Cactus'}${isLoaded ? ' · Loaded' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete model',
                    icon:
                        Icon(LucideIcons.trash2, size: 18, color: colors.error),
                    onPressed: () =>
                        _confirmAndDeleteModel(model.id, model.name),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: LiquidGlassPrimaryButton(
                      height: 40,
                      secondary: true,
                      label: isLoaded ? 'Offload' : 'Load',
                      icon: isLoaded ? LucideIcons.powerOff : LucideIcons.zap,
                      onPressed: () async {
                        final notifier =
                            ref.read(modelManagerProvider.notifier);
                        if (isLoaded) {
                          notifier.unloadActiveModel();
                        } else {
                          await notifier.scanLocalModels();
                          await notifier.loadModelToRAM(model.id);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LiquidGlassPrimaryButton(
                      height: 40,
                      label: 'Use in Chat',
                      icon: LucideIcons.messageSquare,
                      onPressed: () {
                        ref.invalidate(unifiedModelsProvider);
                        ref.read(chatProvider.notifier).setModel(model.id);
                        context.go('/chat');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnifiedCatalogBody({
    required BuildContext context,
    required AsyncValue<List<ModelStoreModel>> catalogAsync,
    required ModelBrowserState hfState,
    required Set<String> installed,
  }) {
    final query = _search.text.trim().toLowerCase();
    final catalogModels =
        catalogAsync.asData?.value ?? const <ModelStoreModel>[];

    final filteredCatalog = catalogModels.where((m) {
      final matchesQuery = query.isEmpty ||
          m.name.toLowerCase().contains(query) ||
          m.id.toLowerCase().contains(query) ||
          m.source.toLowerCase().contains(query) ||
          m.capabilities.any((c) => c.toLowerCase().contains(query));
      if (!matchesQuery) return false;

      switch (_category) {
        case _StoreCategory.all:
          return true;
        case _StoreCategory.chat:
          return m.runtime == ModelStoreRuntime.onDevice && !m.isEmbedding;
        case _StoreCategory.gguf:
          return m.isGguf;
        case _StoreCategory.liteRtLm:
          return m.archiveFilename.toLowerCase().endsWith('.litertlm');
        case _StoreCategory.embeddings:
          return m.isEmbedding;
        case _StoreCategory.speech:
          return m.isSpeech;
        case _StoreCategory.translator:
        case _StoreCategory.image:
          return false;
        case _StoreCategory.installed:
          return installed.contains(m.id);
      }
    }).toList(growable: false);

    final catalogRepoNames =
        catalogModels.map((m) => m.name.toLowerCase()).toSet();

    final filteredHf = hfState.models.where((hf) {
      if (_category == _StoreCategory.all &&
          catalogRepoNames.contains(hf.name.toLowerCase())) {
        return false;
      }
      if (_category == _StoreCategory.embeddings) {
        return hf.name.toLowerCase().contains('embed') ||
            hf.tags.any((t) => t.toLowerCase().contains('embed'));
      }
      if (_category == _StoreCategory.chat) {
        return !hf.name.toLowerCase().contains('embed') &&
            !hf.isImageGen &&
            !hf.isSpeechOrTts;
      }
      return true;
    }).toList(growable: false);

    final items = <_UnifiedStoreEntry>[
      for (final m in filteredCatalog) _UnifiedStoreEntry.catalog(m),
      for (final hf in filteredHf) _UnifiedStoreEntry.hf(hf),
    ];

    final isInitialLoading =
        items.isEmpty && (catalogAsync.isLoading || hfState.isLoading);

    if (isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 64),
          M3EmptyState(
            icon: LucideIcons.packageSearch,
            title: 'No models found',
            description: hfState.error != null
                ? 'Could not reach Hugging Face Hub. Check Strict Offline Mode or your connection.'
                : 'Try another filter or search term.',
          ),
        ],
      );
    }

    final leftItems = <_UnifiedStoreEntry>[];
    final rightItems = <_UnifiedStoreEntry>[];
    for (var i = 0; i < items.length; i++) {
      if (i.isEven) {
        leftItems.add(items[i]);
      } else {
        rightItems.add(items[i]);
      }
    }

    Widget buildCard(_UnifiedStoreEntry entry) {
      final isInstalled =
          entry.catalog != null && installed.contains(entry.catalog!.id);
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _StoreProductTile(
          entry: entry,
          installed: isInstalled,
          onInstalledChanged: () async {
            ref.invalidate(installedStoreModelIdsProvider);
            await ref.read(modelManagerProvider.notifier).scanLocalModels();
            ref.invalidate(unifiedModelsProvider);
            await _refreshAuxiliaryInstalled();
          },
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        if (_category == _StoreCategory.translator)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassPanel(
              radius: 22,
              child: ListTile(
                leading: const LiquidGlassIconBadge(
                  icon: LucideIcons.languages,
                  size: 36,
                ),
                title: const Text(
                  'ML Kit Offline Packs (59 Languages)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: const Icon(LucideIcons.chevronRight, size: 18),
                onTap: () => context.push('/translator'),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: leftItems.map(buildCard).toList(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  children: rightItems.map(buildCard).toList(),
                ),
              ),
            ),
          ],
        ),
        if (hfState.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _UnifiedStoreEntry {
  const _UnifiedStoreEntry.catalog(this.catalog) : hf = null;
  const _UnifiedStoreEntry.hf(this.hf) : catalog = null;

  final ModelStoreModel? catalog;
  final HFModel? hf;

  String get displayName => catalog?.name ?? hf!.name;
  String get id => catalog?.id ?? hf!.id;
  String get source => catalog?.source ?? hf!.author;
}

class _StoreFilterPill extends StatelessWidget {
  const _StoreFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bg = selected
        ? colors.onSurface
        : (isDark
            ? colors.surfaceContainerHigh
            : colors.surfaceContainerLowest);
    final fg = selected ? colors.surface : colors.onSurfaceVariant;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreProductTile extends StatelessWidget {
  const _StoreProductTile({
    required this.entry,
    required this.installed,
    required this.onInstalledChanged,
  });

  final _UnifiedStoreEntry entry;
  final bool installed;
  final VoidCallback onInstalledChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final cardColor =
        isDark ? colors.surfaceContainerLow : colors.surfaceContainerLowest;

    final company = CompanyLogoBadge.companyName(
      entry.displayName,
      entry.id,
      entry.source,
    );

    final String primaryMetric;
    final String footerText;
    final String badgeText;
    if (entry.catalog != null) {
      final m = entry.catalog!;
      primaryMetric = m.sizeMb >= 1024
          ? '${(m.sizeMb / 1024).toStringAsFixed(1)} GB'
          : '${m.sizeMb} MB';
      badgeText = m.isGguf ? 'GGUF' : 'Cactus';
      footerText =
          '$company · Q${m.quantizationBits} · ${m.capabilities.firstOrNull ?? 'Local'}';
    } else {
      final hf = entry.hf!;
      primaryMetric =
          '${_ModelStoreScreenState._formatCompactCount(hf.downloads)} ↓';
      badgeText = hf.formatBadge;
      footerText = '${hf.author.isNotEmpty ? hf.author : company} · $badgeText';
    }

    return OpenContainer<void>(
      transitionType: ContainerTransitionType.fadeThrough,
      transitionDuration: const Duration(milliseconds: 360),
      closedElevation: 0,
      openElevation: 0,
      closedColor: cardColor,
      openColor: colors.surface,
      middleColor: colors.surface,
      closedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      openBuilder: (context, _) => _ModelProductDetailPage(
        entry: entry,
        initialInstalled: installed,
        onInstalledChanged: onInstalledChanged,
      ),
      closedBuilder: (context, openContainer) => InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          openContainer();
        },
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (installed)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colors.onSurface,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Center(
                child: CompanyLogoBadge(
                  modelName: entry.displayName,
                  modelId: entry.id,
                  source: entry.source,
                  size: 62,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                primaryMetric,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.displayName,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.28,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                footerText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontSize: 11.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelProductDetailPage extends ConsumerStatefulWidget {
  const _ModelProductDetailPage({
    required this.entry,
    required this.initialInstalled,
    required this.onInstalledChanged,
  });

  final _UnifiedStoreEntry entry;
  final bool initialInstalled;
  final VoidCallback onInstalledChanged;

  @override
  ConsumerState<_ModelProductDetailPage> createState() =>
      _ModelProductDetailPageState();
}

class _ModelProductDetailPageState
    extends ConsumerState<_ModelProductDetailPage> {
  bool _startingDownload = false;
  double? _downloadProgress;
  String? _downloadLabel;
  CancelToken? _cancelToken;
  String? _managedTaskId;
  int _selectedHfFileIndex = 0;
  Map<String, String> _installedImagePaths = const {};
  Map<String, LocalNeuralTtsModel> _installedTtsByFilename = const {};

  @override
  void initState() {
    super.initState();
    _refreshAuxFiles();
  }

  Future<void> _refreshAuxFiles() async {
    try {
      final results = await Future.wait<Object?>([
        ref.read(imageStudioServiceProvider).listImageModels(),
        ref.read(neuralTtsServiceProvider).listModels(),
      ]);
      if (!mounted) return;
      final imgs = results[0] as List<LocalImageModel>;
      final tts = results[1] as List<LocalNeuralTtsModel>;
      setState(() {
        _installedImagePaths = {
          for (final m in imgs)
            p.basename(m.filePath).toLowerCase(): m.filePath,
        };
        _installedTtsByFilename = {
          for (final m in tts) p.basename(m.modelPath).toLowerCase(): m,
        };
      });
    } catch (_) {}
  }

  Future<bool> _guardDeviceFit({
    required String modelName,
    required int sizeBytes,
    String? modelId,
    String? filePath,
    required bool forDownload,
  }) async {
    if (sizeBytes <= 0) return true;
    try {
      final profile = await ref
          .read(deviceSpecServiceProvider)
          .getHardwareProfile(refresh: true);
      final installed = await ref
          .read(inferenceServiceFactoryProvider)
          .localRouter()
          .listModels();
      final assessment = const DeviceModelFitService().evaluate(
        profile: profile,
        modelName: modelName,
        modelId: modelId,
        filePath: filePath,
        modelBytes: sizeBytes,
        contextSize: ref.read(chatProvider).activeContextLength,
        installedModels: installed,
      );
      if (!assessment.shouldWarnOrBlock) return true;
      if (!mounted) return false;
      final action = await showModelFitDialog(
        context: context,
        assessment: assessment,
        allowProceedAnyway: !assessment.isIncompatibleFormat,
        proceedLabel: forDownload ? 'Download Anyway' : 'Continue Anyway',
      );
      if (!mounted) return false;
      switch (action) {
        case ModelFitProceedAnyway():
          return true;
        case ModelFitPickSuggestion(:final suggestion):
          if (suggestion.isInstalled) {
            ref.read(chatProvider.notifier).setModel(suggestion.id);
            Navigator.of(context).pop();
            context.go('/chat');
          } else {
            Navigator.of(context).pop();
          }
          return false;
        case ModelFitOpenStore():
          Navigator.of(context).pop();
          return false;
        case ModelFitCancelled():
          return false;
      }
    } catch (_) {
      return true;
    }
  }

  Future<void> _downloadCatalogModel(ModelStoreModel model) async {
    final sizeBytes = model.sizeBytes ?? model.sizeMb * 1024 * 1024;
    final allowed = await _guardDeviceFit(
      modelName: model.name,
      modelId: model.id,
      filePath: model.archiveFilename,
      sizeBytes: sizeBytes,
      forDownload: true,
    );
    if (!allowed || !mounted) return;
    final cancelToken = CancelToken();
    setState(() {
      _startingDownload = true;
      _downloadProgress = null;
      _downloadLabel = 'Starting download…';
      _cancelToken = cancelToken;
      _managedTaskId = null;
    });
    try {
      final downloads = ref.read(modelDownloadServiceProvider);
      if (model.isGguf) {
        await downloads.downloadGgufModel(
          model,
          trigger: 'model_store_gguf',
          cancelToken: cancelToken,
          onProgress: (p) {
            if (!mounted) return;
            final mbDone =
                (p.downloadedBytes / (1024 * 1024)).toStringAsFixed(0);
            final mbTotal = p.totalBytes > 0
                ? (p.totalBytes / (1024 * 1024)).toStringAsFixed(0)
                : '${model.sizeMb}';
            setState(() {
              _downloadProgress = p.progress.clamp(0.0, 1.0);
              _downloadLabel =
                  'Downloading ${(p.progress * 100).round()}% · $mbDone/$mbTotal MB';
            });
          },
        );
      } else {
        await downloads.downloadManagedBundle(
          modelId: model.id,
          modelName: model.name,
          url: model.downloadUrl,
          archiveFilename: model.archiveFilename,
          catalogSizeMb: model.sizeMb,
          onTaskCreated: (taskId) {
            if (mounted) setState(() => _managedTaskId = taskId);
          },
          onProgress: (p, phase) {
            if (!mounted) return;
            final mbDone =
                (p.downloadedBytes / (1024 * 1024)).toStringAsFixed(0);
            setState(() {
              _downloadProgress = p.progress.clamp(0.0, 1.0);
              _downloadLabel =
                  '$phase · ${(p.progress * 100).round()}% ($mbDone MB)';
            });
          },
        );
      }
      widget.onInstalledChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${model.name} installed.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final cancelled = error is DioException && CancelToken.isCancel(error);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cancelled ? 'Download cancelled.' : 'Download stopped: $error',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _startingDownload = false;
          _downloadProgress = null;
          _downloadLabel = null;
          _cancelToken = null;
          _managedTaskId = null;
        });
      }
    }
  }

  Future<void> _downloadHfFile(HFModel repo, HFModelFile file) async {
    final isAuxTts = repo.isSpeechOrTts;
    if (!isAuxTts) {
      final allowed = await _guardDeviceFit(
        modelName: '${repo.name} (${file.type})',
        modelId: repo.id,
        filePath: file.filename,
        sizeBytes: file.sizeBytes,
        forDownload: true,
      );
      if (!allowed || !mounted) return;
    }
    final service = ref.read(modelDownloadServiceProvider);
    final token = await ref.read(huggingFaceServiceProvider).getToken();
    if (!mounted) return;
    final cancelToken = CancelToken();
    setState(() {
      _startingDownload = true;
      _downloadProgress = null;
      _downloadLabel = 'Starting ${file.type} download…';
      _cancelToken = cancelToken;
    });
    try {
      Directory? targetDirOverride;
      if (repo.isImageGen ||
          file.filename.toLowerCase().endsWith('.safetensors')) {
        targetDirOverride = await ref
            .read(imageStudioServiceProvider)
            .getImageModelsDirectory();
      } else if (repo.isSpeechOrTts) {
        targetDirOverride =
            await ref.read(neuralTtsServiceProvider).getTtsModelsDirectory();
      }

      final path = await service.downloadGguf(
        modelName: '${repo.name} (${file.type})',
        url: file.url,
        expectedFilename: file.filename,
        expectedSizeBytes: file.sizeBytes,
        expectedSha256: file.sha256,
        headers: token?.isNotEmpty == true
            ? {'Authorization': 'Bearer $token'}
            : null,
        cancelToken: cancelToken,
        trigger: 'model_store_hf_download',
        targetDirectoryOverride: targetDirOverride,
        onProgress: (p) {
          if (!mounted) return;
          final mbDone = (p.downloadedBytes / (1024 * 1024)).toStringAsFixed(0);
          final mbTotal = p.totalBytes > 0
              ? (p.totalBytes / (1024 * 1024)).toStringAsFixed(0)
              : '?';
          setState(() {
            _downloadProgress = p.progress.clamp(0.0, 1.0);
            _downloadLabel =
                'Downloading ${(p.progress * 100).round()}% · $mbDone/$mbTotal MB';
          });
        },
      );
      if (targetDirOverride == null) {
        final id = p.basename(p.dirname(path));
        final isLiteRt = file.filename.toLowerCase().endsWith('.litertlm');
        final manifest = ModelManifest(
          id: id,
          displayName: file.filename.split('/').last,
          source: 'huggingface:${repo.id}',
          provider: repo.author,
          quantization: file.type == 'Unknown' ? null : file.type,
          fileSizeBytes: file.sizeBytes,
          license: repo.license ?? 'See Hugging Face repository',
          licenseUrl: repo.licenseUrl,
          backendCompatibility: isLiteRt
              ? const ['LiteRT-LM (.litertlm)']
              : const ['llama.cpp (GGUF)'],
          minimumBackendVersion: '0.21.0',
          sha256: file.sha256,
          status: ModelSupportStatus.installedUntested,
          lastVerified: DateTime.now().toUtc(),
        );
        ref
            .read(modelManagerProvider.notifier)
            .addCustomImport(path, file.filename, manifest: manifest);
      }
      widget.onInstalledChanged();
      await _refreshAuxFiles();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${file.filename.split('/').last} installed.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final cancelled = error is DioException && CancelToken.isCancel(error);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cancelled ? 'Download cancelled.' : 'Download stopped: $error',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _startingDownload = false;
          _downloadProgress = null;
          _downloadLabel = null;
          _cancelToken = null;
        });
      }
    }
  }

  Future<void> _confirmAndDeleteInstalled(
    String modelId,
    String displayName,
  ) async {
    final confirmed = await showAppConfirm(
      context: context,
      title: 'Delete $displayName?',
      message: 'Removes this model from device storage.',
      confirmLabel: 'Delete',
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;
    await ref.read(modelManagerProvider.notifier).purgeModel(modelId);
    widget.onInstalledChanged();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$displayName deleted.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _cancelCurrentDownload() {
    HapticFeedback.selectionClick();
    _cancelToken?.cancel('User cancelled model download');
    final id = _managedTaskId;
    if (id != null) {
      ref.read(modelDownloadServiceProvider).cancelManagedDownload(id);
    }
  }

  Widget _buildInstalledActionBar({
    required BuildContext context,
    required String modelId,
    required String displayName,
  }) {
    final colors = Theme.of(context).colorScheme;
    final isLoaded = ref.watch(modelManagerProvider).activeLoadedId == modelId;
    return Row(
      children: [
        Expanded(
          child: LiquidGlassPrimaryButton(
            label: 'Use in Chat',
            icon: LucideIcons.messageSquare,
            onPressed: () async {
              final nav = Navigator.of(context);
              final router = GoRouter.of(context);
              final manager = ref.read(modelManagerProvider.notifier);
              if (!ref.read(modelManagerProvider).models.containsKey(modelId)) {
                await manager.scanLocalModels();
              }
              final loc = await ref
                  .read(inferenceServiceFactoryProvider)
                  .llamaCpp()
                  .findLocation(modelId);
              if (loc != null) {
                final allowed = await _guardDeviceFit(
                  modelName: displayName,
                  modelId: loc.id,
                  filePath: loc.file.path,
                  sizeBytes: loc.totalBytes,
                  forDownload: false,
                );
                if (!allowed) return;
              }
              ref.invalidate(unifiedModelsProvider);
              ref.read(chatProvider.notifier).setModel(modelId);
              if (!mounted) return;
              nav.pop();
              router.go('/chat');
            },
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: () async {
              final notifier = ref.read(modelManagerProvider.notifier);
              if (isLoaded) {
                notifier.unloadActiveModel();
              } else {
                final loc = await ref
                    .read(inferenceServiceFactoryProvider)
                    .llamaCpp()
                    .findLocation(modelId);
                if (loc != null) {
                  final allowed = await _guardDeviceFit(
                    modelName: displayName,
                    modelId: loc.id,
                    filePath: loc.file.path,
                    sizeBytes: loc.totalBytes,
                    forDownload: false,
                  );
                  if (!allowed) return;
                }
                await notifier.loadModelToRAM(modelId);
              }
            },
            style: OutlinedButton.styleFrom(
              shape: const StadiumBorder(),
              side: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.55),
              ),
              foregroundColor: colors.onSurface,
            ),
            child: Icon(
              isLoaded ? LucideIcons.powerOff : LucideIcons.zap,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: () => _confirmAndDeleteInstalled(modelId, displayName),
            style: OutlinedButton.styleFrom(
              shape: const StadiumBorder(),
              side: BorderSide(color: colors.error.withValues(alpha: 0.45)),
              foregroundColor: colors.error,
            ),
            child: const Icon(LucideIcons.trash2, size: 18),
          ),
        ),
      ],
    );
  }

  Widget _buildAuxInstalledActionBar({
    required BuildContext context,
    required String primaryLabel,
    required IconData primaryIcon,
    required String displayName,
    required VoidCallback onPrimary,
    required Future<void> Function() onDeleteFile,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: LiquidGlassPrimaryButton(
            label: primaryLabel,
            icon: primaryIcon,
            onPressed: onPrimary,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: () async {
              final ok = await showAppConfirm(
                context: context,
                title: 'Delete $displayName?',
                message: 'Removes this model from device storage.',
                confirmLabel: 'Delete',
                destructive: true,
                icon: AppIcons.deleteOutlineRounded,
              );
              if (!ok || !mounted) return;
              await onDeleteFile();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$displayName deleted.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              shape: const StadiumBorder(),
              side: BorderSide(color: colors.error.withValues(alpha: 0.45)),
              foregroundColor: colors.error,
            ),
            child: const Icon(LucideIcons.trash2, size: 18),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entry = widget.entry;
    final installedSet =
        ref.watch(installedStoreModelIdsProvider).asData?.value ?? <String>{};
    final localModels = ref.watch(modelManagerProvider).models;
    final isInstalled = entry.catalog != null &&
        (installedSet.contains(entry.catalog!.id) ||
            localModels.containsKey(entry.catalog!.id));

    final company = CompanyLogoBadge.companyName(
      entry.displayName,
      entry.id,
      entry.source,
    );

    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: company,
        backTooltip: 'Back to store',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(top: topInset),
          child: entry.catalog != null
              ? _buildCatalogDetailBody(entry.catalog!, isInstalled, theme)
              : _buildHfDetailBody(entry.hf!, theme),
        ),
      ),
    );
  }

  Widget _buildCatalogDetailBody(
    ModelStoreModel model,
    bool isInstalled,
    ThemeData theme,
  ) {
    final colors = theme.colorScheme;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              Center(
                child: CompanyLogoBadge(
                  modelName: model.name,
                  modelId: model.id,
                  source: model.source,
                  size: 88,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                model.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                model.source,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _SpecPill(
                    icon: LucideIcons.hardDrive,
                    label: '${model.sizeMb} MB',
                  ),
                  _SpecPill(
                    icon: LucideIcons.cpu,
                    label: 'Q${model.quantizationBits}-bit',
                  ),
                  _SpecPill(
                    icon: LucideIcons.layers,
                    label: model.isGguf ? 'GGUF' : 'Cactus',
                  ),
                  if (model.license != null)
                    _SpecPill(
                      icon: LucideIcons.scale,
                      label: model.license!,
                    ),
                ],
              ),
              if (model.description != null &&
                  model.description!.isNotEmpty) ...[
                const SizedBox(height: 24),
                GlassPanel(
                  radius: 22,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      model.description!,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              GlassPanel(
                radius: 22,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Capabilities',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: model.capabilities
                            .map(
                              (cap) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  cap,
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          color: colors.surface,
          child: ValueListenableBuilder<List<BackgroundTask>>(
            valueListenable: ref.watch(backgroundTaskServiceProvider).tasks,
            builder: (context, tasks, _) {
              BackgroundTask? activeTask;
              for (final t in tasks) {
                if (t.type == BackgroundTaskType.modelDownload &&
                    (t.state == BackgroundTaskState.running ||
                        t.state == BackgroundTaskState.queued) &&
                    (t.metadata['modelId'] == model.id ||
                        t.metadata['expectedFilename'] ==
                            model.archiveFilename ||
                        t.title == 'Download ${model.name}')) {
                  activeTask = t;
                  break;
                }
              }
              final downloading = _startingDownload || activeTask != null;
              final effectiveProgress =
                  activeTask?.progress ?? _downloadProgress;
              final effectiveLabel = activeTask != null
                  ? (effectiveProgress != null
                      ? '${activeTask.phase} · ${(effectiveProgress * 100).round()}%'
                      : activeTask.phase)
                  : _downloadLabel;

              if (isInstalled && !downloading) {
                return _buildInstalledActionBar(
                  context: context,
                  modelId: model.id,
                  displayName: model.name,
                );
              }

              return DownloadProgressButton(
                isDownloading: downloading,
                progress: effectiveProgress,
                idleLabel: 'Download (${model.sizeMb} MB)',
                downloadingLabel: effectiveLabel ?? 'Starting download…',
                onPressed: () => _downloadCatalogModel(model),
                onCancel: () {
                  if (activeTask != null) {
                    ref
                        .read(modelDownloadServiceProvider)
                        .cancelManagedDownload(activeTask.id);
                  }
                  _cancelCurrentDownload();
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHfDetailBody(HFModel baseModel, ThemeData theme) {
    final colors = theme.colorScheme;
    final detailsAsync = ref.watch(modelDetailsProvider(baseModel.id));
    final filesAsync = ref.watch(modelFilesProvider(baseModel.id));
    final model = detailsAsync.asData?.value ?? baseModel;
    final installedSet =
        ref.watch(installedStoreModelIdsProvider).asData?.value ?? <String>{};
    final localModels = ref.watch(modelManagerProvider).models;

    final cleanedReadme = model.description == null
        ? ''
        : stripModelCardFrontmatter(model.description!);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            children: [
              Center(
                child: CompanyLogoBadge(
                  modelName: model.name,
                  modelId: model.id,
                  source: model.author,
                  size: 88,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                model.name,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'by ${model.author}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _SpecPill(
                    icon: LucideIcons.download,
                    label:
                        '${_ModelStoreScreenState._formatCompactCount(model.downloads)} downloads',
                  ),
                  _SpecPill(
                    icon: LucideIcons.heart,
                    label: '${model.likes} likes',
                  ),
                  _SpecPill(
                    icon: LucideIcons.scale,
                    label: model.license ?? 'Repository License',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Select Variant',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              filesAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text(
                  'Could not load files: $e',
                  style: TextStyle(color: colors.error),
                ),
                data: (files) {
                  if (files.isEmpty) {
                    return Text(
                      'No compatible model files found in this repository.',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    );
                  }
                  final safeIdx =
                      _selectedHfFileIndex.clamp(0, files.length - 1);
                  return Column(
                    children: [
                      for (var i = 0; i < files.length; i++) ...[
                        _HfVariantTile(
                          file: files[i],
                          selected: i == safeIdx,
                          installed: installedSet.contains(
                                ModelStorageService.folderIdForFilename(
                                  files[i].filename,
                                ),
                              ) ||
                              localModels.containsKey(
                                ModelStorageService.folderIdForFilename(
                                  files[i].filename,
                                ),
                              ) ||
                              _installedImagePaths.containsKey(
                                p.basename(files[i].filename).toLowerCase(),
                              ) ||
                              _installedTtsByFilename.containsKey(
                                p.basename(files[i].filename).toLowerCase(),
                              ),
                          ollamaCommand:
                              files[i].filename.toLowerCase().endsWith('.gguf')
                                  ? ollamaRunCommand(model.id, files[i].type)
                                  : null,
                          onTap: () => setState(() => _selectedHfFileIndex = i),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  );
                },
              ),
              if (cleanedReadme.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Model Card',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                GlassPanel(
                  radius: 22,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: MarkdownBody(
                      data: cleanedReadme,
                      styleSheet: MarkdownStyleSheet.fromTheme(theme),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        filesAsync.maybeWhen(
          data: (files) {
            if (files.isEmpty) return const SizedBox.shrink();
            final selectedFile =
                files[_selectedHfFileIndex.clamp(0, files.length - 1)];
            final selectedFolderId =
                ModelStorageService.folderIdForFilename(selectedFile.filename);
            final selectedBaseLower =
                p.basename(selectedFile.filename).toLowerCase();
            final installedImagePath = _installedImagePaths[selectedBaseLower];
            final installedTtsModel =
                _installedTtsByFilename[selectedBaseLower];
            final isVariantInstalled = installedImagePath != null ||
                installedTtsModel != null ||
                installedSet.contains(selectedFolderId) ||
                localModels.containsKey(selectedFolderId);
            final gb = selectedFile.sizeBytes / (1024 * 1024 * 1024);
            final sizeLabel = gb >= 1.0
                ? '${gb.toStringAsFixed(2)} GB'
                : '${(selectedFile.sizeBytes / (1024 * 1024)).round()} MB';
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              color: colors.surface,
              child: isVariantInstalled && !_startingDownload
                  ? (installedImagePath != null
                      ? _buildAuxInstalledActionBar(
                          context: context,
                          primaryLabel: 'Open in Image Studio',
                          primaryIcon: LucideIcons.imagePlus,
                          displayName: selectedFile.filename.split('/').last,
                          onPrimary: () {
                            Navigator.of(context).pop();
                            context.push('/image-studio');
                          },
                          onDeleteFile: () async {
                            await File(installedImagePath).delete();
                            await _refreshAuxFiles();
                            widget.onInstalledChanged();
                          },
                        )
                      : installedTtsModel != null
                          ? _buildAuxInstalledActionBar(
                              context: context,
                              primaryLabel: 'Use as Voice',
                              primaryIcon: LucideIcons.volume2,
                              displayName:
                                  selectedFile.filename.split('/').last,
                              onPrimary: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                await ref
                                    .read(neuralTtsServiceProvider)
                                    .setSelectedModel(installedTtsModel.id);
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${installedTtsModel.name} set as active voice.',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              onDeleteFile: () async {
                                await File(installedTtsModel.modelPath)
                                    .delete();
                                await _refreshAuxFiles();
                                widget.onInstalledChanged();
                              },
                            )
                          : _buildInstalledActionBar(
                              context: context,
                              modelId: selectedFolderId,
                              displayName:
                                  selectedFile.filename.split('/').last,
                            ))
                  : DownloadProgressButton(
                      isDownloading: _startingDownload,
                      progress: _downloadProgress,
                      idleLabel: 'Download ${selectedFile.type} ($sizeLabel)',
                      downloadingLabel: _downloadLabel ?? 'Starting download…',
                      onPressed: _startingDownload
                          ? null
                          : () => _downloadHfFile(model, selectedFile),
                      onCancel:
                          _startingDownload ? _cancelCurrentDownload : null,
                    ),
            );
          },
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _SpecPill extends StatelessWidget {
  const _SpecPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _HfVariantTile extends StatelessWidget {
  const _HfVariantTile({
    required this.file,
    required this.selected,
    required this.installed,
    required this.onTap,
    this.ollamaCommand,
  });

  final HFModelFile file;
  final bool selected;
  final bool installed;
  final VoidCallback onTap;
  final String? ollamaCommand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final gb = file.sizeBytes / (1024 * 1024 * 1024);
    final sizeText = gb >= 1.0
        ? '${gb.toStringAsFixed(2)} GB'
        : '${(file.sizeBytes / (1024 * 1024)).round()} MB';

    return Material(
      color: selected
          ? colors.surfaceContainerHighest.withValues(alpha: 0.72)
          : colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? colors.onSurface.withValues(alpha: 0.55)
                  : colors.outlineVariant.withValues(alpha: 0.25),
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 19,
                color: selected ? colors.onSurface : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.filename.split('/').last,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${file.type} · $sizeText${installed ? ' · Installed' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (installed)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: colors.onSurface,
                  ),
                ),
              if (ollamaCommand != null)
                IconButton(
                  tooltip: 'Copy Ollama command',
                  icon: const Icon(LucideIcons.terminal, size: 17),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: ollamaCommand!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ollama command copied'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveDownloadBanner extends ConsumerWidget {
  const _ActiveDownloadBanner(this.task);

  final BackgroundTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: task.progress,
                    minHeight: 5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => ref
                .read(modelDownloadServiceProvider)
                .cancelManagedDownload(task.id),
            icon: const Icon(LucideIcons.x, size: 18),
            tooltip: 'Cancel download',
          ),
        ],
      ),
    );
  }
}
