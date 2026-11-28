import 'dart:async';

import 'package:animations/animations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;

import '../../../core/domain/background_task.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/download_progress_button.dart';
import '../../../design_system/design_system.dart';
import '../../../models/local_model.dart';
import '../../../models/model_manifest.dart';
import '../../../providers/model_manager_provider.dart';
import '../../../services/model_storage_service.dart';
import '../../chat/presentation/providers/chat_provider.dart';
import '../../chat/presentation/providers/models_provider.dart';
import '../domain/hf_model.dart';
import '../domain/model_store_model.dart';
import '../domain/ollama_command.dart';
import '../providers/model_browser_provider.dart';
import '../providers/model_store_provider.dart';
import 'widgets/company_logo_badge.dart';

enum _StoreCategory { all, chat, embeddings, speech, huggingFace, installed }

/// Unified Model Marketplace combining verified starter/catalog models and live
/// Hugging Face Hub GGUF models in one seamless 2-column staggered catalog,
/// with official brand logos (`CompanyLogoBadge`) and smooth `OpenContainer`
/// full-view expansion (no cramped bottom sheets, no bottom cart bar).
class ModelStoreScreen extends ConsumerStatefulWidget {
  final String initialQuery;

  const ModelStoreScreen({super.key, this.initialQuery = ''});

  @override
  ConsumerState<ModelStoreScreen> createState() => _ModelStoreScreenState();
}

