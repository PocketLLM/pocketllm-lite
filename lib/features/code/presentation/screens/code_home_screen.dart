import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_tokens.dart';
import '../../../../core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import '../../../../design_system/design_system.dart';
import '../../../chat/presentation/widgets/pocket_glass_sidebar.dart';
import '../../domain/code_models.dart';
import '../../providers/code_providers.dart';
import '../widgets/background_tasks_sheet.dart';
import '../widgets/device_setup_sheet.dart';
import '../widgets/multi_terminal_sheet.dart';

/// Dedicated Code Mode landing page (`/code`), completely separate from normal
/// chat, styled with Blorple's Liquid Glass design system.
class CodeHomeScreen extends ConsumerStatefulWidget {
  const CodeHomeScreen({super.key});

  @override
  ConsumerState<CodeHomeScreen> createState() => _CodeHomeScreenState();
}

class _CodeHomeScreenState extends ConsumerState<CodeHomeScreen> {
  final LiquidGlassSidebarController _sidebarController =
      LiquidGlassSidebarController();
  final PocketSidebarFilterController _sidebarFilterController =
      PocketSidebarFilterController();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _sidebarController.dispose();
    _sidebarFilterController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _startNewSession() {
    HapticFeedback.selectionClick();
    final created = ref.read(codeSessionsProvider.notifier).createNewSession();
    context.push('/code/session/${created.id}');
  }

