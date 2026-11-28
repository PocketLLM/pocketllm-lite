import 'dart:io';

import 'package:flutter/services.dart';

/// Live date, time, hardware, thermal, and network snapshot collected without
/// runtime permission dialogs.
class DeviceTelemetrySnapshot {
  final String isoDate;
  final String weekday;
  final String time24;
  final String timezoneName;
  final String utcOffset;
  final int epochMs;
  final String deviceModel;
  final String androidVersion;
  final int sdkInt;
  final String primaryAbi;
  final int? ramAvailBytes;
  final int? ramTotalBytes;
  final bool lowMemory;
  final int? storageAvailBytes;
  final int? storageTotalBytes;
  final int? batteryPct;
  final bool? isCharging;
  final double? batteryTempC;
  final bool powerSaveMode;
  final String thermalStatus;
  final String networkTransport;

  const DeviceTelemetrySnapshot({
    required this.isoDate,
    required this.weekday,
    required this.time24,
    required this.timezoneName,
    required this.utcOffset,
    required this.epochMs,
    required this.deviceModel,
    required this.androidVersion,
    required this.sdkInt,
    required this.primaryAbi,
    this.ramAvailBytes,
    this.ramTotalBytes,
    this.lowMemory = false,
    this.storageAvailBytes,
    this.storageTotalBytes,
    this.batteryPct,
    this.isCharging,
    this.batteryTempC,
    this.powerSaveMode = false,
    this.thermalStatus = 'UNKNOWN',
    this.networkTransport = 'none',
  });

  factory DeviceTelemetrySnapshot.fromMap(
    Map<String, dynamic> map, {
    DateTime? fallbackNow,
  }) {
    final now = fallbackNow ?? DateTime.now();
    final fallback = DeviceTelemetrySnapshot.fallback(now: now);
    int? asInt(dynamic v) => v is num ? v.toInt() : null;
    double? asDouble(dynamic v) => v is num ? v.toDouble() : null;
    String asStr(dynamic v, String def) =>
        v is String && v.trim().isNotEmpty ? v.trim() : def;

    return DeviceTelemetrySnapshot(
      isoDate: asStr(map['isoDate'], fallback.isoDate),
      weekday: asStr(map['weekday'], fallback.weekday),
      time24: asStr(map['time24'], fallback.time24),
      timezoneName: asStr(map['timezoneName'], fallback.timezoneName),
      utcOffset: asStr(map['utcOffset'], fallback.utcOffset),
      epochMs: asInt(map['epochMs']) ?? fallback.epochMs,
      deviceModel: asStr(map['deviceModel'], fallback.deviceModel),
      androidVersion: asStr(map['androidVersion'], fallback.androidVersion),
      sdkInt: asInt(map['sdkInt']) ?? fallback.sdkInt,
      primaryAbi: asStr(map['primaryAbi'], fallback.primaryAbi),
      ramAvailBytes: asInt(map['ramAvailBytes']),
      ramTotalBytes: asInt(map['ramTotalBytes']),
      lowMemory: map['lowMemory'] == true,
      storageAvailBytes: asInt(map['storageAvailBytes']),
      storageTotalBytes: asInt(map['storageTotalBytes']),
      batteryPct: asInt(map['batteryPct']),
      isCharging: map['isCharging'] is bool ? map['isCharging'] as bool : null,
      batteryTempC: asDouble(map['batteryTempC']),
      powerSaveMode: map['powerSaveMode'] == true,
      thermalStatus: asStr(map['thermalStatus'], 'UNKNOWN'),
      networkTransport: asStr(map['networkTransport'], 'none'),
    );
  }

  factory DeviceTelemetrySnapshot.fallback({DateTime? now}) {
    final dt = now ?? DateTime.now();
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final isoDate =
        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    final time24 =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
    final offsetMin = dt.timeZoneOffset.inMinutes;
    final sign = offsetMin >= 0 ? '+' : '-';
    final absMin = offsetMin.abs();
    final offH = (absMin ~/ 60).toString().padLeft(2, '0');
    final offM = (absMin % 60).toString().padLeft(2, '0');

    return DeviceTelemetrySnapshot(
      isoDate: isoDate,
      weekday: weekdays[dt.weekday - 1],
      time24: time24,
      timezoneName: dt.timeZoneName,
      utcOffset: '$sign$offH:$offM',
      epochMs: dt.millisecondsSinceEpoch,
      deviceModel: Platform.operatingSystem,
      androidVersion: Platform.operatingSystemVersion,
      sdkInt: 0,
      primaryAbi: 'unknown',
    );
  }

