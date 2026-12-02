import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:llamadart/llamadart.dart' show ComputeDevice, KvCacheType;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../services/device_spec_service.dart';
import '../../../../services/gguf_header_parser.dart';
import '../../../../services/llama_cpp_inference_service.dart';
import '../../../../services/memory_estimator.dart';
import '../providers/chat_provider.dart';

/// Opens the floating Liquid Glass Context Window & KV Cache bottom sheet.
///
/// Inspects the active model's GGUF header (when local) and live device RAM
/// tier to show an accurate Weights + KV Cache + Compute Buffer memory fit
/// estimate before applying and reloading the model.
Future<bool?> showIncreaseContextSheet(
  BuildContext context, {
  String? reason,
}) {
  return showGlassSheet<bool>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.regular,
    builder: (sheetCtx) => _IncreaseContextSheet(reason: reason),
  );
}

class _IncreaseContextSheet extends ConsumerStatefulWidget {
  const _IncreaseContextSheet({this.reason});

  final String? reason;

  @override
  ConsumerState<_IncreaseContextSheet> createState() =>
      _IncreaseContextSheetState();
}

class _IncreaseContextSheetState extends ConsumerState<_IncreaseContextSheet> {
  static const List<int> _contextPresets = [2048, 4096, 8192, 16384, 32768];