class _ModelStoreScreenState extends ConsumerState<ModelStoreScreen> {
  final _search = TextEditingController();
  Timer? _hfDebounce;
  _StoreCategory _category = _StoreCategory.all;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery;
    _showSearch = widget.initialQuery.trim().isNotEmpty;
    if (widget.initialQuery.trim().isNotEmpty) {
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

  void _onQueryChanged(String value) {
    setState(() {});
    _hfDebounce?.cancel();
    _hfDebounce = Timer(const Duration(milliseconds: 420), () {
      if (mounted) {
        ref.read(modelBrowserProvider.notifier).searchModels(value.trim());
      }
    });
  }

  void _showSortAndSourceSheet() {
    HapticFeedback.selectionClick();
    final theme = Theme.of(context);
    final currentSort = ref.read(modelBrowserProvider).sort;

    showGlassSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sort Hugging Face & Local Files',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Most Downloaded'),
                    selected: currentSort == 'downloads',
                    onSelected: (_) {
                      ref
                          .read(modelBrowserProvider.notifier)
                          .setSort('downloads');
                      Navigator.pop(sheetCtx);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Most Liked'),
                    selected: currentSort == 'likes',
                    onSelected: (_) {
                      ref.read(modelBrowserProvider.notifier).setSort('likes');
                      Navigator.pop(sheetCtx);
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Recently Updated'),
                    selected: currentSort == 'lastModified',
                    onSelected: (_) {
                      ref
                          .read(modelBrowserProvider.notifier)
                          .setSort('lastModified');
                      Navigator.pop(sheetCtx);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.folderOpen),
                title: const Text('Import Local GGUF / Bundle'),
                subtitle:
                    const Text('Manage or import files from device storage'),
                trailing: const Icon(LucideIcons.arrowRight, size: 18),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  context.push('/settings/local-models');
                },
              ),
            ],
          ),
        ),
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
    final installed =
        ref.watch(installedStoreModelIdsProvider).asData?.value ?? <String>{};
    final taskService = ref.watch(backgroundTaskServiceProvider);

    final pageBg = isDark ? colors.surface : colors.surfaceContainerLow;

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          children: [
            // ── Sleek Minimal Top Bar (Reference Image 3) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (GoRouter.maybeOf(context)?.canPop() == true) {
                        context.pop();
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    },
                    icon: const Icon(LucideIcons.chevronLeft, size: 22),
                    tooltip: 'Back',
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      'Model Store',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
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
                      size: 20,
                    ),
                    tooltip: 'Search all models',
                  ),
                  IconButton(
                    onPressed: _showSortAndSourceSheet,
                    icon: const Icon(LucideIcons.slidersHorizontal, size: 20),
                    tooltip: 'Sort & local import',
                  ),
                ],
              ),
            ),

            // ── Unified Search Field (queries both Catalog & Hugging Face) ──
            if (_showSearch)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: _onQueryChanged,
                  decoration: InputDecoration(
                    hintText: 'Search Qwen, Llama, Gemma, DeepSeek, Mistral…',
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
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

            // ── In-Page Category Filter Pills (Never leaves the screen!) ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
              child: Row(
                children: [
                  _StoreFilterPill(
                    label: 'All Models',
                    selected: _category == _StoreCategory.all,
                    onTap: () => setState(() => _category = _StoreCategory.all),
                  ),
                  const SizedBox(width: 8),
                  _StoreFilterPill(
                    label: 'Chat & Vision',
                    selected: _category == _StoreCategory.chat,
                    onTap: () =>
                        setState(() => _category = _StoreCategory.chat),
                  ),
                  const SizedBox(width: 8),
                  _StoreFilterPill(
                    label: 'Hugging Face Hub',
                    selected: _category == _StoreCategory.huggingFace,
                    onTap: () =>
                        setState(() => _category = _StoreCategory.huggingFace),
                  ),
                  const SizedBox(width: 8),
                  _StoreFilterPill(
                    label: 'Embeddings',
                    selected: _category == _StoreCategory.embeddings,
                    onTap: () =>
                        setState(() => _category = _StoreCategory.embeddings),
                  ),
                  const SizedBox(width: 8),
                  _StoreFilterPill(
                    label: 'Speech',
                    selected: _category == _StoreCategory.speech,
                    onTap: () =>
                        setState(() => _category = _StoreCategory.speech),
                  ),
                  const SizedBox(width: 8),
                  _StoreFilterPill(
                    label: 'Installed (${installed.length})',
                    selected: _category == _StoreCategory.installed,
                    onTap: () =>
                        setState(() => _category = _StoreCategory.installed),
                  ),
                ],
              ),
            ),

            // ── Active Download Progress Strip ──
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
                  children:
                      downloads.take(2).map(_ActiveDownloadBanner.new).toList(),
                );
              },
            ),

            // ── Unified Staggered 2-Column Marketplace Grid ──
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
                  ]);
                },
                child: _buildUnifiedCatalogBody(
                  context: context,
                  catalogAsync: catalogAsync,
                  hfState: hfState,
                  installed: installed,
                ),
              ),
            ),
          ],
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

    // 1. Filter verified/catalog models for the active category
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
        case _StoreCategory.embeddings:
          return m.isEmbedding;
        case _StoreCategory.speech:
          return m.isSpeech;
        case _StoreCategory.huggingFace:
          return false;
        case _StoreCategory.installed:
          return installed.contains(m.id);
      }
    }).toList(growable: false);

    // 2. Filter live Hugging Face Hub models for All / Chat / Embeddings / HF
    final includeHf = _category == _StoreCategory.all ||
        _category == _StoreCategory.chat ||
        _category == _StoreCategory.embeddings ||
        _category == _StoreCategory.huggingFace;

    final catalogRepoNames =
        catalogModels.map((m) => m.name.toLowerCase()).toSet();

    final filteredHf = !includeHf
        ? const <HFModel>[]
        : hfState.models.where((hf) {
            // Avoid duplicating identical name if already shown above in All
            if (_category == _StoreCategory.all &&
                catalogRepoNames.contains(hf.name.toLowerCase())) {
              return false;
            }
            if (_category == _StoreCategory.embeddings) {
              return hf.name.toLowerCase().contains('embed') ||
                  hf.tags.any((t) => t.toLowerCase().contains('embed'));
            }
            if (_category == _StoreCategory.chat) {
              return !hf.name.toLowerCase().contains('embed');
            }
            return true;
          }).toList(growable: false);

    final catalogIds = filteredCatalog.map((m) => m.id).toSet();
    final extraInstalledEntries = <_UnifiedStoreEntry>[];
    if (_category == _StoreCategory.installed) {
      final localModels = ref.watch(modelManagerProvider).models.values;
      for (final local in localModels) {
        if (local.status != DownloadStatus.downloaded) continue;
        if (catalogIds.contains(local.id)) continue;
        final matchesQuery = query.isEmpty ||
            local.name.toLowerCase().contains(query) ||
            local.id.toLowerCase().contains(query) ||
            (local.provider?.toLowerCase().contains(query) ?? false);
        if (!matchesQuery) continue;
        final sizeMb = local.fileSizeInBytes > 0
            ? (local.fileSizeInBytes / (1024 * 1024)).ceil()
            : 1;
        final quantBits = RegExp(r'Q(\d)', caseSensitive: false)
                .firstMatch(local.manifest?.quantization ?? local.name)
                ?.group(1) ??
            '4';
        extraInstalledEntries.add(
          _UnifiedStoreEntry.catalog(
            ModelStoreModel(
              id: local.id,
              name: local.name,
              runtime: ModelStoreRuntime.onDevice,
              sizeMb: sizeMb,
              downloadUrl: '',
              archiveFilename: local.localPath != null
                  ? p.basename(local.localPath!)
                  : local.name,
              quantizationBits: int.tryParse(quantBits) ?? 4,
              capabilities: {
                'Text',
                if (local.manifest?.supportsVision == true) 'Vision',
              },
              source: local.manifest?.source ?? 'Installed GGUF',
              license: local.manifest?.license,
              licenseUrl: local.manifest?.licenseUrl,
              isGguf: local.localPath?.toLowerCase().endsWith('.gguf') ?? true,
              sha256: local.manifest?.sha256,
              sizeBytes: local.fileSizeInBytes,
            ),
          ),
        );
      }
    }

    final items = <_UnifiedStoreEntry>[
      for (final m in filteredCatalog) _UnifiedStoreEntry.catalog(m),
      ...extraInstalledEntries,
      for (final hf in filteredHf) _UnifiedStoreEntry.hf(hf),
    ];

    final isInitialLoading = items.isEmpty &&
        (catalogAsync.isLoading || (includeHf && hfState.isLoading));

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
            title: _category == _StoreCategory.installed
                ? 'No installed store models yet'
                : 'No models found',
            description: hfState.error != null &&
                    _category == _StoreCategory.huggingFace
                ? 'Hugging Face Hub could not be reached. Check Strict Offline Mode or your connection.'
                : 'Try another category or search term, or import a local GGUF file.',
            action: FilledButton.tonalIcon(
              onPressed: () => context.push('/settings/local-models'),
              icon: const Icon(LucideIcons.folderOpen, size: 18),
              label: const Text('Manage Local Files'),
            ),
          ),
        ],
      );
    }

    // Split into 2 staggered columns matching the Pasta & Noodles editorial grid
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
          },
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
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
                // Subtle editorial stagger offset from Reference Image 3
                padding: const EdgeInsets.only(top: 20),
                child: Column(
                  children: rightItems.map(buildCard).toList(),
                ),
              ),
            ),
          ],
        ),
        if (includeHf && hfState.isLoading)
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

