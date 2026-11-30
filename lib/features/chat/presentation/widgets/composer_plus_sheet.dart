import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../design_system/design_system.dart';
import '../../domain/models/chat_persona.dart';

/// What the person picked in the composer's plus sheet.
sealed class PlusSheetResult {
  const PlusSheetResult();
}

/// One of the attach / write actions.
class PlusSheetAction extends PlusSheetResult {
  const PlusSheetAction(this.action);
  final PlusAction action;
}

/// A persona to switch to.
class PlusSheetPersona extends PlusSheetResult {
  const PlusSheetPersona(this.persona);
  final ChatPersona persona;
}

enum PlusAction {
  image,
  file,
  template,
  enhance,
  webSearch,
  chooseWebSearch,
  tools,
  managePersonas
}

/// Opens the glass "plus" sheet: attachments, prompt tools, web search and the
/// persona picker in one place.
Future<PlusSheetResult?> showComposerPlusSheet({
  required BuildContext context,
  required bool supportsImageInput,
  required bool isGenerating,
  required bool hasEnhancer,
  required bool isEnhancing,
  required bool useWebSearch,
  bool useTools = false,
  String? webSearchProvider,
  required List<ChatPersona> personas,
  required String? activePersonaId,
}) {
  return showGlassSheet<PlusSheetResult>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => _PlusSheet(
      supportsImageInput: supportsImageInput,
      isGenerating: isGenerating,
      hasEnhancer: hasEnhancer,
      isEnhancing: isEnhancing,
      useWebSearch: useWebSearch,
      useTools: useTools,
      webSearchProvider: webSearchProvider,
      personas: personas,
      activePersonaId: activePersonaId,
    ),
  );
}

class _PlusSheet extends StatelessWidget {
  const _PlusSheet({
    required this.supportsImageInput,
    required this.isGenerating,
    required this.hasEnhancer,
    required this.isEnhancing,
    required this.useWebSearch,
    required this.useTools,
    required this.personas,
    required this.activePersonaId,
    this.webSearchProvider,
  });

  final bool supportsImageInput;
  final bool isGenerating;
  final bool hasEnhancer;
  final bool isEnhancing;
  final bool useWebSearch;
  final bool useTools;

  /// Name of the active search provider, shown on the web search row.
  final String? webSearchProvider;
  final List<ChatPersona> personas;
  final String? activePersonaId;

  void _pick(BuildContext context, PlusAction action) {
    HapticFeedback.selectionClick();
    Navigator.pop(context, PlusSheetAction(action));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: AppIcons.photo,
                  label: 'Photo',
                  enabled: supportsImageInput && !isGenerating,
                  onTap: () => _pick(context, PlusAction.image),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionTile(
                  icon: AppIcons.attach,
                  label: 'File',
                  enabled: !isGenerating,
                  onTap: () => _pick(context, PlusAction.file),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionTile(
                  icon: AppIcons.quickPrompts,
                  label: 'Templates',
                  enabled: !isGenerating,
                  onTap: () => _pick(context, PlusAction.template),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionTile(
                  icon: AppIcons.enhance,
                  label: 'Improve',
                  enabled: hasEnhancer && !isGenerating && !isEnhancing,
                  onTap: () => _pick(context, PlusAction.enhance),
                ),
              ),
            ],
          ),
          if (!supportsImageInput)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                'This model cannot read images.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 12),
          _WebSearchRow(
            icon: AppIcons.globe,
            title: 'Web search',
            enabled: !isGenerating,
            on: useWebSearch,
            detail: webSearchProvider,
            onTap: () => _pick(context, PlusAction.webSearch),
            onChange: () => _pick(context, PlusAction.chooseWebSearch),
          ),
          const SizedBox(height: 8),
          _WebSearchRow(
            icon: AppIcons.tools,
            title: 'Tools & Local Apps',
            enabled: !isGenerating,
            on: useTools,
            onTap: () => _pick(context, PlusAction.tools),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Persona',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _pick(context, PlusAction.managePersonas),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 40),
                  foregroundColor: colors.onSurface,
                ),
                child: const Text('Manage'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: personas.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final persona = personas[index];
                return _PersonaCard(
                  persona: persona,
                  active: persona.id == activePersonaId,
                  enabled: !isGenerating,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(context, PlusSheetPersona(persona));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final AppIconSpec icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fg =
        enabled ? colors.onSurface : colors.onSurface.withValues(alpha: 0.32);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceBright.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.08 : 0.55,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 78,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIcon(icon, size: 24, color: fg),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WebSearchRow extends StatelessWidget {
  const _WebSearchRow({
    required this.icon,
    required this.title,
    required this.enabled,
    required this.on,
    required this.onTap,
    this.detail,
    this.onChange,
  });

  final AppIconSpec icon;
  final String title;
  final bool enabled;
  final bool on;
  final VoidCallback onTap;

  /// Extra status text ("Tavily") shown after "On".
  final String? detail;

  /// Opens a chooser (the search provider picker) from a small pill.
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.surfaceBright.withValues(
        alpha: theme.brightness == Brightness.dark ? 0.08 : 0.55,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.3)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
          child: Row(
            children: [
              AppIcon(icon, size: 22, color: colors.onSurface),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      on
                          ? (detail == null
                              ? 'On for this chat'
                              : 'On · $detail')
                          : (detail == null ? 'Off' : 'Off · $detail'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (onChange != null && enabled) ...[
                Semantics(
                  button: true,
                  label: 'Choose search provider',
                  child: Material(
                    color: colors.onSurface.withValues(alpha: 0.08),
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onChange,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Text(
                          'Choose',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              IgnorePointer(
                child: LiquidGlassToggle(
                  value: on,
                  style: LiquidGlassToggleStyle.compact,
                  enabled: enabled,
                  onChanged: enabled ? (_) {} : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Persona card: the persona's pixel orb (alive while active) with a ring in
/// its own accent colour, and its temperature as a small tag.
class _PersonaCard extends StatelessWidget {
  const _PersonaCard({
    required this.persona,
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  final ChatPersona persona;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent =
        PixelOrbEngine.accentColor(persona.avatarSeed, fallbackKey: persona.id);
    return Semantics(
      button: true,
      selected: active,
      label: '${persona.name} persona',
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 84,
          child: Column(
            children: [
              const SizedBox(height: 4),
              PixelOrbAvatar(
                seed: persona.avatarSeed,
                fallbackKey: persona.id,
                size: 56,
                motion:
                    active ? PixelOrbMotion.calm : PixelOrbMotion.staticFrame,
                ringColor: active ? accent : accent.withValues(alpha: 0),
                ringWidth: 2.5,
                pulseOnTap: false,
              ),
              const SizedBox(height: 6),
              Text(
                persona.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: active
                      ? colors.primaryContainer
                      : colors.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${persona.temperature.toStringAsFixed(1)}°',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: active
                        ? colors.onPrimaryContainer
                        : colors.onSurfaceVariant,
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
