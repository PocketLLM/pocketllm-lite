import 'dart:math' as math;

import 'package:llamadart/llamadart.dart' show KvCacheType;

import 'device_spec_service.dart';
import 'gguf_header_parser.dart';

/// Conservative device RAM tiers matching mobile OS background eviction limits.
enum DeviceMemoryTier {
  /// Under 4 GiB total RAM (Android Go / legacy phones).
  constrained(
    label: 'Constrained (<4 GB)',
    maxTotalRamShare: 0.45,
    maxAvailableRamShare: 0.70,
    recommendedMaxContext: 2048,
  ),

  /// 4–6 GiB total RAM (budget / mid-low phones).
  entry(
    label: 'Entry (4–6 GB)',
    maxTotalRamShare: 0.55,
    maxAvailableRamShare: 0.78,
    recommendedMaxContext: 4096,
  ),

  /// 6–8 GiB total RAM (mainstream phones).
  midrange(
    label: 'Mid-range (6–8 GB)',
    maxTotalRamShare: 0.62,
    maxAvailableRamShare: 0.82,
    recommendedMaxContext: 4096,
  ),

  /// 8–12 GiB total RAM (modern flagships).
  flagship(
    label: 'Flagship (8–12 GB)',
    maxTotalRamShare: 0.68,
    maxAvailableRamShare: 0.85,
    recommendedMaxContext: 8192,
  ),

  /// 12+ GiB total RAM (pro flagships / tablets / desktop).
  highMemory(
    label: 'High-memory (12+ GB)',
    maxTotalRamShare: 0.75,
    maxAvailableRamShare: 0.88,
    recommendedMaxContext: 16384,
  );

  const DeviceMemoryTier({
    required this.label,
    required this.maxTotalRamShare,
    required this.maxAvailableRamShare,
    required this.recommendedMaxContext,
  });

  final String label;
  final double maxTotalRamShare;
  final double maxAvailableRamShare;
  final int recommendedMaxContext;

  static DeviceMemoryTier fromTotalRamGb(double? totalRamGb) {
    if (totalRamGb == null || totalRamGb < 4.0) {
      return DeviceMemoryTier.constrained;
    }
    if (totalRamGb < 6.0) return DeviceMemoryTier.entry;
    if (totalRamGb < 8.0) return DeviceMemoryTier.midrange;
    if (totalRamGb < 12.0) return DeviceMemoryTier.flagship;
    return DeviceMemoryTier.highMemory;
  }
}

enum MemoryFitVerdict {
  safe,
  tight,
  risky,
  overflow,
  unknown,
}

extension MemoryFitVerdictLabel on MemoryFitVerdict {
  String get label => switch (this) {
        MemoryFitVerdict.safe => 'Fits comfortably',
        MemoryFitVerdict.tight => 'Tight fit',
        MemoryFitVerdict.risky => 'High memory risk',
        MemoryFitVerdict.overflow => 'Exceeds safe RAM',
        MemoryFitVerdict.unknown => 'Unmeasured RAM',
      };
}

/// Breakdown of estimated runtime RAM for a local model load.
class RuntimeMemoryEstimate {
  final int weightsBytes;
  final int kvCacheBytes;
  final int computeBufferBytes;
  final int contextSize;
  final int effectiveKvContext;
  final KvCacheType cacheTypeK;
  final KvCacheType cacheTypeV;
  final bool usedHeaderMetadata;
  final DeviceMemoryTier deviceTier;
  final double? safeBudgetGb;
  final double? availableRamGb;
  final double? totalRamGb;
  final MemoryFitVerdict verdict;

  const RuntimeMemoryEstimate({
    required this.weightsBytes,
    required this.kvCacheBytes,
    required this.computeBufferBytes,
    required this.contextSize,
    required this.effectiveKvContext,
    required this.cacheTypeK,
    required this.cacheTypeV,
    required this.usedHeaderMetadata,
    required this.deviceTier,
    required this.safeBudgetGb,
    required this.availableRamGb,
    required this.totalRamGb,
    required this.verdict,
  });

  int get totalBytes => weightsBytes + kvCacheBytes + computeBufferBytes;

  double get weightsGb => weightsBytes / _gib;
  double get kvCacheGb => kvCacheBytes / _gib;
  double get computeBufferGb => computeBufferBytes / _gib;
  double get totalGb => totalBytes / _gib;

  /// Ratio of estimated RAM to the device's safe budget (0..2+ clamped in UI).
  double? get budgetUsageRatio => (safeBudgetGb != null && safeBudgetGb! > 0)
      ? totalGb / safeBudgetGb!
      : null;

  static const double _gib = 1024 * 1024 * 1024;
}

/// Pre-load runtime memory estimator following llama.cpp allocation math:
///
/// `total = weights + KV cache + compute buffer`
///
/// - **KV cache** = `n_layers * effective_ctx * head_dim * n_kv_heads * (bytesK + bytesV)`,
///   capped by `sliding_window` when declared in the GGUF header.
/// - **Compute buffer** = `(vocab_size + n_embd) * n_ubatch * 4` bytes.
class RuntimeMemoryEstimator {
  const RuntimeMemoryEstimator();

