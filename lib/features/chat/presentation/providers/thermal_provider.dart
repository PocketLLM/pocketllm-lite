import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/thermal_guard.dart';

/// Current thermal level while an on-device reply is being generated. The
/// chat screen shows a notice when it is [ThermalLevel.warm].
class ThermalLevelNotifier extends Notifier<ThermalLevel> {
  @override
  ThermalLevel build() => ThermalLevel.cool;

  void set(ThermalLevel level) => state = level;
}

final thermalLevelProvider =
    NotifierProvider<ThermalLevelNotifier, ThermalLevel>(
  ThermalLevelNotifier.new,
);
