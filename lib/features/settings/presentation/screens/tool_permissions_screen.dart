import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/intent_action_service.dart';
import '../../../../services/tool_permission_store.dart';

/// Lets the person decide which optional tools a model may propose. Tools
/// that open other apps start switched off, and each use still asks for
/// confirmation showing the exact values.
class ToolPermissionsScreen extends ConsumerStatefulWidget {
  const ToolPermissionsScreen({super.key});

  @override
  ConsumerState<ToolPermissionsScreen> createState() =>
      _ToolPermissionsScreenState();
}

class _ToolPermissionsScreenState extends ConsumerState<ToolPermissionsScreen> {
  late final ToolPermissionStore _store;

  @override
  void initState() {
    super.initState();
    _store = ToolPermissionStore(ref.read(storageServiceProvider));
  }

  static final _icons = {
    IntentToolCatalog.setTimer: AppIcons.timer,
    IntentToolCatalog.setAlarm: AppIcons.alarm,
    IntentToolCatalog.searchMaps: AppIcons.globe,
    IntentToolCatalog.dialNumber: AppIcons.phone,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppPage(
      title: 'Tool permissions',
      subtitle: 'Choose what a model may ask to do',
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppBanner(
              message: 'These tools open another app for you to finish. They '
                  'are off until you turn them on. Even when on, every use '
                  'shows exactly what it will do and waits for your tap on '
                  'Confirm. Nothing is called, sent or saved silently.',
            ),
          ),
          AppSpacing.gapLg,
          AppGroup(
            children: [
              for (final name in IntentToolCatalog.names)
                AppListTile(
                  title: IntentToolCatalog.titles[name]!,
                  subtitle: IntentToolCatalog.descriptions[name],
                  icon: _icons[name],
                  trailing: Switch(
                    value: _store.isEnabled(name),
                    onChanged: (value) async {
                      await _store.setEnabled(name, value);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              'Built-in tools such as the calculator, notes and reminders are '
              'controlled by the Tools switch in chat settings.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
