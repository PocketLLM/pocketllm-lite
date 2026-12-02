import 'dart:convert';
import 'dart:io';

import 'package:llamadart/llamadart.dart' show ComputeDevice, KvCacheType;

/// A safe runtime ceiling learned for a specific local model after an earlier
/// native crash (OOM / SIGKILL / driver fault) during load.
class LearnedSafeConfig {
  final String modelId;
  final int maxContextSize;
  final KvCacheType kvCacheType;
  final ComputeDevice computeDevice;
  final int crashCount;
  final DateTime updatedAt;
  final String reason;

  const LearnedSafeConfig({
    required this.modelId,
    required this.maxContextSize,
    required this.kvCacheType,
    required this.computeDevice,
    required this.crashCount,
    required this.updatedAt,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        'modelId': modelId,
        'maxContextSize': maxContextSize,
        'kvCacheType': kvCacheType.name,
        'computeDevice': computeDevice.name,
        'crashCount': crashCount,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'reason': reason,
      };

  static LearnedSafeConfig? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final modelId = raw['modelId'] as String?;
    final maxCtx = (raw['maxContextSize'] as num?)?.toInt();
    if (modelId == null || modelId.isEmpty || maxCtx == null || maxCtx <= 0) {
      return null;
    }
    return LearnedSafeConfig(
      modelId: modelId,
      maxContextSize: maxCtx,
      kvCacheType: _parseKv(raw['kvCacheType'] as String?),
      computeDevice: _parseDevice(raw['computeDevice'] as String?),
      crashCount: (raw['crashCount'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.tryParse(raw['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      reason:
          raw['reason'] as String? ?? 'Previous load terminated unexpectedly',
    );
  }

  static KvCacheType _parseKv(String? raw) => switch (raw?.toLowerCase()) {
        'q4_0' => KvCacheType.q4_0,
        'q8_0' => KvCacheType.q8_0,
        _ => KvCacheType.f16,
      };

  static ComputeDevice _parseDevice(String? raw) =>
      switch (raw?.toLowerCase()) {
        'cpu' => ComputeDevice.cpu,
        'gpu' => ComputeDevice.gpu,
        'npu' => ComputeDevice.npu,
        _ => ComputeDevice.auto,
      };
}

/// User-visible notice emitted when [LoadRecoveryGuard] automatically steps
/// down parameters to avoid repeating an OOM/native crash.
class LoadRecoveryEvent {
  final String modelId;
  final int requestedContext;
  final int safeContext;
  final KvCacheType safeKvCache;
  final ComputeDevice safeDevice;
  final bool recoveredFromCrash;
  final String message;

  const LoadRecoveryEvent({
    required this.modelId,
    required this.requestedContext,
    required this.safeContext,
    required this.safeKvCache,
    required this.safeDevice,
    required this.recoveredFromCrash,
    required this.message,
  });
}

/// Effective load parameters produced by [LoadRecoveryGuard.beginLoad].
class LoadRecoveryPlan {
  final int contextSize;
  final KvCacheType kvCacheType;
  final ComputeDevice computeDevice;
  final LoadRecoveryEvent? recoveryEvent;

  const LoadRecoveryPlan({
    required this.contextSize,
    required this.kvCacheType,
    required this.computeDevice,
    this.recoveryEvent,
  });
}

class _InProgressLoad {
  final String modelId;
  final int contextSize;
  final KvCacheType kvCacheType;
  final ComputeDevice computeDevice;
  final DateTime startedAt;

  const _InProgressLoad({
    required this.modelId,
    required this.contextSize,
    required this.kvCacheType,
    required this.computeDevice,
    required this.startedAt,
  });

  Map<String, dynamic> toJson() => {
        'modelId': modelId,
        'contextSize': contextSize,
        'kvCacheType': kvCacheType.name,
        'computeDevice': computeDevice.name,
        'startedAt': startedAt.toUtc().toIso8601String(),
      };

  static _InProgressLoad? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final modelId = raw['modelId'] as String?;
    final ctx = (raw['contextSize'] as num?)?.toInt();
    if (modelId == null || modelId.isEmpty || ctx == null || ctx <= 0) {
      return null;
    }
    return _InProgressLoad(
      modelId: modelId,
      contextSize: ctx,
      kvCacheType: LearnedSafeConfig._parseKv(raw['kvCacheType'] as String?),
      computeDevice:
          LearnedSafeConfig._parseDevice(raw['computeDevice'] as String?),
      startedAt: DateTime.tryParse(raw['startedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

/// Persists a crash-recovery sentinel synchronously before native model loads
/// and remembers per-model safe ceilings when Android LMK or a native driver
/// kills the process mid-load.
class LoadRecoveryGuard {
  final File? _stateFile;
  final Map<String, LearnedSafeConfig> _ceilings = {};
  _InProgressLoad? _inProgress;
  bool _loaded = false;

  LoadRecoveryGuard({File? stateFile}) : _stateFile = stateFile;

  static int stepDownContext(int current) {
    if (current > 16384) return 16384;
    if (current > 8192) return 8192;
    if (current > 4096) return 4096;
    if (current > 2048) return 2048;
    return 1024;
  }

  static KvCacheType stepDownKvCache(KvCacheType current) => switch (current) {
        KvCacheType.f16 => KvCacheType.q8_0,
        KvCacheType.q8_0 => KvCacheType.q4_0,
        _ => KvCacheType.q4_0,
      };

  static ComputeDevice stepDownDevice(ComputeDevice current) {
    // If GPU/NPU or auto-Vulkan crashed natively, step down to CPU.
    if (current != ComputeDevice.cpu) return ComputeDevice.cpu;
    return ComputeDevice.cpu;
  }

  void _ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    final file = _stateFile;
    if (file == null) return;
    try {
      if (!file.existsSync()) return;
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map) return;
      _inProgress = _InProgressLoad.fromJson(decoded['inProgress']);
      final rawCeilings = decoded['ceilings'];
      if (rawCeilings is Map) {
        for (final entry in rawCeilings.entries) {
          final parsed = LearnedSafeConfig.fromJson(entry.value);
          if (parsed != null) {
            _ceilings[parsed.modelId] = parsed;
          }
        }
      }
    } catch (_) {
      // Corrupt sentinel file must never block loading a model.
      _inProgress = null;
    }
  }

  void _persistSync() {
    final file = _stateFile;
    if (file == null) return;
    try {
      if (!file.parent.existsSync()) {
        file.parent.createSync(recursive: true);
      }
      final payload = jsonEncode({
        if (_inProgress != null) 'inProgress': _inProgress!.toJson(),
        'ceilings': {
          for (final entry in _ceilings.entries)
            entry.key: entry.value.toJson(),
        },
      });
      file.writeAsStringSync(payload, flush: true);
    } catch (_) {
      // Best-effort persistence: never crash the load path if storage is full.
    }
  }

  /// Returns the learned safe ceiling for [modelId], if any.
  LearnedSafeConfig? ceilingFor(String modelId) {
    _ensureLoaded();
    return _ceilings[modelId];
  }

  /// Records the start of a native load synchronously and checks whether a
  /// previous load of [modelId] crashed before completing.
  LoadRecoveryPlan beginLoad({
    required String modelId,
    required int contextSize,
    required KvCacheType kvCacheType,
    required ComputeDevice computeDevice,
    bool isLiteRtLm = false,
  }) {
    _ensureLoaded();

    var recoveredFromCrash = false;
    final previousCrash = _inProgress;
    if (previousCrash != null && previousCrash.modelId == modelId) {
      recoveredFromCrash = true;
      final prevCeiling = _ceilings[modelId];
      final nextCtx = stepDownContext(previousCrash.contextSize);
      final nextKv = isLiteRtLm
          ? previousCrash.kvCacheType
          : stepDownKvCache(previousCrash.kvCacheType);
      final nextDevice = stepDownDevice(previousCrash.computeDevice);
      _ceilings[modelId] = LearnedSafeConfig(
        modelId: modelId,
        maxContextSize: nextCtx,
        kvCacheType: nextKv,
        computeDevice: nextDevice,
        crashCount: (prevCeiling?.crashCount ?? 0) + 1,
        updatedAt: DateTime.now().toUtc(),
        reason:
            'Previous load at ${previousCrash.contextSize} tokens terminated unexpectedly',
      );
    }

    var effectiveCtx = contextSize;
    var effectiveKv = kvCacheType;
    var effectiveDevice = computeDevice;
    LoadRecoveryEvent? event;

    final ceiling = _ceilings[modelId];
    if (ceiling != null) {
      var clamped = false;
      if (effectiveCtx > ceiling.maxContextSize) {
        effectiveCtx = ceiling.maxContextSize;
        clamped = true;
      }
      if (!isLiteRtLm && _kvRank(effectiveKv) > _kvRank(ceiling.kvCacheType)) {
        effectiveKv = ceiling.kvCacheType;
        clamped = true;
      }
      if (ceiling.computeDevice == ComputeDevice.cpu &&
          effectiveDevice != ComputeDevice.cpu) {
        effectiveDevice = ComputeDevice.cpu;
        clamped = true;
      }
      if (recoveredFromCrash || clamped) {
        event = LoadRecoveryEvent(
          modelId: modelId,
          requestedContext: contextSize,
          safeContext: effectiveCtx,
          safeKvCache: effectiveKv,
          safeDevice: effectiveDevice,
          recoveredFromCrash: recoveredFromCrash,
          message: recoveredFromCrash
              ? 'Recovered from an earlier load crash: lowered context to '
                  '$effectiveCtx tokens (${effectiveDevice.name.toUpperCase()}) '
                  'to keep memory safe.'
              : 'Using crash-learned safe limit ($effectiveCtx tokens, '
                  '${effectiveDevice.name.toUpperCase()}) for this model.',
        );
      }
    }

    _inProgress = _InProgressLoad(
      modelId: modelId,
      contextSize: effectiveCtx,
      kvCacheType: effectiveKv,
      computeDevice: effectiveDevice,
      startedAt: DateTime.now().toUtc(),
    );
    _persistSync();

    return LoadRecoveryPlan(
      contextSize: effectiveCtx,
      kvCacheType: effectiveKv,
      computeDevice: effectiveDevice,
      recoveryEvent: event,
    );
  }

  /// Marks the active load as completed cleanly so the sentinel is cleared.
  void markLoadSucceeded(String modelId) {
    _ensureLoaded();
    if (_inProgress?.modelId == modelId) {
      _inProgress = null;
      _persistSync();
    }
  }

  /// Clears the sentinel after a Dart-caught load failure and optionally
  /// learns a safer ceiling if the failure looks memory/driver related.
  void markLoadFailed(
    String modelId, {
    required bool looksLikeMemoryOrDriverFailure,
    bool isLiteRtLm = false,
  }) {
    _ensureLoaded();
    final active = _inProgress;
    _inProgress = null;
    if (looksLikeMemoryOrDriverFailure &&
        active != null &&
        active.modelId == modelId) {
      final prev = _ceilings[modelId];
      _ceilings[modelId] = LearnedSafeConfig(
        modelId: modelId,
        maxContextSize: stepDownContext(active.contextSize),
        kvCacheType: isLiteRtLm
            ? active.kvCacheType
            : stepDownKvCache(active.kvCacheType),
        computeDevice: stepDownDevice(active.computeDevice),
        crashCount: (prev?.crashCount ?? 0) + 1,
        updatedAt: DateTime.now().toUtc(),
        reason: 'Memory or accelerator error at ${active.contextSize} tokens',
      );
    }
    _persistSync();
  }

  /// Clears a learned ceiling when the user explicitly opts to raise context
  /// or change accelerator in Settings / IncreaseContextSheet.
  void clearCeiling(String modelId) {
    _ensureLoaded();
    if (_ceilings.remove(modelId) != null) {
      _persistSync();
    }
  }

  static int _kvRank(KvCacheType type) => switch (type) {
        KvCacheType.q4_0 => 0,
        KvCacheType.q8_0 => 1,
        _ => 2,
      };
}
