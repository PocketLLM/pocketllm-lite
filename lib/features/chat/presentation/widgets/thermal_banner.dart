import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design_system/design_system.dart';
import '../../../../services/thermal_guard.dart';
import '../providers/thermal_provider.dart';

/// A calm notice shown while the phone is warm during an on-device reply.
class ThermalBanner extends ConsumerWidget {
  const ThermalBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(thermalLevelProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: level == ThermalLevel.cool
          ? const SizedBox.shrink()
          : const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: AppBanner(
                kind: AppBannerKind.warning,
                icon: AppIcons.thermometer,
                message: thermalWarmNotice,
                liveRegion: true,
              ),
            ),
    );
  }
}
