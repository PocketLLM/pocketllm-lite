import 'dart:math' as math;

import 'package:llamadart/llamadart.dart' show KvCacheType;

import 'device_spec_service.dart';
import 'gguf_header_parser.dart';
import 'gguf_starter_catalog.dart';
import 'inference_service.dart';
import 'llama_cpp_inference_service.dart';
import 'memory_estimator.dart';

/// How safely a candidate model can run on the current device.
enum ModelFitDecision {
  /// Comfortably fits within device RAM and processor budget.
  safe,

  /// Tight or high-risk fit; may slow down, stutter, or crash under load.
  warn,

  /// Exceeds device RAM or is an incompatible bundle; must not be executed.
  block,
}

/// One dynamically recommended model tailored to the user's device hardware.
class DynamicModelSuggestion {
  /// Installed local model id (when [isInstalled] is true) or catalog model id.
  final String id;
  final String name;
  final int sizeBytes;
  final String formatLabel;
  final String fitNote;
  final bool isInstalled;

  /// Optional Hugging Face repo (e.g. `unsloth/Qwen3-1.7B-GGUF`) for quick
  /// lookup in Model Store when not yet installed.
  final String? hfRepo;

  const DynamicModelSuggestion({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.formatLabel,
    required this.fitNote,
    required this.isInstalled,
    this.hfRepo,
  });

  String get formattedSize {
    final gb = sizeBytes / (1024 * 1024 * 1024);
    if (gb >= 1.0) return '${gb.toStringAsFixed(2)} GB';
    return '${(sizeBytes / (1024 * 1024)).round()} MB';
  }
}

/// Full hardware-aware compatibility verdict plus dynamic suggestions.
class ModelFitAssessment {
  final ModelFitDecision decision;
  final String modelName;
  final String headline;
  final String explanation;
  final String deviceSummary;
  final RuntimeMemoryEstimate? memoryEstimate;
  final List<DynamicModelSuggestion> suggestions;

  const ModelFitAssessment({
    required this.decision,
    required this.modelName,
    required this.headline,
    required this.explanation,
    required this.deviceSummary,
    required this.suggestions,
    this.memoryEstimate,
  });

  bool get shouldWarnOrBlock => decision != ModelFitDecision.safe;
  bool get isBlocked => decision == ModelFitDecision.block;
}

/// Evaluates whether a local model fits the user's real-time RAM, CPU cores,
/// architecture, and runtime format, and dynamically recommends models that fit
/// this exact device (never a hardcoded single model).
class DeviceModelFitService {
  const DeviceModelFitService();

  static const _gib = 1024 * 1024 * 1024;

  /// Maximum comfortable weight file size in GiB derived dynamically from
  /// device RAM + processor cores + architecture (32-bit vs 64-bit).
  double dynamicWeightCeilingGb(DeviceHardwareProfile profile) {
    final total = profile.totalRamGB;
    final available = profile.availableRamGB;
    final tier = DeviceMemoryTier.fromTotalRamGb(total);

    double ramBudgetGb;
    if (total != null && available != null) {
      ramBudgetGb = math.min(
        total * tier.maxTotalRamShare,
        available * tier.maxAvailableRamShare,
      );
    } else if (available != null) {
      ramBudgetGb = available * tier.maxAvailableRamShare;
    } else if (total != null) {
      ramBudgetGb = total * tier.maxTotalRamShare;
    } else {
      // Conservative fallback when OS blocks RAM inspection.
      ramBudgetGb = 2.0;
    }

    // Reserve ~32% of the safe budget for KV cache + compute buffers + OS headroom.
    var weightCeiling = ramBudgetGb * 0.68;

    // Factor in processor cores and 32-bit vs 64-bit address space so slower
    // CPUs receive smaller, faster models instead of multi-billion sluggish ones.
    if (!profile.is64Bit) {
      weightCeiling = math.min(weightCeiling, 0.9);
    } else if (profile.cpuCores <= 4) {
      weightCeiling = math.min(weightCeiling, 1.2);
    } else if (profile.cpuCores <= 6) {
      weightCeiling = math.min(weightCeiling, 2.2);
    }

    // Penalize slightly if device is already thermally throttled.
    final thermal = profile.thermalState?.toLowerCase();
    if (const {'severe', 'critical', 'emergency', 'shutdown'}
        .contains(thermal)) {
      weightCeiling *= 0.75;
    }

    return weightCeiling.clamp(0.30, 8.0);
  }

