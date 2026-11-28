import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/device_telemetry_service.dart';
import '../../../../services/local_app_connector_service.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/tool_permission_store.dart';
import '../widgets/app_connector_sheet.dart';
import '../widgets/tool_detail_sheet.dart';

class ToolPermissionsScreen extends ConsumerStatefulWidget {
  const ToolPermissionsScreen({super.key});

  @override
  ConsumerState<ToolPermissionsScreen> createState() =>
      _ToolPermissionsScreenState();
}

class _ToolPermissionsScreenState extends ConsumerState<ToolPermissionsScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );
  late final ToolPermissionStore _store;
  DeviceTelemetrySnapshot? _telemetrySnapshot;
  bool _loadingApps = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store = ToolPermissionStore(ref.read(storageServiceProvider));
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final connectors = ref.read(localAppConnectorServiceProvider);
    final telemetry = ref.read(deviceTelemetryServiceProvider);
    await Future.wait([
      connectors.resolveAllApps(forceRefresh: true),
      telemetry.collect().then((snap) {
        if (mounted) setState(() => _telemetrySnapshot = snap);
      }),
    ]);
    if (mounted) setState(() => _loadingApps = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(localAppConnectorServiceProvider).refreshPermissions().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connectors = ref.watch(localAppConnectorServiceProvider);
    final strictOffline = NetworkPolicyService().isStrictOfflineMode;
    final activeTools = _store.activeToolCount(strictOffline: strictOffline);
    final grantedApps = connectors.grantedAppCount;

    return AppPage(
      title: 'Tools & Permissions',
      subtitle: 'Local tools, telemetry, and device app connectors',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                _GlobalStatusBar(
                  activeTools: activeTools,
                  grantedApps: grantedApps,
                  strictOffline: strictOffline,
                  onTapOffline: () => context.push('/settings/privacy-network'),
                ),
                const SizedBox(height: 12),
                _SegmentedTabSwitcher(
                  controller: _tabController,
                  labels: const ['Tools', 'App Permissions'],
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _ToolsTab(
                  store: _store,
                  telemetrySnapshot: _telemetrySnapshot,
                  strictOffline: strictOffline,
                  connectors: connectors,
                  onChanged: () => setState(() {}),
                ),
                _AppPermissionsTab(
                  connectors: connectors,
                  store: _store,
                  loading: _loadingApps,
                  onChanged: () => setState(() {}),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlobalStatusBar extends StatelessWidget {
  const _GlobalStatusBar({
    required this.activeTools,
    required this.grantedApps,
    required this.strictOffline,
    required this.onTapOffline,
  });

  final int activeTools;
  final int grantedApps;
  final bool strictOffline;
  final VoidCallback onTapOffline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  '$activeTools active tools',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  '$grantedApps apps ready',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTapOffline,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: strictOffline
                    ? colors.primaryContainer
                    : colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    strictOffline ? LucideIcons.shieldCheck : LucideIcons.wifi,
                    size: 13,
                    color: strictOffline
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    strictOffline ? 'Strict Offline' : 'Network Allowed',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: strictOffline
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabSwitcher extends StatelessWidget {
  const _SegmentedTabSwitcher({
    required this.controller,
    required this.labels,
  });

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: AnimatedBuilder(
        animation: controller.animation ?? controller,
        builder: (context, _) {
          return Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.animateTo(i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: controller.index == i
                            ? colors.surface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        labels[i],
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: controller.index == i
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: controller.index == i
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ToolsTab extends ConsumerWidget {
  const _ToolsTab({
    required this.store,
    required this.telemetrySnapshot,
    required this.strictOffline,
    required this.connectors,
    required this.onChanged,
  });

  final ToolPermissionStore store;
  final DeviceTelemetrySnapshot? telemetrySnapshot;
  final bool strictOffline;
  final LocalAppConnectorService connectors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storage = ref.watch(storageServiceProvider);
    final personas = storage.getPersonas();

    List<ToolCatalogEntry> byCategory(ToolCategory cat) => ToolCatalog.entries
        .where((e) => e.category == cat)
        .toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
      children: [
        const M3SectionHeader(
          title: 'Context & Device',
          icon: LucideIcons.cpu,
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
        ),
        AppGroup(
          children: [
            _RuntimeContextTile(
              enabled: store.isRuntimeContextEnabled,
              snapshot: telemetrySnapshot,
              onToggle: (val) async {
                HapticFeedback.selectionClick();
                await store.setRuntimeContextEnabled(val);
                onChanged();
              },
            ),
            for (final entry in byCategory(ToolCategory.contextAndDevice))
              _ToolEntryTile(
                entry: entry,
                store: store,
                strictOffline: strictOffline,
                connectors: connectors,
                onTap: () => showToolDetailSheet(
                  context,
                  entry: entry,
                  store: store,
                  personas: personas,
                  connectors: connectors,
                  onChanged: onChanged,
                ),
                onToggle: (val) async {
                  HapticFeedback.selectionClick();
                  await store.setToolEnabled(entry.id, val);
                  onChanged();
                },
              ),
          ],
        ),
        const M3SectionHeader(
          title: 'Productivity & Knowledge',
          icon: LucideIcons.bookOpen,
        ),
        AppGroup(
          children: [
            for (final entry
                in byCategory(ToolCategory.productivityAndKnowledge))
              _ToolEntryTile(
                entry: entry,
                store: store,
                strictOffline: strictOffline,
                connectors: connectors,
                onTap: () => showToolDetailSheet(
                  context,
                  entry: entry,
                  store: store,
                  personas: personas,
                  connectors: connectors,
                  onChanged: onChanged,
                ),
                onToggle: (val) async {
                  HapticFeedback.selectionClick();
                  await store.setToolEnabled(entry.id, val);
                  onChanged();
                },
              ),
            ListTile(
              leading: Icon(LucideIcons.folderLock, color: colors.primary),
              title: const Text('Local Folder / Knowledge Vault'),
              subtitle: const Text(
                'Manage indexed local documents & offline RAG storage',
              ),
              trailing: const Icon(LucideIcons.chevronRight, size: 18),
              onTap: () => context.push('/document-manager'),
            ),
          ],
        ),
        const M3SectionHeader(
          title: 'Agents & Automation',
          icon: LucideIcons.sparkles,
        ),
        AppGroup(
          children: [
            for (final entry in byCategory(ToolCategory.agentsAndAutomation))
              _ToolEntryTile(
                entry: entry,
                store: store,
                strictOffline: strictOffline,
                connectors: connectors,
                onTap: () => showToolDetailSheet(
                  context,
                  entry: entry,
                  store: store,
                  personas: personas,
                  connectors: connectors,
                  onChanged: onChanged,
                ),
                onToggle: (val) async {
                  HapticFeedback.selectionClick();
                  await store.setToolEnabled(entry.id, val);
                  onChanged();
                },
              ),
          ],
        ),
        const M3SectionHeader(
          title: 'External & LAN',
          icon: LucideIcons.globe,
        ),
        AppGroup(
          children: [
            for (final entry in byCategory(ToolCategory.externalAndLan))
              _ToolEntryTile(
                entry: entry,
                store: store,
                strictOffline: strictOffline,
                connectors: connectors,
                onTap: () => showToolDetailSheet(
                  context,
                  entry: entry,
                  store: store,
                  personas: personas,
                  connectors: connectors,
                  onChanged: onChanged,
                ),
                onToggle: (val) async {
                  HapticFeedback.selectionClick();
                  await store.setToolEnabled(entry.id, val);
                  onChanged();
                },
              ),
            ListTile(
              leading: Icon(LucideIcons.server, color: colors.onSurfaceVariant),
              title: const Text('Local API / LAN Endpoints'),
              subtitle: Text(
                strictOffline
                    ? 'Loopback only · blocked externally by Strict Offline'
                    : 'Configure local Ollama & OpenAI-compatible hosts',
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'LAN',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              onTap: () => context.push('/settings/privacy-network'),
            ),
          ],
        ),
      ],
    );
  }
}

class _RuntimeContextTile extends StatelessWidget {
  const _RuntimeContextTile({
    required this.enabled,
    required this.snapshot,
    required this.onToggle,
  });

  final bool enabled;
  final DeviceTelemetrySnapshot? snapshot;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preview = snapshot == null
        ? 'Injects current date, time, RAM, storage, battery & thermal state per turn'
        : '${snapshot!.isoDate} · ${snapshot!.time24.substring(0, 5)} · '
            '${snapshot!.batteryPct ?? "?"}% battery · ${snapshot!.thermalStatus}';

    return LiquidGlassToggleListTile(
      secondary: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: colors.primaryContainer.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(LucideIcons.activity, size: 18, color: colors.primary),
      ),
      title: const Text(
        'Always-On Date, Time & Telemetry',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        preview,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      value: enabled,
      onChanged: onToggle,
    );
  }
}

class _ToolEntryTile extends StatelessWidget {
  const _ToolEntryTile({
    required this.entry,
    required this.store,
    required this.strictOffline,
    required this.connectors,
    required this.onTap,
    required this.onToggle,
  });

  final ToolCatalogEntry entry;
  final ToolPermissionStore store;
  final bool strictOffline;
  final LocalAppConnectorService connectors;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = store.isToolEnabled(entry.id);
    final blockedOffline = strictOffline && entry.requiresInternet;
    final app = entry.connectorId != null
        ? connectors.getCachedApp(entry.connectorId!)
        : null;
    final scopedCount = store.allowedPersonasFor(entry.id).length;

    return ListTile(
      onTap: onTap,
      leading: app?.iconPng != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                app!.iconPng!,
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            )
          : Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                _iconForTool(entry.id),
                size: 18,
                color: blockedOffline ? colors.error : colors.onSurfaceVariant,
              ),
            ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 6),
          _MiniBadge(
            label: blockedOffline
                ? 'Blocked'
                : switch (entry.networkBadge) {
                    ToolNetworkBadge.offline => 'Offline',
                    ToolNetworkBadge.lan => 'LAN',
                    ToolNetworkBadge.handoff => 'App',
                    ToolNetworkBadge.internet => 'Internet',
                  },
            error: blockedOffline,
          ),
        ],
      ),
      subtitle: Text(
        scopedCount > 0
            ? '${entry.description} · $scopedCount personas'
            : entry.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      trailing: LiquidGlassToggle(
        value: enabled && !blockedOffline,
        preset: LiquidGlassTogglePreset.snappy,
        style: LiquidGlassToggleStyle.compact,
        enabled: !blockedOffline,
        onChanged: blockedOffline ? null : onToggle,
      ),
    );
  }

  IconData _iconForTool(String id) {
    switch (id) {
      case 'device_telemetry':
      case 'system_info':
        return LucideIcons.cpu;
      case 'clipboard':
      case 'read_clipboard':
        return LucideIcons.clipboard;
      case 'calculator':
        return LucideIcons.calculator;
      case 'notes':
        return LucideIcons.notebookPen;
      case 'reminders':
        return LucideIcons.bellRing;
      case 'local_rag_search':
        return LucideIcons.bookOpen;
      case 'list_calendar_events':
      case 'create_calendar_event':
        return LucideIcons.calendar;
      case 'search_contacts':
        return LucideIcons.users;
      case 'handoff_persona':
        return LucideIcons.gitBranch;
      case 'set_timer':
      case 'set_alarm':
        return LucideIcons.alarmClock;
      case 'draft_sms':
      case 'read_sms':
      case 'send_sms':
        return LucideIcons.messageSquare;
      case 'draft_email':
        return LucideIcons.mail;
      case 'search_maps':
        return LucideIcons.mapPin;
      case 'dial_number':
        return LucideIcons.phone;
      default:
        return LucideIcons.globe;
    }
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, this.error = false});

  final String label;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: error ? colors.errorContainer : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 10,
          color: error ? colors.onErrorContainer : colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AppPermissionsTab extends StatelessWidget {
  const _AppPermissionsTab({
    required this.connectors,
    required this.store,
    required this.loading,
    required this.onChanged,
  });

  final LocalAppConnectorService connectors;
  final ToolPermissionStore store;
  final bool loading;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (loading && connectors.apps.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final orderedIds = AppConnectorId.all;

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: AppBanner(
            message: 'PocketLLM detects your phone\'s real default apps. '
                'Tap any app to configure read/write capabilities, grant OS '
                'permissions, or unlock Android Restricted Settings.',
          ),
        ),
        AppGroup(
          children: [
            for (final id in orderedIds)
              _buildAppRow(
                context,
                connectors.getCachedApp(id) ??
                    ResolvedAppInfo(
                      connectorId: id,
                      installed: false,
                    ),
                theme,
                colors,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildAppRow(
    BuildContext context,
    ResolvedAppInfo app,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return ListTile(
      onTap: () => showAppConnectorSheet(
        context,
        app: app,
        connectors: connectors,
        store: store,
        onChanged: onChanged,
      ),
      leading: app.iconPng != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                app.iconPng!,
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            )
          : Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                _fallbackIcon(app.connectorId),
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ),
      title: Text(
        app.displayName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        app.installed
            ? (app.displayName ==
                    ResolvedAppInfo.defaultLabelFor(app.connectorId)
                ? (app.packageName ?? 'Default app')
                : ResolvedAppInfo.defaultLabelFor(app.connectorId))
            : 'No app found for ${ResolvedAppInfo.defaultLabelFor(app.connectorId)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppConnectorStatusPill(status: app.status, label: app.statusLabel),
          const SizedBox(width: 4),
          Icon(
            LucideIcons.chevronRight,
            size: 16,
            color: colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  IconData _fallbackIcon(String connectorId) {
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