/// Product card that smoothly expands via Material container transform
/// (`OpenContainer`) into a full-screen Model Product Showcase (no bottom sheet).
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
    if (entry.catalog != null) {
      final m = entry.catalog!;
      primaryMetric = m.sizeMb >= 1024
          ? '${(m.sizeMb / 1024).toStringAsFixed(1)} GB'
          : '${m.sizeMb} MB';
      footerText =
          '$company · Q${m.quantizationBits} · ${m.capabilities.firstOrNull ?? 'Local'}';
    } else {
      final hf = entry.hf!;
      primaryMetric =
          '${_ModelStoreScreenState._formatCompactCount(hf.downloads)} ↓';
      footerText = '${hf.author.isNotEmpty ? hf.author : company} · GGUF';
    }

    return OpenContainer<void>(
      transitionType: ContainerTransitionType.fadeThrough,
      transitionDuration: const Duration(milliseconds: 380),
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top badge row (Installed or Verified / HF tag)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: entry.catalog != null
                          ? colors.primaryContainer.withValues(alpha: 0.55)
                          : colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      entry.catalog != null ? 'Verified' : 'HF Hub',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: entry.catalog != null
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (installed)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              // Official Company Brand Logo showcase
              Center(
                child: CompanyLogoBadge(
                  modelName: entry.displayName,
                  modelId: entry.id,
                  source: entry.source,
                  size: 62,
                ),
              ),
              const SizedBox(height: 20),
              // Bold primary metric (matching Reference Image 3 hierarchy)
              Text(
                primaryMetric,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              // Model name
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
              // Subtitle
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

/// Full-screen expanded Model Product Showcase with official brand hero,
/// specs, quantization variants (for Hugging Face), and direct Download / Use
/// actions.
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

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _downloadCatalogModel(ModelStoreModel model) async {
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
            content: Text('${model.name} installed and ready.'),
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
        trigger: 'model_store_hf_gguf',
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
      final id = p.basename(p.dirname(path));
      final manifest = ModelManifest(
        id: id,
        displayName: file.filename.split('/').last,
        source: 'huggingface:${repo.id}',
        provider: repo.author,
        quantization: file.type == 'Unknown' ? null : file.type,
        fileSizeBytes: file.sizeBytes,
        license: repo.license ?? 'See Hugging Face repository',
        licenseUrl: repo.licenseUrl,
        backendCompatibility: const ['llama.cpp (GGUF)'],
        minimumBackendVersion: '0.21.0',
        sha256: file.sha256,
        status: ModelSupportStatus.installedUntested,
        lastVerified: DateTime.now().toUtc(),
      );
      ref
          .read(modelManagerProvider.notifier)
          .addCustomImport(path, file.filename, manifest: manifest);
      widget.onInstalledChanged();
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

  void _cancelCurrentDownload() {
    HapticFeedback.selectionClick();
    _cancelToken?.cancel('User cancelled model download');
    final id = _managedTaskId;
    if (id != null) {
      ref.read(modelDownloadServiceProvider).cancelManagedDownload(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entry = widget.entry;
    final installedSet =
        ref.watch(installedStoreModelIdsProvider).asData?.value ?? <String>{};
    final isInstalled = widget.initialInstalled ||
        (entry.catalog != null && installedSet.contains(entry.catalog!.id));

    final company = CompanyLogoBadge.companyName(
      entry.displayName,
      entry.id,
      entry.source,
    );

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.arrowLeft, size: 20),
                    tooltip: 'Back to store',
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      company,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: entry.catalog != null
                  ? _buildCatalogDetailBody(entry.catalog!, isInstalled, theme)
                  : _buildHfDetailBody(entry.hf!, theme),
            ),
          ],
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
                    label: model.isGguf ? 'llama.cpp GGUF' : 'On-device bundle',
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
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    model.description!,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Capabilities & Verification',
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
                                color: colors.surface,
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
                    if (model.sha256 != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(
                            LucideIcons.shieldCheck,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'SHA-256 checksum & byte-length verified before install',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        // Bottom sticky action bar
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              top: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
          ),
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
                return SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final manager = ref.read(modelManagerProvider.notifier);
                      if (!ref
                          .read(modelManagerProvider)
                          .models
                          .containsKey(model.id)) {
                        await manager.scanLocalModels();
                      }
                      ref.invalidate(unifiedModelsProvider);
                      ref.read(chatProvider.notifier).setModel(model.id);
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      context.go('/chat');
                    },
                    icon: const Icon(LucideIcons.messageSquare, size: 18),
                    label: const Text('Use in Chat'),
                  ),
                );
              }

              return DownloadProgressButton(
                isDownloading: downloading,
                progress: effectiveProgress,
                idleLabel: 'Download Model (${model.sizeMb} MB)',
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
                  color: colors.primary,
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
                    label: model.license ?? 'HF Repository License',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Select Quantization Variant (GGUF)',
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
                  'Could not load GGUF files: $e',
                  style: TextStyle(color: colors.error),
                ),
                data: (files) {
                  if (files.isEmpty) {
                    return Text(
                      'No downloadable .gguf files found in this repository.',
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
                          ollamaCommand:
                              ollamaRunCommand(model.id, files[i].type),
                          onTap: () => setState(() => _selectedHfFileIndex = i),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  );
                },
              ),
              if (model.description != null &&
                  model.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Model Card',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: MarkdownBody(
                    data: model.description!,
                    styleSheet: MarkdownStyleSheet.fromTheme(theme),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Sticky Download / Use in Chat bar for selected GGUF file
        filesAsync.maybeWhen(
          data: (files) {
            if (files.isEmpty) return const SizedBox.shrink();
            final selectedFile =
                files[_selectedHfFileIndex.clamp(0, files.length - 1)];
            final selectedFolderId =
                ModelStorageService.folderIdForFilename(selectedFile.filename);
            final installedSet =
                ref.watch(installedStoreModelIdsProvider).asData?.value ??
                    <String>{};
            final isVariantInstalled =
                installedSet.contains(selectedFolderId) ||
                    ref
                        .watch(modelManagerProvider)
                        .models
                        .containsKey(selectedFolderId);
            final gb = selectedFile.sizeBytes / (1024 * 1024 * 1024);
            final sizeLabel = gb >= 1.0
                ? '${gb.toStringAsFixed(2)} GB'
                : '${(selectedFile.sizeBytes / (1024 * 1024)).round()} MB';
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  top: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.35),
                  ),
                ),
              ),
              child: isVariantInstalled && !_startingDownload
                  ? SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final nav = Navigator.of(context);
                          final router = GoRouter.of(context);
                          final manager =
                              ref.read(modelManagerProvider.notifier);
                          if (!ref
                              .read(modelManagerProvider)
                              .models
                              .containsKey(selectedFolderId)) {
                            await manager.scanLocalModels();
                          }
                          ref.invalidate(unifiedModelsProvider);
                          ref
                              .read(chatProvider.notifier)
                              .setModel(selectedFolderId);
                          if (!mounted) return;
                          nav.pop();
                          router.go('/chat');
                        },
                        icon: const Icon(LucideIcons.messageSquare, size: 18),
                        label: const Text('Use in Chat'),
                      ),
                    )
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
    required this.onTap,
    this.ollamaCommand,
  });

  final HFModelFile file;
  final bool selected;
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
          ? colors.primaryContainer.withValues(alpha: 0.40)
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
              color: selected ? colors.primary : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 19,
                color: selected ? colors.primary : colors.onSurfaceVariant,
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
                      '${file.type} · $sizeText',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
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
