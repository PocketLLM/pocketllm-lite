import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';

class DeviceHardwareProfile {
  final double? totalRamGB;
  final double? availableRamGB;
  final String cpuArchitecture;
  final int cpuCores;
  final bool? hasGpuAcceleration;
  final double? availableStorageGB;
  final String? thermalState;
  final int? batteryLevel;
  final String? socModel;
  final String? socManufacturer;
  final String? deviceModel;

  const DeviceHardwareProfile({
    required this.totalRamGB,
    required this.availableRamGB,
    required this.cpuArchitecture,
    required this.cpuCores,
    required this.hasGpuAcceleration,
    required this.availableStorageGB,
    required this.thermalState,
    this.batteryLevel,
    this.socModel,
    this.socManufacturer,
    this.deviceModel,
  });

  bool get is64Bit {
    final lower = cpuArchitecture.toLowerCase();
    return lower.contains('64') || lower.contains('arm64');
  }

  /// Short human-readable processor descriptor, e.g. "Tensor G5 · 8-core".
  String get processorSummary {
    final soc = socModel?.trim();
    final primaryAbi = cpuArchitecture.split(',').first.trim();
    final chip =
        (soc != null && soc.isNotEmpty && soc.toLowerCase() != 'unknown')
            ? soc
            : primaryAbi;
    return '$chip · $cpuCores-core';
  }

  /// Concise one-line hardware summary for device-fit dialogs.
  String get hardwareSummary {
    final parts = <String>[];
    if (totalRamGB != null) {
      parts.add('${totalRamGB!.toStringAsFixed(1)} GB RAM');
    }
    if (availableRamGB != null) {
      parts.add('${availableRamGB!.toStringAsFixed(1)} GB free');
    }
    parts.add(processorSummary);
    return parts.join(' · ');
  }
}

abstract class DeviceHardwareProbe {
  Future<Map<String, dynamic>> read();
}

class MethodChannelDeviceProbe implements DeviceHardwareProbe {
  static const _channel = MethodChannel('pocketllm_lite/device');

  @override
  Future<Map<String, dynamic>> read() async {
    final result =
        await _channel.invokeMapMethod<String, dynamic>('getProfile');
    return result ?? const {};
  }
}

class DeviceSpecService {
  final DeviceHardwareProbe _probe;
  DeviceHardwareProfile? _cachedProfile;

  DeviceSpecService({DeviceHardwareProbe? probe})
      : _probe = probe ?? MethodChannelDeviceProbe();

  Future<DeviceHardwareProfile> getHardwareProfile(
      {bool refresh = false}) async {
    if (!refresh && _cachedProfile != null) return _cachedProfile!;
    Map<String, dynamic> values = const {};
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        values = await _probe.read();
      } on PlatformException {
        values = const {};
      } on MissingPluginException {
        values = const {};
      }
    }
    double? gib(dynamic bytes) => bytes is num && bytes >= 0
        ? bytes.toDouble() / (1024 * 1024 * 1024)
        : null;
    final profile = DeviceHardwareProfile(
      totalRamGB: gib(values['totalRamBytes']),
      availableRamGB: gib(values['availableRamBytes']),
      cpuArchitecture:
          values['cpuArchitecture'] as String? ?? Abi.current().toString(),
      cpuCores: values['cpuCores'] as int? ?? Platform.numberOfProcessors,
      hasGpuAcceleration: values['hasGpuAcceleration'] as bool?,
      availableStorageGB: gib(values['availableStorageBytes']),
      thermalState: values['thermalState'] as String?,
      batteryLevel: values['batteryLevel'] as int?,
      socModel: values['socModel'] as String?,
      socManufacturer: values['socManufacturer'] as String?,
      deviceModel: values['deviceModel'] as String?,
    );
    _cachedProfile = profile;
    return profile;
  }
}