  void _openTerminalForActiveDevice() {
    final device = ref.read(codeDevicesProvider).activeDevice;
    if (device == null) {
      showConnectDeviceSheet(context, ref);
      return;
    }
    showMultiTerminalSheet(context, device: device);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final devicesState = ref.watch(codeDevicesProvider);
    final sessionsState = ref.watch(codeSessionsProvider);
    final runningJobs = devicesState.runningJobsCount;

    final filteredSessions = sessionsState.sessions.where((s) {
      if (_query.isEmpty) return true;
      return s.title.toLowerCase().contains(_query);
    }).toList(growable: false);

    return LiquidGlassSidebarScaffold(
      controller: _sidebarController,
      sidebarHeader: PocketGlassSidebarHeader(
        controller: _sidebarController,
        filterController: _sidebarFilterController,
      ),
      sidebarBody: PocketGlassSidebarBody(
        controller: _sidebarController,
        filterController: _sidebarFilterController,
        isCodeActive: true,
      ),
      body: Scaffold(
        backgroundColor: colors.surface,
        extendBodyBehindAppBar: true,
        appBar: LiquidGlassDetachedAppBar(
          title: 'Code',
          leading: IconButton(
            tooltip: 'Sidebar',
            onPressed: () {
              HapticFeedback.selectionClick();
              _sidebarController.toggle();
            },
            icon: const Icon(LucideIcons.alignLeft, size: 19),
          ),
          actions: [
            IconButton(
              tooltip: _searching ? 'Close search' : 'Search sessions',
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _searching = !_searching;
                  if (!_searching) {
                    _searchCtrl.clear();
                    _query = '';
                  }
                });
              },
              icon: Icon(
                _searching ? LucideIcons.x : LucideIcons.search,
                size: 19,
              ),
            ),
            _TasksRingButton(
              runningCount: runningJobs,
              onTap: () => showBackgroundTasksSheet(
                context,
                onJumpToTerminal: (job) {
                  final dev = devicesState.devices
                      .where((d) => d.id == job.deviceId)
                      .firstOrNull;
                  if (dev != null) {
                    showMultiTerminalSheet(
                      context,
                      device: dev,
                      initialSessionId: job.sessionId,
                    );
                  }
                },
              ),
            ),
            GlassMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert_rounded),
              itemBuilder: (_) => [
                const GlassMenuItem(
                  value: 'tasks',
                  label: 'Background tasks',
                  icon: LucideIcons.layers,
                ),
                const GlassMenuItem(
                  value: 'terminal',
                  label: 'Terminals',
                  icon: LucideIcons.terminal,
                ),
                const GlassMenuItem(
                  value: 'refresh',
                  label: 'Refresh devices',
                  icon: LucideIcons.refreshCw,
                ),
                const GlassMenuItem(
                  value: 'guide',
                  label: 'Code Mode Guide',
                  icon: LucideIcons.info,
                ),
                const GlassMenuItem.divider(),
                const GlassMenuItem(
                  value: 'settings',
                  label: 'Settings',
                  icon: LucideIcons.settings,
                ),
              ],
              onSelected: (value) {
                switch (value) {
                  case 'tasks':
                    showBackgroundTasksSheet(context);
                  case 'terminal':
                    _openTerminalForActiveDevice();
                  case 'refresh':
                    ref.read(codeDevicesProvider.notifier).refreshAll();
                  case 'guide':
                    context.push('/code/docs');
                  case 'settings':
                    context.push('/settings');
                }
              },
            ),
          ],
        ),
        floatingActionButton: GlassPanel(
          radius: 999,
          density: GlassDensity.regular,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _startNewSession,
              child: const SizedBox(
                width: 58,
                height: 58,
                child: Icon(Icons.add_rounded, size: 28),
              ),
            ),
          ),
        ),
        body: Padding(
          padding: EdgeInsets.only(
            top: LiquidGlassDetachedAppBar.bodyInset(context) + 6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_searching)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    onChanged: (v) =>
                        setState(() => _query = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search sessions…',
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      filled: true,
                      fillColor:
                          colors.surfaceContainerHighest.withValues(alpha: 0.5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                  child: GlassPanel(
                    radius: 28,
                    density: GlassDensity.thin,
                    shadow: false,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 96),
                      children: [
                        // Devices section
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Devices',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Connect device',
                              onPressed: () =>
                                  showConnectDeviceSheet(context, ref),
                              icon: const Icon(Icons.add_rounded, size: 22),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (devicesState.devices.isEmpty)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _DevicePill(
                              name: 'Connect Termux / Linux',
                              connected: false,
                              icon: LucideIcons.plus,
                              onTap: () => showConnectDeviceSheet(context, ref),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final device in devicesState.devices)
                                _DevicePill(
                                  name: device.name,
                                  connected: device.isConnected,
                                  selected: device.id ==
                                      devicesState.activeDevice?.id,
                                  icon:
                                      device.backend == ShellBackendType.termux
                                          ? LucideIcons.smartphone
                                          : device.backend ==
                                                  ShellBackendType.avfLinux
                                              ? LucideIcons.cpu
                                              : LucideIcons.laptop,
                                  onTap: () => showDevicePickerSheet(
                                    context,
                                    ref,
                                    selectedDeviceId: device.id,
                                  ),
                                ),
                            ],
                          ),

                        const SizedBox(height: 24),

                        // Recent sessions section
                        Text(
                          'Recent sessions',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),

                        if (filteredSessions.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    LucideIcons.codeXml,
                                    size: 30,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _query.isNotEmpty
                                        ? 'No matching sessions'
                                        : 'No code sessions yet',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          for (final session in filteredSessions) ...[
                            _SessionListTile(
                              session: session,
                              device: devicesState.devices
                                  .where((d) => d.id == session.deviceId)
                                  .firstOrNull,
                              isDark: isDark,
                              tokens: tokens,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(codeSessionsProvider.notifier)
                                    .openSession(session.id);
                                context.push('/code/session/${session.id}');
                              },
                              onDelete: () {
                                ref
                                    .read(codeSessionsProvider.notifier)
                                    .deleteSession(session.id);
                              },
                            ),
                            const SizedBox(height: 8),
                          ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DevicePill extends StatelessWidget {
  const _DevicePill({
    required this.name,
    required this.connected,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String name;
  final bool connected;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: selected
          ? colors.surfaceBright.withValues(alpha: isDark ? 0.14 : 0.92)
          : colors.surfaceBright.withValues(alpha: isDark ? 0.08 : 0.65),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? colors.onSurface.withValues(alpha: 0.28)
              : colors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 17, color: colors.onSurface),
                  if (connected)
                    Positioned(
                      right: -3,
                      top: -3,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: tokens.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 9),
              Text(
                name,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionListTile extends StatelessWidget {
  const _SessionListTile({
    required this.session,
    required this.device,
    required this.isDark,
    required this.tokens,
    required this.onTap,
    required this.onDelete,
  });

  final CodeSession session;
  final BridgeDevice? device;
  final bool isDark;
  final PocketDesignTokens tokens;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final meta = <String>[
      if (session.status == 'running') 'Running',
      if (session.status == 'stopped') 'Stopped',
      if (device != null) device!.name else 'No device',
      session.permissionMode.title,
    ].join(' · ');

    return Material(
      color: colors.surfaceBright.withValues(alpha: isDark ? 0.06 : 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: () {
          HapticFeedback.mediumImpact();
          showGlassDialog<void>(
            context: context,
            builder: (ctx) => GlassDialog(
              icon: LucideIcons.trash2,
              iconTone: GlassIconTone.destructive,
              title: 'Delete session?',
              content: Text(session.title),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onDelete();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ),
                  child: const Text('Delete'),
                ),
              ],
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                session.status == 'running'
                    ? LucideIcons.loader
                    : session.status == 'stopped'
                        ? LucideIcons.triangleAlert
                        : LucideIcons.circleDot,
                size: 16,
                color: session.status == 'running'
                    ? tokens.accent
                    : colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TasksRingButton extends StatelessWidget {
  const _TasksRingButton({
    required this.runningCount,
    required this.onTap,
  });

  final int runningCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tokens = PocketDesignTokens.of(context);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        IconButton(
          tooltip: 'Background tasks',
          onPressed: onTap,
          icon: runningCount > 0
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: colors.onSurface,
                  ),
                )
              : Icon(
                  LucideIcons.layers,
                  size: 19,
                  color: colors.onSurface,
                ),
        ),
        if (runningCount > 0)
          Positioned(
            right: 4,
            top: 4,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: tokens.success,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$runningCount',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
