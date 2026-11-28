import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/device_telemetry_service.dart';

void main() {
  test('formats [RUNTIME_CONTEXT] block cleanly from native map', () async {
    final service = DeviceTelemetryService(
      probe: () async => {
        'isoDate': '2026-11-28',
        'weekday': 'Saturday',
        'time24': '02:58:12',
        'timezoneName': 'Europe/Berlin',
        'utcOffset': '+01:00',
        'epochMs': 1795831092000,
        'deviceModel': 'Google Pixel 10',
        'androidVersion': '16',
        'sdkInt': 36,
        'primaryAbi': 'arm64-v8a',
        'ramAvailBytes': (4.1 * 1024 * 1024 * 1024).round(),
        'ramTotalBytes': (12.0 * 1024 * 1024 * 1024).round(),
        'lowMemory': false,
        'storageAvailBytes': (48.2 * 1024 * 1024 * 1024).round(),
        'storageTotalBytes': (256.0 * 1024 * 1024 * 1024).round(),
        'batteryPct': 74,
        'isCharging': false,
        'batteryTempC': 31.2,
        'powerSaveMode': false,
        'thermalStatus': 'NONE',
        'networkTransport': 'wifi',
      },
    );

    final snap = await service.collect();
    final block = snap.formatRuntimeContext(strictOffline: true);

    expect(block, startsWith('[RUNTIME_CONTEXT]'));
    expect(block, endsWith('[/RUNTIME_CONTEXT]'));
    expect(block, contains('date: 2026-11-28 (Saturday)'));
    expect(block, contains('time: 02:58 Europe/Berlin (UTC+01:00)'));
    expect(block, contains('device: Google Pixel 10 / Android 16 (arm64-v8a)'));
    expect(
      block,
      contains('battery: 74% (discharging, 31.2°C, power_saver=false)'),
    );
    expect(block, contains('thermal: NONE'));
    expect(
        block, contains('ram: 4.1 GB free / 12.0 GB total (low_memory=false)'));
    expect(block, contains('storage: 48.2 GB free / 256.0 GB total'));
    expect(block, contains('network: wifi (strict_offline=true)'));
  });

  test('falls back gracefully when probe returns empty map', () async {
    final service = DeviceTelemetryService(probe: () async => const {});
    final snap = await service.collect();
    expect(snap.isoDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
    expect(snap.weekday, isNotEmpty);
    final block = snap.formatRuntimeContext(strictOffline: false);
    expect(block, contains('strict_offline=false'));
  });
}
