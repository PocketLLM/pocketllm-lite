import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_tokens.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../domain/code_models.dart';
import '../../providers/code_providers.dart';

const String blorpleSetupCommand =
    'curl -fsSL https://www.blorple.app/setup.sh -o ~/blorple-setup.sh && bash ~/blorple-setup.sh';

/// Bottom sheet listing all paired devices (matching ModelPickerChip's glass
/// style) plus an "+ Add device" action.
Future<String?> showDevicePickerSheet(
  BuildContext context,
  WidgetRef ref, {
  String? selectedDeviceId,
}) {
  return showGlassSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (sheetCtx) => _DevicePickerSheet(
      selectedDeviceId: selectedDeviceId,
    ),
  );
}

class _DevicePickerSheet extends ConsumerWidget {
  const _DevicePickerSheet({this.selectedDeviceId});

  final String? selectedDeviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final devicesState = ref.watch(codeDevicesProvider);
    final devices = devicesState.devices;
    final currentId = selectedDeviceId ?? devicesState.activeDevice?.id;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.74,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Devices',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref.read(codeDevicesProvider.notifier).refreshAll();
                  },
                  icon: const Icon(LucideIcons.refreshCw, size: 18),
                ),
                GlassCloseCircleButton(
                  tooltip: 'Close',
                  size: 38,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          if (devices.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
              child: Column(
                children: [
                  Icon(
                    LucideIcons.terminal,
                    size: 32,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No local shell connected',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                itemCount: devices.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final device = devices[index];
                  final isSelected = device.id == currentId;
                  final isDark = theme.brightness == Brightness.dark;
                  final dotColor =
                      device.isConnected ? tokens.success : tokens.warning;
                  final meta = <String>[
                    device.backend.shortLabel,
                    device.endpointLabel,
                    if (device.isConnected && device.latencyMs != null)
                      '${device.latencyMs} ms',
                    if (!device.isConnected) 'Offline',
                  ].join(' · ');

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark
                              ? colors.onSurface.withValues(alpha: 0.12)
                              : colors.surfaceBright.withValues(alpha: 0.92))
                          : colors.surfaceBright
                              .withValues(alpha: isDark ? 0.06 : 0.34),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isSelected
                            ? colors.onSurface
                                .withValues(alpha: isDark ? 0.32 : 0.18)
                            : colors.outlineVariant.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(22),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          ref
                              .read(codeDevicesProvider.notifier)
                              .selectActiveDevice(device.id);
                          Navigator.pop(context, device.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                          child: Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  LiquidGlassIconBadge(
                                    icon: device.backend ==
                                            ShellBackendType.termux
                                        ? LucideIcons.smartphone
                                        : device.backend ==
                                                ShellBackendType.avfLinux
                                            ? LucideIcons.cpu
                                            : LucideIcons.laptop,
                                    tone: GlassIconTone.neutral,
                                    size: 42,
                                  ),
                                  Positioned(
                                    right: -2,
                                    top: -2,
                                    child: Container(
                                      width: 11,
                                      height: 11,
                                      decoration: BoxDecoration(
                                        color: dotColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: colors.surface,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      device.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      meta,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove device',
                                icon: Icon(
                                  LucideIcons.trash2,
                                  size: 16,
                                  color: colors.onSurfaceVariant,
                                ),
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  ref
                                      .read(codeDevicesProvider.notifier)
                                      .removeDevice(device.id);
                                },
                              ),
                              if (isSelected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 20,
                                  color: colors.onSurface,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await showConnectDeviceSheet(context, ref);
                },
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add device'),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.onSurface,
                  foregroundColor: colors.surface,
                  minimumSize: const Size(0, 52),
                  shape: const StadiumBorder(),
                  textStyle: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Guided one-line setup & manual pairing sheet for Termux, Android Linux
/// Terminal (AVF), or a custom local/SSH bridge.
Future<BridgeDevice?> showConnectDeviceSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showGlassSheet<BridgeDevice>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (_) => const _ConnectDeviceSheet(),
  );
}

class _ConnectDeviceSheet extends ConsumerStatefulWidget {
  const _ConnectDeviceSheet();

  @override
  ConsumerState<_ConnectDeviceSheet> createState() =>
      _ConnectDeviceSheetState();
}

class _ConnectDeviceSheetState extends ConsumerState<_ConnectDeviceSheet> {
  ShellBackendType _backend = ShellBackendType.termux;
  bool _termuxInstalled = false;
  bool _showManual = false;
  bool _connecting = false;
  String? _error;

  final _nameCtrl = TextEditingController(text: 'Termux · This phone');
  final _hostCtrl = TextEditingController(text: '127.0.0.1');
  final _portCtrl = TextEditingController(text: '8765');
  final _tokenCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkTermux();
  }

  Future<void> _checkTermux() async {
    final installed =
        await ref.read(bridgePairingChannelProvider).isTermuxInstalled();
    if (mounted) setState(() => _termuxInstalled = installed);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  void _selectBackend(ShellBackendType next) {
    HapticFeedback.selectionClick();
    setState(() {
      _backend = next;
      _error = null;
      _nameCtrl.text = switch (next) {
        ShellBackendType.termux => 'Termux · This phone',
        ShellBackendType.avfLinux => 'Android Linux (AVF)',
        ShellBackendType.custom => 'Custom Bridge',
      };
      if (next == ShellBackendType.custom) {
        _showManual = true;
      }
    });
  }

  Future<void> _connectManual() async {
    final port = int.tryParse(_portCtrl.text.trim()) ?? 8765;
    final token = _tokenCtrl.text.trim();
    if (token.isEmpty) {
      setState(() => _error = 'Enter the Bearer token printed by the bridge.');
      return;
    }
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      final device = await ref.read(codeDevicesProvider.notifier).pairDevice(
            name: _nameCtrl.text.trim(),
            backend: _backend,
            host: _hostCtrl.text.trim(),
            port: port,
            token: token,
          );
      if (mounted) {
        Navigator.pop(context, device);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Connect shell',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'How it works',
                  child: Material(
                    color: colors.onSurface
                        .withValues(alpha: isDark ? 0.12 : 0.08),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final router = GoRouter.of(context);
                        Navigator.pop(context);
                        router.push('/code/docs');
                      },
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          LucideIcons.info,
                          size: 19,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GlassCloseCircleButton(
                  tooltip: 'Close',
                  size: 38,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Backend selector pills
            Row(
              children: [
                for (final type in ShellBackendType.values) ...[
                  Expanded(
                    child: _BackendChip(
                      label: type.shortLabel,
                      icon: switch (type) {
                        ShellBackendType.termux => LucideIcons.smartphone,
                        ShellBackendType.avfLinux => LucideIcons.cpu,
                        ShellBackendType.custom => LucideIcons.server,
                      },
                      selected: _backend == type,
                      onTap: () => _selectBackend(type),
                    ),
                  ),
                  if (type != ShellBackendType.values.last)
                    const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 14),

            // One-tap copy setup command card (fetches file first, never curl|sh)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest
                    .withValues(alpha: isDark ? 0.35 : 0.55),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.terminal,
                        size: 16,
                        color: colors.onSurface,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'One-line setup',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          Clipboard.setData(
                            const ClipboardData(text: blorpleSetupCommand),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Setup command copied'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.copy, size: 14),
                        label: const Text('Copy'),
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.onSurface,
                          foregroundColor: colors.surface,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SelectableText(
                      blorpleSetupCommand,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.8,
                        color: colors.onSurface,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_backend == ShellBackendType.termux &&
                          _termuxInstalled)
                        OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            ref.read(bridgePairingChannelProvider).openTermux();
                          },
                          icon: const Icon(LucideIcons.externalLink, size: 14),
                          label: const Text('Open Termux'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.onSurface,
                            side: BorderSide(color: colors.outlineVariant),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 38),
                          ),
                        )
                      else if (_backend == ShellBackendType.termux)
                        OutlinedButton.icon(
                          onPressed: () {
                            ref
                                .read(externalNavigationServiceProvider)
                                .openHttpUrl(
                                  Uri.parse('https://www.blorple.app/code'),
                                  trigger: 'termux_install_guide',
                                );
                          },
                          icon: const Icon(LucideIcons.bookOpen, size: 14),
                          label: const Text('Install Termux (F-Droid)'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.onSurface,
                            side: BorderSide(color: colors.outlineVariant),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 38),
                          ),
                        ),
                      if (_backend == ShellBackendType.termux)
                        OutlinedButton.icon(
                          onPressed: () {
                            ref
                                .read(bridgePairingChannelProvider)
                                .openTermuxBatterySettings();
                          },
                          icon:
                              const Icon(LucideIcons.batteryCharging, size: 14),
                          label: const Text('Unrestricted Battery'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.onSurface,
                            side: BorderSide(color: colors.outlineVariant),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 38),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Toggle manual pairing
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _showManual = !_showManual);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.keyRound,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Manual pairing (127.0.0.1)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Icon(
                      _showManual
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),

            if (_showManual) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Device name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _hostCtrl,
                      decoration: InputDecoration(
                        labelText: 'Host',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _portCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Port',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _tokenCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Bearer token',
                  hintText: 'blrp_...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _connecting ? null : _connectManual,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.onSurface,
                  foregroundColor: colors.surface,
                  minimumSize: const Size(0, 50),
                  shape: const StadiumBorder(),
                ),
                child: _connecting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.surface,
                        ),
                      )
                    : const Text('Verify & Connect'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BackendChip extends StatelessWidget {
  const _BackendChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: selected
          ? colors.onSurface
          : colors.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? colors.surface : colors.onSurface,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? colors.surface : colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
