import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/build_config.dart';
import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/intent_action_service.dart';
import '../../../../services/local_app_connector_service.dart';
import '../../../../services/tool_permission_store.dart';

Future<void> showAppConnectorSheet(
  BuildContext context, {
  required ResolvedAppInfo app,
  required LocalAppConnectorService connectors,
  required ToolPermissionStore store,
  required VoidCallback onChanged,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (sheetContext) => _AppConnectorSheet(
      initialApp: app,
      connectors: connectors,
      store: store,
      onChanged: onChanged,
    ),
  );
}

class _AppConnectorSheet extends StatefulWidget {
  const _AppConnectorSheet({
    required this.initialApp,
    required this.connectors,
    required this.store,
    required this.onChanged,
  });

  final ResolvedAppInfo initialApp;
  final LocalAppConnectorService connectors;
  final ToolPermissionStore store;
  final VoidCallback onChanged;

  @override
  State<_AppConnectorSheet> createState() => _AppConnectorSheetState();
}

class _AppConnectorSheetState extends State<_AppConnectorSheet> {
  late ResolvedAppInfo _app = widget.initialApp;
  bool _requesting = false;

  List<String> _requiredAndroidPermissions() {
    switch (_app.connectorId) {
      case AppConnectorId.calendar:
        return const [
          'android.permission.READ_CALENDAR',
          'android.permission.WRITE_CALENDAR',
        ];
      case AppConnectorId.contacts:
        return const ['android.permission.READ_CONTACTS'];
      case AppConnectorId.sms:
        return const [
          'android.permission.READ_SMS',
          'android.permission.SEND_SMS',
        ];
      case AppConnectorId.notifications:
        return const ['android.permission.POST_NOTIFICATIONS'];
      default:
        return const [];
    }
  }