  /// Effective bytes per KV element including quantization block overhead.
  static double bytesPerKvElement(KvCacheType type) => switch (type) {
        KvCacheType.f16 => 2.0,
        KvCacheType.q8_0 => 1.0625, // 34 bytes / 32 elements
        KvCacheType.q4_0 => 0.5625, // 18 bytes / 32 elements
      };

  static String kvTypeLabel(KvCacheType type) => switch (type) {
        KvCacheType.f16 => 'F16 (Full)',
        KvCacheType.q8_0 => 'Q8_0 (~50% KV)',
        KvCacheType.q4_0 => 'Q4_0 (~25% KV)',
      };

  static KvCacheType parseKvType(String? raw) => switch (raw?.toLowerCase()) {
        'q8_0' => KvCacheType.q8_0,
        'q4_0' => KvCacheType.q4_0,
        _ => KvCacheType.f16,
      };

  RuntimeMemoryEstimate estimate({
    required int modelBytes,
    int projectorBytes = 0,
    required int contextSize,
    GgufHeaderMetadata? header,
    DeviceHardwareProfile? device,
    KvCacheType cacheTypeK = KvCacheType.f16,
    KvCacheType cacheTypeV = KvCacheType.f16,
    int microBatchSize = 512,
  }) {
    final int safeCtx = math.max<int>(256, contextSize);
    final int safeUbatch = math.max<int>(64, microBatchSize);
    final int weightsBytes =
        math.max<int>(0, modelBytes) + math.max<int>(0, projectorBytes);

    final sliding = header?.slidingWindow;
    final int effectiveKvCtx = (sliding != null && sliding > 0)
        ? math.min<int>(safeCtx, sliding)
        : safeCtx;

    final kvBytesPerTokenElem =
        bytesPerKvElement(cacheTypeK) + bytesPerKvElement(cacheTypeV);

    final bool hasExactGeometry = header != null && header.hasKvGeometry;
    final int kvCacheBytes;
    final int computeBufferBytes;

    if (hasExactGeometry) {
      final nLayers = header.layerCount!;
      final headDim = header.headDim!;
      final nKvHeads = header.effectiveKvHeads!;
      kvCacheBytes =
          (nLayers * effectiveKvCtx * headDim * nKvHeads * kvBytesPerTokenElem)
              .round();

      final vocab = header.vocabSize ?? 64000;
      final embd = header.embeddingLength ?? 2048;
      computeBufferBytes = (vocab + embd) * safeUbatch * 4;
    } else {
      // Conservative heuristic scaled by file size when header isn't readable
      // (e.g. remote catalog entries or .litertlm bundles).
      final approxBillions =
          (modelBytes / (0.65 * 1024 * 1024 * 1024)).clamp(0.5, 14.0);
      final approxLayers = (16 + approxBillions * 4).round().clamp(16, 48);
      final approxKvHeads = approxBillions >= 6 ? 8 : 4;
      const approxHeadDim = 128;
      kvCacheBytes = (approxLayers *
              effectiveKvCtx *
              approxHeadDim *
              approxKvHeads *
              kvBytesPerTokenElem)
          .round();
      final approxEmbd = (1024 * math.sqrt(approxBillions)).round();
      computeBufferBytes = (64000 + approxEmbd) * safeUbatch * 4;
    }

    final totalRam = device?.totalRamGB;
    final availableRam = device?.availableRamGB;
    final tier = DeviceMemoryTier.fromTotalRamGb(totalRam);

    double? safeBudgetGb;
    if (totalRam != null && availableRam != null) {
      safeBudgetGb = math.min(
        totalRam * tier.maxTotalRamShare,
        availableRam * tier.maxAvailableRamShare,
      );
    } else if (availableRam != null) {
      safeBudgetGb = availableRam * tier.maxAvailableRamShare;
    } else if (totalRam != null) {
      safeBudgetGb = totalRam * tier.maxTotalRamShare;
    }

    final totalGb = (weightsBytes + kvCacheBytes + computeBufferBytes) /
        (1024 * 1024 * 1024);

    final MemoryFitVerdict verdict;
    if (safeBudgetGb == null || safeBudgetGb <= 0) {
      verdict = MemoryFitVerdict.unknown;
    } else {
      final ratio = totalGb / safeBudgetGb;
      if (ratio <= 0.72) {
        verdict = MemoryFitVerdict.safe;
      } else if (ratio <= 0.92) {
        verdict = MemoryFitVerdict.tight;
      } else if (ratio <= 1.08) {
        verdict = MemoryFitVerdict.risky;
      } else {
        verdict = MemoryFitVerdict.overflow;
      }
    }

    return RuntimeMemoryEstimate(
      weightsBytes: weightsBytes,
      kvCacheBytes: kvCacheBytes,
      computeBufferBytes: computeBufferBytes,
      contextSize: safeCtx,
      effectiveKvContext: effectiveKvCtx,
      cacheTypeK: cacheTypeK,
      cacheTypeV: cacheTypeV,
      usedHeaderMetadata: hasExactGeometry,
      deviceTier: tier,
      safeBudgetGb: safeBudgetGb,
      availableRamGb: availableRam,
      totalRamGb: totalRam,
      verdict: verdict,
    );
  }
}
