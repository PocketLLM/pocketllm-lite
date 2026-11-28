import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../design_system/design_system.dart';
import '../../../chat/domain/models/chat_persona.dart';
import '../../../../services/local_app_connector_service.dart';
import '../../../../services/tool_permission_store.dart';

Future<void> showToolDetailSheet(
  BuildContext context, {
  required ToolCatalogEntry entry,
  required ToolPermissionStore store,
  required List<ChatPersona> personas,
  required LocalAppConnectorService connectors,
  required VoidCallback onChanged,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (sheetContext) => _ToolDetailSheet(
      entry: entry,
      store: store,
      personas: personas,
      connectors: connectors,
      onChanged: onChanged,
    ),
  );
}

class _ToolDetailSheet extends StatefulWidget {
  const _ToolDetailSheet({
    required this.entry,
    required this.store,
    required this.personas,
    required this.connectors,
    required this.onChanged,
  });

  final ToolCatalogEntry entry;
  final ToolPermissionStore store;
  final List<ChatPersona> personas;
  final LocalAppConnectorService connectors;
  final VoidCallback onChanged;

  @override
  State<_ToolDetailSheet> createState() => _ToolDetailSheetState();
}

class _ToolDetailSheetState extends State<_ToolDetailSheet> {
  late ToolExecutionPolicy _policy = widget.store.policyFor(widget.entry.id);
  late Set<String> _scopedPersonas = Set<String>.from(
    widget.store.allowedPersonasFor(widget.entry.id),
  );

  Future<void> _updatePolicy(ToolExecutionPolicy policy) async {
    HapticFeedback.selectionClick();
    setState(() => _policy = policy);
    await widget.store.setPolicyFor(widget.entry.id, policy);
    widget.onChanged();
  }

  Future<void> _toggleAllPersonas(bool all) async {
    HapticFeedback.selectionClick();
    final next =
        all ? <String>{} : widget.personas.take(1).map((p) => p.id).toSet();
    setState(() => _scopedPersonas = next);
    await widget.store.setAllowedPersonasFor(widget.entry.id, next);
    widget.onChanged();
  }

  Future<void> _togglePersona(String personaId) async {
    HapticFeedback.selectionClick();
    final next = Set<String>.from(_scopedPersonas);
    if (!next.remove(personaId)) {
      next.add(personaId);
    }
    setState(() => _scopedPersonas = next);
    await widget.store.setAllowedPersonasFor(widget.entry.id, next);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entry = widget.entry;
    final app = entry.connectorId != null
        ? widget.connectors.getCachedApp(entry.connectorId!)
        : null;
    final allAllowed = _scopedPersonas.isEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (app?.iconPng != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      app!.iconPng!,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.wrench,
                      size: 20,
                      color: colors.primary,
                    ),
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.id,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _NetworkBadgePill(badge: entry.networkBadge),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              entry.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Execution policy',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<ToolExecutionPolicy>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ToolExecutionPolicy.autoRun,
                  label: Text('Auto-run'),
                ),
                ButtonSegment(
                  value: ToolExecutionPolicy.askBeforeRunning,
                  label: Text('Ask first'),
                ),
                ButtonSegment(
                  value: ToolExecutionPolicy.disabled,
                  label: Text('Disabled'),
                ),
              ],
              selected: {_policy},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) _updatePolicy(set.first);
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Persona access',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Scope 3–5 tools per persona to keep small local models accurate.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                LiquidGlassToggle(
                  value: allAllowed,
                  preset: LiquidGlassTogglePreset.snappy,
                  style: LiquidGlassToggleStyle.compact,
                  onChanged: _toggleAllPersonas,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (allAllowed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Available to all personas. Toggle off to restrict to specific personas.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else if (widget.personas.isEmpty)
              Text(
                'No custom personas configured yet.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final persona in widget.personas)
                    FilterChip(
                      selected: _scopedPersonas.contains(persona.id),
                      avatar: RepaintBoundary(
                        child: PixelOrbAvatar(
                          seed: persona.avatarSeed,
                          fallbackKey: persona.id,
                          size: 20,
                          ringWidth: 0,
                          pulseOnTap: false,
                          motion: PixelOrbMotion.staticFrame,
                        ),
                      ),
                      label: Text(persona.name),
                      onSelected: (_) => _togglePersona(persona.id),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _NetworkBadgePill extends StatelessWidget {
  const _NetworkBadgePill({required this.badge});

  final ToolNetworkBadge badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, bg, fg) = switch (badge) {
      ToolNetworkBadge.offline => (
          'Offline',
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      ToolNetworkBadge.lan => (
          'LAN',
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      ToolNetworkBadge.handoff => (
          'App Handoff',
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      ToolNetworkBadge.internet => (
          'Internet',
          colors.errorContainer,
          colors.onErrorContainer,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
