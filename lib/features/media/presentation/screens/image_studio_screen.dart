import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:llamadart/llamadart.dart' show ImageGenerationCapabilities;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/image_studio_service.dart';
import '../../../chat/presentation/dialogs/report_response_dialog.dart';

/// On-device Image Studio (Local Stable Diffusion text-to-image via `llamadart`
/// + ML Kit Subject Segmentation background removal) in Liquid Glass.
class ImageStudioScreen extends ConsumerStatefulWidget {
  const ImageStudioScreen({super.key});

  @override
  ConsumerState<ImageStudioScreen> createState() => _ImageStudioScreenState();
}

class _ImageStudioScreenState extends ConsumerState<ImageStudioScreen> {
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _negativeController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  int _tabIndex = 0; // 0 = Create, 1 = Remove BG
  ImageGenerationCapabilities? _runtimeCaps;
  List<LocalImageModel> _models = const [];
  LocalImageModel? _selectedModel;
  bool _loading = true;

  int _size = 512;
  int _steps = 4;
  double _guidance = 1.0;

  bool _generating = false;
  ImageStudioProgress? _progress;
  GeneratedImageOutput? _generated;

  bool _removingBg = false;
  String? _bgSourcePath;
  BackgroundRemovalResult? _cutout;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _promptController.dispose();
    _negativeController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final studio = ref.read(imageStudioServiceProvider);
    final results = await Future.wait<Object?>([
      studio.checkImageGenRuntime(),
      studio.listImageModels(),
    ]);
    if (!mounted) return;
    final caps = results[0] as ImageGenerationCapabilities;
    final models = results[1] as List<LocalImageModel>;
    setState(() {
      _runtimeCaps = caps;
      _models = models;
      _selectedModel = models.isNotEmpty ? models.first : null;
      _loading = false;
    });
  }

  Future<void> _importModel() async {
    HapticFeedback.selectionClick();
    final studio = ref.read(imageStudioServiceProvider);
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );
      final path = picked?.files.single.path;
      if (path == null || !mounted) return;
      final imported = await studio.importImageModel(path);
      final refreshed = await studio.listImageModels();
      if (!mounted) return;
      setState(() {
        _models = refreshed;
        _selectedModel = refreshed.firstWhere(
          (m) => m.id == imported.id,
          orElse: () => imported,
        );
        _error = null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err.toString());
    }
  }

  Future<void> _generate() async {
    final model = _selectedModel;
    if (model == null) {
      setState(() {
        _error =
            'Import a local SD-Turbo or SDXS-512 GGUF/Safetensors model first.';
      });
      return;
    }
    if (_promptController.text.trim().isEmpty) {
      setState(() => _error = 'Describe the image you want to create.');
      return;
    }
    HapticFeedback.selectionClick();
    final studio = ref.read(imageStudioServiceProvider);
    setState(() {
      _generating = true;
      _error = null;
      _progress = const ImageStudioProgress(
        status: 'Preparing image generator…',
      );
    });
    try {
      final output = await studio.generateImage(
        model: model,
        prompt: _promptController.text,
        negativePrompt: _negativeController.text,
        width: _size,
        height: _size,
        steps: _steps,
        guidanceScale: _guidance,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _generated = output;
        _generating = false;
        _progress = null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _generating = false;
        _progress = null;
      });
    }
  }

  Future<void> _pickAndRemoveBg(ImageSource source) async {
    HapticFeedback.selectionClick();
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 2048,
      );
      if (picked == null || !mounted) return;
      await _runRemoveBg(picked.path);
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err.toString());
    }
  }

  Future<void> _runRemoveBg(String imagePath) async {
    final studio = ref.read(imageStudioServiceProvider);
    setState(() {
      _tabIndex = 1;
      _bgSourcePath = imagePath;
      _removingBg = true;
      _cutout = null;
      _error = null;
    });
    try {
      final result = await studio.removeBackground(imagePath);
      if (!mounted) return;
      setState(() {
        _cutout = result;
        _removingBg = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _removingBg = false;
      });
    }
  }

  Future<void> _shareFile(String filePath, String label) async {
    HapticFeedback.selectionClick();
    await SharePlus.instance.share(
      ShareParams(files: [XFile(filePath)], text: label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final studio = ref.watch(imageStudioServiceProvider);

    return AppPage(
      title: 'Image Studio',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          PocketGlassSegmentedControl<int>(
            selected: _tabIndex,
            height: 46,
            options: const [
              PocketSegmentOption(
                value: 0,
                label: 'Create',
                icon: LucideIcons.sparkles,
              ),
              PocketSegmentOption(
                value: 1,
                label: 'Remove BG',
                icon: LucideIcons.scissors,
              ),
            ],
            onChanged: (idx) {
              HapticFeedback.selectionClick();
              setState(() {
                _tabIndex = idx;
                _error = null;
              });
            },
          ),
          const SizedBox(height: 14),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GlassPanel(
                radius: 22,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(LucideIcons.circleAlert,
                          size: 18, color: colors.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _error!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_tabIndex == 0)
            _buildCreateTab(context, theme, colors)
          else
            _buildRemoveBgTab(context, theme, colors, studio),
        ],
      ),
    );
  }

  Widget _buildCreateTab(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final caps = _runtimeCaps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Runtime + local SD model picker card
        GlassPanel(
          radius: 26,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LiquidGlassIconBadge(
                      icon: LucideIcons.imagePlus,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedModel?.name ?? 'No image model imported',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            _loading
                                ? 'Checking stable-diffusion.cpp runtime…'
                                : (caps?.isSupported == true
                                    ? 'On-device · ${caps!.backendName ?? 'CPU'} · frees LLM RAM automatically'
                                    : (caps?.unsupportedReason ??
                                        'Opt-in Android SD runtime enabled on device builds')),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _generating ? null : _importModel,
                      icon: const Icon(LucideIcons.folderPlus, size: 16),
                      label: const Text('Import'),
                    ),
                  ],
                ),
                if (_models.isEmpty) ...[
                  const SizedBox(height: 12),
                  LiquidGlassPrimaryButton(
                    height: 44,
                    secondary: true,
                    label: 'Browse Image Models',
                    icon: LucideIcons.store,
                    onPressed: _generating
                        ? null
                        : () async {
                            await context
                                .push('/settings/model-catalog?category=image');
                            if (mounted) await _loadInitial();
                          },
                  ),
                ],
                if (_models.length > 1) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedModel?.id,
                    decoration: InputDecoration(
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    items: [
                      for (final m in _models)
                        DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            '${m.name} (${m.sizeGb.toStringAsFixed(2)} GB)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _generating
                        ? null
                        : (id) {
                            setState(() {
                              _selectedModel = _models.firstWhere(
                                (m) => m.id == id,
                                orElse: () => _models.first,
                              );
                            });
                          },
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Prompt & parameters card
        GlassPanel(
          radius: 26,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'PROMPT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _promptController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'A cinematic glass greenhouse in morning mist…',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _negativeController,
                  maxLines: 1,
                  decoration: InputDecoration(
                    hintText: 'Negative prompt (optional)',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                PocketGlassSegmentedControl<int>(
                  selected: _size,
                  height: 40,
                  options: const [
                    PocketSegmentOption(value: 512, label: '512 × 512'),
                    PocketSegmentOption(value: 768, label: '768 × 768'),
                  ],
                  onChanged: (v) => setState(() => _size = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Steps: $_steps',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: _steps.toDouble(),
                        min: 1,
                        max: 16,
                        divisions: 15,
                        onChanged: _generating
                            ? null
                            : (v) => setState(() => _steps = v.round()),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'CFG: ${_guidance.toStringAsFixed(1)}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: _guidance,
                        min: 1.0,
                        max: 7.5,
                        divisions: 13,
                        onChanged: _generating
                            ? null
                            : (v) => setState(() => _guidance = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_generating) ...[
                  LinearProgressIndicator(value: _progress?.fraction),
                  const SizedBox(height: 8),
                  Text(
                    _progress?.status ?? 'Generating…',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LiquidGlassPrimaryButton(
                    secondary: true,
                    label: 'Cancel',
                    onPressed: () {
                      ref.read(imageStudioServiceProvider).cancelGeneration();
                    },
                  ),
                ] else
                  LiquidGlassPrimaryButton(
                    label: 'Generate offline',
                    icon: LucideIcons.sparkles,
                    onPressed: _generate,
                  ),
              ],
            ),
          ),
        ),
        if (_generated != null) ...[
          const SizedBox(height: 14),
          GlassPanel(
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(
                      File(_generated!.filePath),
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_generated!.width}×${_generated!.height} · seed ${_generated!.seed} · '
                          '${(_generated!.elapsed.inMilliseconds / 1000).toStringAsFixed(1)}s',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Report image',
                        icon: const Icon(LucideIcons.flag, size: 18),
                        onPressed: () => showReportResponseDialog(
                          context,
                          ref,
                          response:
                              'Generated image ${_generated!.width}×${_generated!.height}, seed ${_generated!.seed}',
                          modelName: _selectedModel?.name ?? 'Image model',
                          prompt: _promptController.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: LiquidGlassPrimaryButton(
                          secondary: true,
                          label: 'Remove BG',
                          onPressed: () => _runRemoveBg(_generated!.filePath),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: LiquidGlassPrimaryButton(
                          label: 'Share PNG',
                          icon: LucideIcons.share2,
                          onPressed: () => _shareFile(
                            _generated!.filePath,
                            'Generated in Blorple',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRemoveBgTab(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
    ImageStudioService studio,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassPanel(
          radius: 26,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LiquidGlassIconBadge(
                      icon: LucideIcons.scissors,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'On-device background removal',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            studio.isBackgroundRemovalSupported
                                ? 'ML Kit Subject Segmentation · transparent PNG'
                                : 'Available natively on Android devices',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: LiquidGlassPrimaryButton(
                        secondary: true,
                        label: 'Camera',
                        onPressed: _removingBg
                            ? null
                            : () => _pickAndRemoveBg(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: LiquidGlassPrimaryButton(
                        label: _removingBg ? 'Isolating…' : 'Pick Photo',
                        icon: _removingBg ? null : LucideIcons.image,
                        onPressed: _removingBg
                            ? null
                            : () => _pickAndRemoveBg(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_removingBg) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ],
        if (_cutout != null) ...[
          const SizedBox(height: 14),
          GlassPanel(
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.file(
                        File(_cutout!.filePath),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Transparent PNG · ${_cutout!.width}×${_cutout!.height}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LiquidGlassPrimaryButton(
                    label: 'Share cutout PNG',
                    icon: LucideIcons.share2,
                    onPressed: () => _shareFile(
                      _cutout!.filePath,
                      'Background removed in Blorple',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ] else if (_bgSourcePath != null && !_removingBg) ...[
          const SizedBox(height: 14),
          GlassPanel(
            radius: 24,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'Selected: ${_bgSourcePath!}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