  /// Dynamically picks the best-fitting models for [profile]:
  /// 1. Installed local models that safely fit (excluding [excludeModelId]),
  ///    so the user can switch immediately with one tap.
  /// 2. Best-matched models from the catalog whose estimated runtime RAM fits
  ///    comfortably inside this device's RAM + CPU ceiling (largest capable
  ///    comfortable picks first).
  List<DynamicModelSuggestion> suggestModelsForDevice({
    required DeviceHardwareProfile profile,
    List<LLMModel> installedModels = const [],
    String? excludeModelId,
    int maxSuggestions = 3,
    int contextSize = 4096,
  }) {
    final ceilingGb = dynamicWeightCeilingGb(profile);
    final estimator = const RuntimeMemoryEstimator();
    final excludeLower = excludeModelId?.toLowerCase();
    final suggestions = <DynamicModelSuggestion>[];
    final seenIds = <String>{};

    // 1. Check already-installed local models that actually fit and are runnable.
    final safeInstalled = <(LLMModel, double)>[];
    for (final m in installedModels) {
      if (m.backend != InferenceBackend.local) continue;
      if (excludeLower != null && m.id.toLowerCase() == excludeLower) continue;
      final sizeBytes = m.sizeBytes ?? 0;
      if (sizeBytes <= 0) continue;
      if (LlamaCppInferenceService.incompatibleLiteRtBundleReason(m.id) !=
          null) {
        continue;
      }
      final est = estimator.estimate(
        modelBytes: sizeBytes,
        contextSize: math.min(contextSize, 2048),
        device: profile,
      );
      final sizeGb = sizeBytes / _gib;
      if ((est.verdict == MemoryFitVerdict.safe ||
              est.verdict == MemoryFitVerdict.tight) &&
          sizeGb <= ceilingGb * 1.15) {
        safeInstalled.add((m, sizeGb));
      }
    }
    // Prefer the most capable installed model that still fits comfortably.
    safeInstalled.sort((a, b) => b.$2.compareTo(a.$2));
    for (final (model, _) in safeInstalled) {
      if (suggestions.length >= maxSuggestions) break;
      seenIds.add(model.id.toLowerCase());
      suggestions.add(
        DynamicModelSuggestion(
          id: model.id,
          name: model.name,
          sizeBytes: model.sizeBytes ?? 0,
          formatLabel: 'Installed',
          fitNote: 'Ready on device · fits your ${profile.processorSummary}',
          isInstalled: true,
        ),
      );
    }

    // 2. Score starter catalog entries dynamically against this device's RAM
    //    and CPU ceiling so every phone gets hardware-appropriate picks.
    final scoredCatalog = <(GgufStarterModel, double, MemoryFitVerdict)>[];
    for (final entry in ggufStarterCatalog) {
      if (excludeLower != null && entry.id.toLowerCase() == excludeLower) {
        continue;
      }
      if (seenIds.contains(entry.id.toLowerCase())) continue;
      final totalBytes = entry.sizeBytes + (entry.companion?.sizeBytes ?? 0);
      final sizeGb = totalBytes / _gib;
      final est = estimator.estimate(
        modelBytes: entry.sizeBytes,
        projectorBytes: entry.companion?.sizeBytes ?? 0,
        contextSize: math.min(
          contextSize,
          DeviceMemoryTier.fromTotalRamGb(profile.totalRamGB)
              .recommendedMaxContext,
        ),
        device: profile,
      );
      if (est.verdict == MemoryFitVerdict.overflow ||
          est.verdict == MemoryFitVerdict.risky) {
        continue;
      }
      if (sizeGb > ceilingGb * 1.10) continue;
      // Score: closest to ~70% of the device's dynamic ceiling gets top priority
      // (fast + smart, never under-powered or over-allocated).
      final targetGb = ceilingGb * 0.72;
      final distance = (sizeGb - targetGb).abs();
      final bonus = entry.verifiedOnDevice ? -0.15 : (entry.featured ? -0.05 : 0);
      scoredCatalog.add((entry, distance + bonus, est.verdict));
    }

    scoredCatalog.sort((a, b) => a.$2.compareTo(b.$2));

    // If the device is extremely constrained and nothing passed the strict
    // filter, always offer the smallest starter model dynamically.
    if (scoredCatalog.isEmpty && suggestions.isEmpty) {
      final smallest = [...ggufStarterCatalog]
        ..sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
      if (smallest.isNotEmpty) {
        final pick = smallest.first;
        suggestions.add(
          DynamicModelSuggestion(
            id: pick.id,
            name: pick.name,
            sizeBytes: pick.sizeBytes,
            formatLabel: 'GGUF',
            fitNote: 'Lightest pick for ${profile.hardwareSummary}',
            isInstalled: false,
            hfRepo: pick.repo,
          ),
        );
      }
    } else {
      for (final (entry, _, verdict) in scoredCatalog) {
        if (suggestions.length >= maxSuggestions) break;
        final totalBytes = entry.sizeBytes + (entry.companion?.sizeBytes ?? 0);
        suggestions.add(
          DynamicModelSuggestion(
            id: entry.id,
            name: entry.name,
            sizeBytes: totalBytes,
            formatLabel: entry.companion != null ? 'Vision · GGUF' : 'GGUF',
            fitNote: verdict == MemoryFitVerdict.safe
                ? 'Fast fit for your RAM & CPU'
                : 'Balanced fit for your device',
            isInstalled: false,
            hfRepo: entry.repo,
          ),
        );
      }
    }

    return suggestions;
  }