  Future<void> _grantPermissions() async {
    final perms = _requiredAndroidPermissions();
    if (perms.isEmpty) return;
    setState(() => _requesting = true);
    try {
      await widget.connectors.requestPermissions(perms);
      final updated = widget.connectors.getCachedApp(_app.connectorId);
      if (mounted && updated != null) {
        setState(() => _app = updated);
      }
      widget.onChanged();
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final requiredPerms = _requiredAndroidPermissions();
    final capabilities = _capabilitiesFor(_app.connectorId);
    final primaryToolId = _primaryToolIdFor(_app.connectorId);
    final currentPolicy = primaryToolId != null
        ? widget.store.policyFor(primaryToolId)
        : ToolExecutionPolicy.askBeforeRunning;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (_app.iconPng != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      _app.iconPng!,
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _fallbackIconFor(_app.connectorId),
                      size: 22,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _app.displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_app.packageName != null)
                        Text(
                          _app.packageName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                AppConnectorStatusPill(
                    status: _app.status, label: _app.statusLabel),
              ],
            ),
            if (_app.status == AppPermissionStatus.restricted) ...[
              const SizedBox(height: 16),
              _RestrictedSettingsGuideCard(
                onOpenAppInfo: () => widget.connectors.openAppSettings(),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Capabilities',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < capabilities.length; i++) ...[
                    LiquidGlassToggleListTile(
                      title: Text(capabilities[i].title),
                      preset: LiquidGlassTogglePreset.snappy,
                      value: widget.store.isToolEnabled(capabilities[i].toolId),
                      onChanged: (value) async {
                        HapticFeedback.selectionClick();
                        await widget.store.setAppCapabilityEnabled(
                          capabilities[i].capKey,
                          value,
                        );
                        setState(() {});
                        widget.onChanged();
                      },
                    ),
                    if (i < capabilities.length - 1)
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: colors.outlineVariant.withValues(alpha: 0.3),
                      ),
                  ],
                ],
              ),
            ),
            if (primaryToolId != null) ...[
              const SizedBox(height: 18),
              Text(
                'Default execution policy',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              PocketGlassSegmentedControl<ToolExecutionPolicy>(
                selected: currentPolicy == ToolExecutionPolicy.autoRun
                    ? ToolExecutionPolicy.autoRun
                    : ToolExecutionPolicy.askBeforeRunning,
                height: 44,
                options: const [
                  PocketSegmentOption(
                    value: ToolExecutionPolicy.autoRun,
                    label: 'Auto-run',
                  ),
                  PocketSegmentOption(
                    value: ToolExecutionPolicy.askBeforeRunning,
                    label: 'Confirm card',
                  ),
                ],
                onChanged: (policy) async {
                  HapticFeedback.selectionClick();
                  for (final cap in capabilities) {
                    if (widget.store.isToolEnabled(cap.toolId)) {
                      await widget.store.setPolicyFor(cap.toolId, policy);
                    }
                  }
                  setState(() {});
                  widget.onChanged();
                },
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                if (requiredPerms.isNotEmpty) ...[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _requesting ? null : _grantPermissions,
                      icon: const Icon(LucideIcons.shieldCheck, size: 18),
                      label: Text(
                          _requesting ? 'Requesting...' : 'Grant Permission'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      widget.connectors.openAppSettings();
                    },
                    icon: const Icon(LucideIcons.externalLink, size: 18),
                    label: const Text('Android App Info'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _primaryToolIdFor(String connectorId) {
    switch (connectorId) {
      case AppConnectorId.calendar:
        return 'create_calendar_event';
      case AppConnectorId.sms:
        return 'draft_sms';
      case AppConnectorId.clock:
        return IntentToolCatalog.setAlarm;
      case AppConnectorId.contacts:
        return 'search_contacts';
      case AppConnectorId.email:
        return 'draft_email';
      case AppConnectorId.maps:
        return IntentToolCatalog.searchMaps;
      case AppConnectorId.phone:
        return IntentToolCatalog.dialNumber;
      case AppConnectorId.notifications:
        return 'reminders';
      default:
        return null;
    }
  }

  List<({String capKey, String toolId, String title, String subtitle})>
      _capabilitiesFor(String connectorId) {
    switch (connectorId) {
      case AppConnectorId.calendar:
        return const [
          (
            capKey: AppCapabilityKeys.calendarRead,
            toolId: 'list_calendar_events',
            title: 'Read Events',
            subtitle: 'Query upcoming calendar events offline',
          ),
          (
            capKey: AppCapabilityKeys.calendarWrite,
            toolId: 'create_calendar_event',
            title: 'Create & Edit Events',
            subtitle: 'Insert events after confirmation',
          ),
        ];
      case AppConnectorId.sms:
        if (BuildConfig.isPlayBuild) {
          // The Play build has no READ_SMS/SEND_SMS; drafting needs neither.
          return const [
            (
              capKey: AppCapabilityKeys.smsDraft,
              toolId: 'draft_sms',
              title: 'Draft via SMS App (Zero Permissions)',
              subtitle: 'Opens your Messages app with draft filled in',
            ),
          ];
        }
        return const [
          (
            capKey: AppCapabilityKeys.smsDraft,
            toolId: 'draft_sms',
            title: 'Draft via SMS App (Zero Permissions)',
            subtitle: 'Opens your Messages app with draft filled in',
          ),
          (
            capKey: AppCapabilityKeys.smsRead,
            toolId: 'read_sms',
            title: 'Direct Read SMS (Opt-In)',
            subtitle: 'Read top 5 recent inbox texts (requires READ_SMS)',
          ),
          (
            capKey: AppCapabilityKeys.smsSend,
            toolId: 'send_sms',
            title: 'Direct Send SMS (Opt-In)',
            subtitle: 'Send after inline confirmation (requires SEND_SMS)',
          ),
        ];
      case AppConnectorId.clock:
        return const [
          (
            capKey: AppCapabilityKeys.clockAlarm,
            toolId: IntentToolCatalog.setAlarm,
            title: 'Set Alarms',
            subtitle: 'Open Clock with alarm details pre-filled',
          ),
          (
            capKey: AppCapabilityKeys.clockTimer,
            toolId: IntentToolCatalog.setTimer,
            title: 'Set Timers',
            subtitle: 'Open Clock with countdown timer ready',
          ),
        ];
      case AppConnectorId.contacts:
        return const [
          (
            capKey: AppCapabilityKeys.contactsRead,
            toolId: 'search_contacts',
            title: 'Search Contacts',
            subtitle: 'Read-only lookup capped at 5 matching contacts',
          ),
        ];
      case AppConnectorId.email:
        return const [
          (
            capKey: AppCapabilityKeys.emailDraft,
            toolId: 'draft_email',
            title: 'Compose Email Draft',
            subtitle: 'Opens your email client; never sends silently',
          ),
        ];
      case AppConnectorId.maps:
        return const [
          (
            capKey: AppCapabilityKeys.mapsSearch,
            toolId: IntentToolCatalog.searchMaps,
            title: 'Search Maps',
            subtitle: 'Opens your maps app for a place or address',
          ),
        ];
      case AppConnectorId.phone:
        return const [
          (
            capKey: AppCapabilityKeys.phoneDial,
            toolId: IntentToolCatalog.dialNumber,
            title: 'Open Dialer',
            subtitle: 'Fills in a number without placing the call',
          ),
        ];
      case AppConnectorId.notifications:
        return const [
          (
            capKey: AppCapabilityKeys.notificationsSchedule,
            toolId: 'reminders',
            title: 'Schedule Local Reminders',
            subtitle: 'Create offline reminder notifications',
          ),
        ];
      default:
        return const [];
    }
  }

  IconData _fallbackIconFor(String connectorId) {
    switch (connectorId) {
      case AppConnectorId.calendar:
        return LucideIcons.calendar;
      case AppConnectorId.sms:
        return LucideIcons.messageSquare;
      case AppConnectorId.clock:
        return LucideIcons.alarmClock;
      case AppConnectorId.contacts:
        return LucideIcons.users;
      case AppConnectorId.email:
        return LucideIcons.mail;
      case AppConnectorId.maps:
        return LucideIcons.mapPin;
      case AppConnectorId.phone:
        return LucideIcons.phone;
      case AppConnectorId.notifications:
        return LucideIcons.bellRing;
      default:
        return LucideIcons.appWindow;
    }
  }
}

class _RestrictedSettingsGuideCard extends StatelessWidget {
  const _RestrictedSettingsGuideCard({required this.onOpenAppInfo});

  final VoidCallback onOpenAppInfo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.errorContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.error.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.lockKeyhole, size: 18, color: colors.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Android Restricted Settings (Sideloaded APK)',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onErrorContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '1. Tap "Open App Info" below\n'
            '2. Tap the ⋮ menu (or scroll to the bottom on HyperOS/MIUI)\n'
            '3. Tap "Allow restricted settings", then return here',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onErrorContainer,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: onOpenAppInfo,
            icon: const Icon(LucideIcons.externalLink, size: 16),
            label: const Text('Open App Info'),
          ),
        ],
      ),
    );
  }
}

class AppConnectorStatusPill extends StatelessWidget {
  const AppConnectorStatusPill({
    super.key,
    required this.status,
    required this.label,
  });

  final AppPermissionStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (bg, fg) = switch (status) {
      AppPermissionStatus.granted => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      AppPermissionStatus.draftOnly => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      AppPermissionStatus.needsPermission => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      AppPermissionStatus.restricted => (
          colors.errorContainer,
          colors.onErrorContainer,
        ),
      AppPermissionStatus.unavailable => (
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