  /// Ephemeral runtime header attached to the latest user turn so system
  /// prompts stay static for on-device KV prefix caching.
  String formatRuntimeContext({required bool strictOffline}) {
    final shortTime = time24.length >= 5 ? time24.substring(0, 5) : time24;
    final tzLabel = timezoneName.isEmpty
        ? 'UTC$utcOffset'
        : '$timezoneName (UTC$utcOffset)';
    final batPart = batteryPct != null && batteryPct! >= 0
        ? '$batteryPct% (${isCharging == true ? 'charging' : 'discharging'}, '
            '${(batteryTempC ?? 0).toStringAsFixed(1)}°C, '
            'power_saver=$powerSaveMode)'
        : 'unavailable (power_saver=$powerSaveMode)';

    String fmtGb(int? bytes) =>
        bytes == null ? '?' : (bytes / (1024 * 1024 * 1024)).toStringAsFixed(1);

    final ramLine = ramTotalBytes != null
        ? '${fmtGb(ramAvailBytes)} GB free / ${fmtGb(ramTotalBytes)} GB total '
            '(low_memory=$lowMemory)'
        : 'unavailable';
    final storageLine = storageTotalBytes != null
        ? '${fmtGb(storageAvailBytes)} GB free / ${fmtGb(storageTotalBytes)} GB total'
        : 'unavailable';
    final deviceLine = sdkInt > 0
        ? '$deviceModel / Android $androidVersion ($primaryAbi)'
        : deviceModel;

    return '[RUNTIME_CONTEXT]\n'
        'date: $isoDate ($weekday)\n'
        'time: $shortTime $tzLabel\n'
        'device: $deviceLine\n'
        'battery: $batPart\n'
        'thermal: $thermalStatus\n'
        'ram: $ramLine\n'
        'storage: $storageLine\n'
        'network: $networkTransport (strict_offline=$strictOffline)\n'
        '[/RUNTIME_CONTEXT]';
  }

  Map<String, dynamic> toJson() => {
        'isoDate': isoDate,
        'weekday': weekday,
        'time24': time24,
        'timezoneName': timezoneName,
        'utcOffset': utcOffset,
        'epochMs': epochMs,
        'deviceModel': deviceModel,
        'androidVersion': androidVersion,
        'sdkInt': sdkInt,
        'primaryAbi': primaryAbi,
        'ramAvailBytes': ramAvailBytes,
        'ramTotalBytes': ramTotalBytes,
        'lowMemory': lowMemory,
        'storageAvailBytes': storageAvailBytes,
        'storageTotalBytes': storageTotalBytes,
        'batteryPct': batteryPct,
        'isCharging': isCharging,
        'batteryTempC': batteryTempC,
        'powerSaveMode': powerSaveMode,
        'thermalStatus': thermalStatus,
        'networkTransport': networkTransport,
      };
}

typedef TelemetryProbe = Future<Map<String, dynamic>> Function();

class DeviceTelemetryService {
  static const _channel = MethodChannel('pocketllm_lite/connectors');

  final TelemetryProbe _probe;

  DeviceTelemetryService({TelemetryProbe? probe})
      : _probe = probe ?? _defaultProbe;

  static Future<Map<String, dynamic>> _defaultProbe() async {
    if (!Platform.isAndroid) return const {};
    try {
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('getTelemetry');
      return raw ?? const {};
    } on MissingPluginException {
      return const {};
    } on PlatformException {
      return const {};
    }
  }

  Future<DeviceTelemetrySnapshot> collect() async {
    final map = await _probe();
    if (map.isEmpty) return DeviceTelemetrySnapshot.fallback();
    return DeviceTelemetrySnapshot.fromMap(map);
  }
}