  /// Evaluates a model before loading, running, or downloading.
  ModelFitAssessment evaluate({
    required DeviceHardwareProfile profile,
    required String modelName,
    required int modelBytes,
    String? modelId,
    String? filePath,
    int projectorBytes = 0,
    int contextSize = 4096,
    GgufHeaderMetadata? header,
    KvCacheType cacheTypeK = KvCacheType.f16,
    KvCacheType cacheTypeV = KvCacheType.f16,
    List<LLMModel> installedModels = const [],
  }) {
    final deviceSummary = profile.hardwareSummary;
    final suggestions = suggestModelsForDevice(
      profile: profile,
      installedModels: installedModels,
      excludeModelId: modelId ?? modelName,
      contextSize: contextSize,
    );

    // 1. Check format / platform compatibility (e.g. -web.litertlm).
    final checkName = filePath ?? modelId ?? modelName;
    final formatProblem =
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(checkName);
    if (formatProblem != null) {
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Incompatible Model Variant',
        explanation: formatProblem,
        deviceSummary: deviceSummary,
        suggestions: suggestions,
      );
    }

    // 2. Compute exact runtime memory requirement (weights + KV + compute).
    final estimate = const RuntimeMemoryEstimator().estimate(
      modelBytes: modelBytes,
      projectorBytes: projectorBytes,
      contextSize: contextSize,
      header: header,
      device: profile,
      cacheTypeK: cacheTypeK,
      cacheTypeV: cacheTypeV,
    );

    final totalRam = profile.totalRamGB;
    final availRam = profile.availableRamGB;
    final fileGb = (modelBytes + projectorBytes) / _gib;
    final estGb = estimate.totalGb;

    // Hard block when the model exceeds physical RAM or overflows safe memory
    // by a margin that causes Android LMK / native OOM crashes.
    final hardOverflow = estimate.verdict == MemoryFitVerdict.overflow ||
        (totalRam != null && fileGb >= totalRam * 0.78) ||
        (availRam != null && estGb >= availRam * 1.15) ||
        (!profile.is64Bit && fileGb > 1.5);

