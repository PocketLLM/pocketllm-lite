import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Secondary chat actions that used to be separate app-bar icons. Voice
/// conversation lives on the composer's voice button, so it is not here.
enum ChatMenuAction {
  contextWindow,
  chatSettings,
  mediaGallery,
  appSettings,
  unloadModel,
}

class ChatOverflowMenu extends StatelessWidget {
  /// Whether a local model is currently held in memory (adds an unload item).
  final bool modelLoaded;
  final ValueChanged<ChatMenuAction> onSelected;

  const ChatOverflowMenu({
    super.key,
    required this.modelLoaded,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return GlassMenuButton<ChatMenuAction>(
      tooltip: l10n.chatMenuMoreOptions,
      onSelected: onSelected,
      itemBuilder: (context) => [
        const GlassMenuItem(
          value: ChatMenuAction.contextWindow,
          label: 'Context',
          icon: LucideIcons.gauge,
        ),
        GlassMenuItem(
          value: ChatMenuAction.chatSettings,
          label: l10n.chatMenuChatSettings,
          leading: const AppIcon(AppIcons.tuneSettings, size: 21),
        ),
        GlassMenuItem(
          value: ChatMenuAction.mediaGallery,
          label: l10n.chatMenuMedia,
          leading: const AppIcon(AppIcons.photo, size: 21),
        ),
        GlassMenuItem(
          value: ChatMenuAction.appSettings,
          label: l10n.chatMenuAppSettings,
          leading: const AppIcon(AppIcons.gear, size: 21),
        ),
        if (modelLoaded) ...[
          const GlassMenuItem.divider(),
          GlassMenuItem(
            value: ChatMenuAction.unloadModel,
            label: l10n.chatMenuUnload,
            icon: Icons.power_settings_new_rounded,
            destructive: true,
          ),
        ],
      ],
      child: Tooltip(
        message: l10n.chatMenuMoreOptions,
        child: SizedBox(
          width: 42,
          height: 42,
          child: GlassPanel(
            radius: 14,
            density: GlassDensity.thin,
            shadow: true,
            child: Center(
              child: AppIcon(
                AppIcons.moreVertRounded,
                size: 19,
                color: colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
