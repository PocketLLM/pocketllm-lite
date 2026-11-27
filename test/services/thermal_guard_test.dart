import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/thermal_guard.dart';

void main() {
  test('maps Android thermal states to levels', () {
    expect(thermalLevelFor(null), ThermalLevel.cool);
    expect(thermalLevelFor('none'), ThermalLevel.cool);
    expect(thermalLevelFor('light'), ThermalLevel.cool);
    expect(thermalLevelFor('unknown'), ThermalLevel.cool);
    expect(thermalLevelFor('moderate'), ThermalLevel.warm);
    for (final hot in ['severe', 'critical', 'emergency', 'shutdown']) {
      expect(thermalLevelFor(hot), ThermalLevel.hot, reason: hot);
    }
  });

  test('reports changes once and stops generation once when hot', () async {
    final states = <String?>['none', 'moderate', 'severe', 'severe', 'light'];
    var i = 0;
    final levels = <ThermalLevel>[];
    var hotCalls = 0;
    final watcher = ThermalWatcher(
      readState: () async => states[i++],
      onLevel: levels.add,
      onHot: () => hotCalls++,
    );
    for (var n = 0; n < states.length; n++) {
      await watcher.tick();
    }
    expect(levels, [
      ThermalLevel.warm,
      ThermalLevel.hot,
      ThermalLevel.cool,
    ]);
    expect(hotCalls, 1, reason: 'the stop callback fires once per watch');
  });

  test('a failing read never throws or reports a level', () async {
    final levels = <ThermalLevel>[];
    final watcher = ThermalWatcher(
      readState: () async => throw StateError('no sensor'),
      onLevel: levels.add,
    );
    await watcher.tick();
    expect(levels, isEmpty);
  });

  test('stop clears a warm banner', () async {
    final levels = <ThermalLevel>[];
    final watcher = ThermalWatcher(
      readState: () async => 'moderate',
      onLevel: levels.add,
    );
    await watcher.tick();
    watcher.stop();
    expect(levels, [ThermalLevel.warm, ThermalLevel.cool]);
  });
}