    if (hardOverflow) {
      final availStr = availRam != null
          ? '${availRam.toStringAsFixed(1)} GB free'
          : 'limited free RAM';
      final totalStr = totalRam != null
          ? '${totalRam.toStringAsFixed(1)} GB total'
          : 'unmeasured total RAM';
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Model Too Large for This Device',
        explanation:
            '$modelName needs ~${estGb.toStringAsFixed(1)} GB of runtime RAM '
            '(${fileGb.toStringAsFixed(1)} GB weights + KV cache), which '
            'exceeds what your device can safely allocate ($availStr of '
            '$totalStr on ${profile.processorSummary}). Running it would fail '
            'or crash the app, so execution was stopped.',
        deviceSummary: deviceSummary,
        memoryEstimate: estimate,
        suggestions: suggestions,
      );
    }

    // Warning when tight/risky or heavy for a low-core CPU.
    final cpuHeavy = profile.cpuCores <= 4 && fileGb > 1.5;
    if (estimate.verdict == MemoryFitVerdict.risky || cpuHeavy) {
      return ModelFitAssessment(
        decision: ModelFitDecision.warn,
        modelName: modelName,
        headline: 'May Crash or Run Slowly',
        explanation:
            '$modelName needs ~${estGb.toStringAsFixed(1)} GB of RAM, leaving '
            'very little headroom on your device ($deviceSummary). It may fail '
            'during inference or crash the app under load. Consider a better-fit '
            'model below.',
        deviceSummary: deviceSummary,
        memoryEstimate: estimate,
        suggestions: suggestions,
      );
    }

    return ModelFitAssessment(
      decision: ModelFitDecision.safe,
      modelName: modelName,
      headline: 'Compatible with This Device',
      explanation:
          'Estimated ${estGb.toStringAsFixed(1)} GB RAM fits within your '
          'device budget ($deviceSummary).',
      deviceSummary: deviceSummary,
      memoryEstimate: estimate,
      suggestions: suggestions,
    );
  }

  /// Builds a clear, device-aware assessment after a runtime failure
  /// (OOM, unsupported LiteRT-LM bundle, or native inference crash).
  ModelFitAssessment fromRuntimeError({
    required DeviceHardwareProfile profile,
    required String modelName,
    required Object error,
    int? modelBytes,
    String? modelId,
    List<LLMModel> installedModels = const [],
  }) {
    final deviceSummary = profile.hardwareSummary;
    final suggestions = suggestModelsForDevice(
      profile: profile,
      installedModels: installedModels,
      excludeModelId: modelId ?? modelName,
    );

    if (error is ModelFormatUnsupportedError) {
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Model Cannot Run on This Device',
        explanation: error.message,
        deviceSummary: deviceSummary,
        suggestions: suggestions,
      );
    }

    if (error is InsufficientMemoryError) {
      final sizeNote = modelBytes != null && modelBytes > 0
          ? ' (${(modelBytes / _gib).toStringAsFixed(1)} GB on disk)'
          : '';
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Not Enough Memory to Run Model',
        explanation:
            '$modelName$sizeNote ran out of memory on your device '
            '($deviceSummary). Switch to one of the models below sized for '
            'your RAM and processor.',
        deviceSummary: deviceSummary,
        suggestions: suggestions,
      );
    }

    final lower = error.toString().toLowerCase();
    final isMem = lower.contains('memory') ||
        lower.contains('oom') ||
        lower.contains('alloc') ||
        lower.contains('mmap');
    return ModelFitAssessment(
      decision: ModelFitDecision.block,
      modelName: modelName,
      headline: isMem
          ? 'Not Enough Memory to Run Model'
          : 'Local Model Failed to Start',
      explanation: isMem
          ? '$modelName exceeded your device\'s available RAM ($deviceSummary) '
              'and could not run. Pick a model sized for your hardware below.'
          : '$modelName failed to initialize on this device ($deviceSummary). '
              'Details: ${error is InferenceException ? error.message : error}',
      deviceSummary: deviceSummary,
      suggestions: suggestions,
    );
  }
}
