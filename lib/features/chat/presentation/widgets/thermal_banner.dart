import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/pulso/pulso_icon.dart';
import '../../../../core/widgets/pulso/pulso_icon_data.g.dart';
import '../../../../services/thermal_guard.dart';
import '../providers/thermal_provider.dart';

/// A calm notice shown while the phone is warm during an on-device reply.
class ThermalBanner extends ConsumerWidget {
  const ThermalBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(thermalLevelProvider);
    final colors = Theme.of(context).colorScheme;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: level == ThermalLevel.cool
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Semantics(
                liveRegion: true,
                child: Material(
                  color: colors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        PulsoIcon(
                          PulsoIcons.thermometer,
                          size: 20,
                          color: colors.onTertiaryContainer,
                          playOnAppear: true,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            thermalWarmNotice,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: colors.onTertiaryContainer),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