  late int _selectedContext;
  late KvCacheType _selectedKvType;
  late ComputeDevice _selectedDevice;
  DeviceHardwareProfile? _device;
  GgufHeaderMetadata? _header;
  int _modelBytes = 0;
  int _projectorBytes = 0;
  bool _isLocal = false;
  bool _isLiteRtLm = false;
  bool _loadingInfo = true;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    final chat = ref.read(chatProvider);
    final current = chat.activeContextLength;
    _selectedContext =
        widget.reason != null ? _nextPresetAbove(current) : current;
    _selectedKvType =
        RuntimeMemoryEstimator.parseKvType(chat.activeKvCacheType);
    _selectedDevice =
        LlamaCppInferenceService.parseComputeDevice(chat.activeComputeDevice);
    _loadHardwareAndModel();
  }

  static int _nextPresetAbove(int current) {
    for (final preset in _contextPresets) {
      if (preset > current) return preset;
    }
    return _contextPresets.last;
  }

  Future<void> _loadHardwareAndModel() async {
    final chat = ref.read(chatProvider);
    final modelId = chat.selectedModel;
    final llama = ref.read(inferenceServiceFactoryProvider).llamaCpp();
    final localModel = ref.read(modelManagerProvider).models[modelId];

    DeviceHardwareProfile? device;
    try {
      device = await ref
          .read(deviceSpecServiceProvider)
          .getHardwareProfile(refresh: true)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      device = null;
    }

    dynamic location;
    try {
      location =
          await llama.findLocation(modelId).timeout(const Duration(seconds: 2));
    } catch (_) {
      location = null;
    }

    GgufHeaderMetadata? header;
    var modelBytes = localModel?.fileSizeInBytes ?? 0;
    var projectorBytes = 0;
    var isLocal = localModel != null;
    var isLiteRtLm = false;

    if (location != null) {
      isLocal = true;
      isLiteRtLm = location.isLiteRtLm as bool;
      modelBytes = location.totalBytes as int;
      final proj = location.projector;
      if (proj != null && await proj.exists()) {
        projectorBytes = await proj.length();
        modelBytes = (modelBytes - projectorBytes).clamp(0, modelBytes);
      }
      if (!isLiteRtLm) {
        header = await const GgufHeaderParser().parseFile(location.file);
      }
    }

    if (!mounted) return;
    setState(() {
      _device = device;
      _header = header;
      _modelBytes = modelBytes;
      _projectorBytes = projectorBytes;
      _isLocal = isLocal;
      _isLiteRtLm = isLiteRtLm;
      _loadingInfo = false;
    });
  }

  Future<void> _apply() async {
    if (_applying) return;
    HapticFeedback.mediumImpact();
    setState(() => _applying = true);
    try {
      await ref.read(chatProvider.notifier).raiseContextAndReload(
            newContextLength: _selectedContext,
            kvCacheType: _selectedKvType,
            computeDevice: _selectedDevice,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _applying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not reload model: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatCtx(int tokens) =>
      tokens >= 1024 ? '${tokens ~/ 1024}K' : '$tokens';

  String _formatGb(double gb) =>
      gb < 0.1 ? '${(gb * 1024).round()} MB' : '${gb.toStringAsFixed(2)} GB';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final estimate = _isLocal && _modelBytes > 0
        ? const RuntimeMemoryEstimator().estimate(
            modelBytes: _modelBytes,
            projectorBytes: _projectorBytes,
            contextSize: _selectedContext,
            header: _header,
            device: _device,
            cacheTypeK: _isLiteRtLm ? KvCacheType.f16 : _selectedKvType,
            cacheTypeV: _isLiteRtLm ? KvCacheType.f16 : _selectedKvType,
          )
        : null;

    final verdictColor = switch (estimate?.verdict) {
      MemoryFitVerdict.safe => colors.primary,
      MemoryFitVerdict.tight => colors.tertiary,
      MemoryFitVerdict.risky || MemoryFitVerdict.overflow => colors.error,
      _ => colors.onSurfaceVariant,
    };

    return LiquidGlassSheetBody(
      title: 'Context window',
      subtitle: widget.reason ??
          'Adjust active memory window and KV cache precision.',
      footer: Row(
        children: [
          Expanded(
            child: LiquidGlassPrimaryButton(
              label: 'Cancel',
              secondary: true,
              onPressed: _applying ? null : () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: LiquidGlassPrimaryButton(
              label: _applying
                  ? 'Reloading…'
                  : (_isLocal ? 'Apply & reload' : 'Apply window'),
              icon: _applying ? null : LucideIcons.refreshCw,
              onPressed: _applying ? null : _apply,
            ),
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'CONTEXT LENGTH (TOKENS)',
            style: theme.textTheme.labelSmall?.copyWith(
              letterSpacing: 0.6,
              fontWeight: FontWeight.w700,
              color: tokens.textMuted,
            ),
          ),
        ),
        PocketGlassSegmentedControl<int>(
          selected: _selectedContext,
          height: 44,
          options: [
            for (final preset in _contextPresets)
              PocketSegmentOption(
                value: preset,
                label: _formatCtx(preset),
              ),
          ],
          onChanged: (value) {
            HapticFeedback.selectionClick();
            setState(() => _selectedContext = value);
          },
        ),
        if (_header?.contextLength != null &&
            _selectedContext > _header!.contextLength!) ...[
          const SizedBox(height: 8),
          Text(
            'Model trained context is ${_header!.contextLength} tokens; larger values may degrade quality.',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.tertiary),
          ),
        ],
        if (_isLocal && !_isLiteRtLm) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'KV CACHE PRECISION (FLASH ATTENTION)',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
                color: tokens.textMuted,
              ),
            ),
          ),
          PocketGlassSegmentedControl<KvCacheType>(
            selected: _selectedKvType,
            height: 44,
            options: const [
              PocketSegmentOption(value: KvCacheType.f16, label: 'F16'),
              PocketSegmentOption(value: KvCacheType.q8_0, label: 'Q8_0'),
              PocketSegmentOption(value: KvCacheType.q4_0, label: 'Q4_0'),
            ],
            onChanged: (value) {
              HapticFeedback.selectionClick();
              setState(() => _selectedKvType = value);
            },
          ),
          const SizedBox(height: 6),
          Text(
            _selectedKvType == KvCacheType.f16
                ? 'Full-precision KV cache. Highest accuracy, largest RAM footprint.'
                : 'Quantized KV cache enables Flash Attention and cuts KV RAM by '
                    '${_selectedKvType == KvCacheType.q8_0 ? '~50%' : '~75%'}.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        if (_isLocal) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              _isLiteRtLm
                  ? 'ACCELERATOR (LITERT-LM)'
                  : 'ACCELERATOR (LLAMA.CPP)',
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
                color: tokens.textMuted,
              ),
            ),
          ),
          PocketGlassSegmentedControl<ComputeDevice>(
            selected: (!_isLiteRtLm && _selectedDevice == ComputeDevice.npu)
                ? ComputeDevice.auto
                : _selectedDevice,
            height: 44,
            options: [
              const PocketSegmentOption(
                value: ComputeDevice.auto,
                label: 'Auto',
              ),
              const PocketSegmentOption(
                value: ComputeDevice.cpu,
                label: 'CPU',
              ),
              const PocketSegmentOption(
                value: ComputeDevice.gpu,
                label: 'GPU',
              ),
              if (_isLiteRtLm)
                const PocketSegmentOption(
                  value: ComputeDevice.npu,
                  label: 'NPU',
                ),
            ],
            onChanged: (value) {
              HapticFeedback.selectionClick();
              setState(() => _selectedDevice = value);
            },
          ),
          const SizedBox(height: 6),
          Text(
            _isLiteRtLm
                ? 'LiteRT-LM supports Android GPU and NPU delegates when available, with automatic fallback.'
                : 'Auto uses Vulkan GPU offload when supported and falls back safely to CPU.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (_loadingInfo)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (estimate != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? colors.surfaceBright.withValues(alpha: 0.06)
                  : colors.surfaceBright.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: verdictColor.withValues(alpha: isDark ? 0.34 : 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    LiquidGlassIconBadge(
                      icon: LucideIcons.memoryStick,
                      tone: estimate.verdict == MemoryFitVerdict.safe
                          ? GlassIconTone.primary
                          : (estimate.verdict == MemoryFitVerdict.tight
                              ? GlassIconTone.tertiary
                              : GlassIconTone.destructive),
                      size: 38,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estimated ${_formatGb(estimate.totalGb)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            estimate.safeBudgetGb != null
                                ? '${estimate.deviceTier.label} · safe budget ${_formatGb(estimate.safeBudgetGb!)}'
                                : estimate.deviceTier.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: verdictColor.withValues(
                          alpha: isDark ? 0.20 : 0.13,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        estimate.verdict.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: verdictColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (estimate.budgetUsageRatio != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      height: 6,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
                            color: colors.outlineVariant.withValues(alpha: 0.3),
                          ),
                          FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor:
                                estimate.budgetUsageRatio!.clamp(0.04, 1.0),
                            child: ColoredBox(color: verdictColor),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MetricCell(
                      label: 'Weights',
                      value: _formatGb(estimate.weightsGb),
                    ),
                    _MetricCell(
                      label: 'KV cache',
                      value: _formatGb(estimate.kvCacheGb),
                    ),
                    _MetricCell(
                      label: 'Compute',
                      value: _formatGb(estimate.computeBufferGb),
                    ),
                  ],
                ),
                if (_header != null && _header!.architecture != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'GGUF header: ${_header!.architecture} · '
                    '${_header!.layerCount ?? "?"} layers · '
                    '${_header!.effectiveKvHeads ?? "?"} KV heads'
                    '${_header!.slidingWindow != null ? ' · SWA ${_header!.slidingWindow}' : ''}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontFamily: 'monospace',
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
