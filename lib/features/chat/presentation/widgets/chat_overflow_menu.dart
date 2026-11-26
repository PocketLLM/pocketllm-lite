import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Secondary chat actions that used to be four separate app-bar icons.
enum ChatMenuAction {
  voice,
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
    final colors = Theme.of(context).colorScheme;
    return PopupMenuButton<ChatMenuAction>(
      tooltip: 'More options',
      icon: const AppIcon(AppIcons.moreVertRounded),
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: ChatMenuAction.voice,
          child: ListTile(
            leading: AppIcon(AppIcons.mic, size: 22, color: colors.onSurface),
            title: const Text('Voice conversation'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: ChatMenuAction.chatSettings,
          child: ListTile(
            leading: AppIcon(
              AppIcons.tuneSettings,
              size: 22,
              color: colors.onSurface,
            ),
            title: Text('Chat settings'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: ChatMenuAction.mediaGallery,
          child: ListTile(
            leading: AppIcon(AppIcons.photo, size: 22, color: colors.onSurface),
            title: Text('Media in this chat'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: ChatMenuAction.appSettings,
          child: ListTile(
            leading: AppIcon(
              AppIcons.gear,
              size: 22,
              color: colors.onSurface,
            ),
            title: Text('App settings'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (modelLoaded)
          PopupMenuItem(
            value: ChatMenuAction.unloadModel,
            child: ListTile(
              leading: AppIcon(AppIcons.powerSettingsNewRounded,
                  color: colors.error),
              title: const Text('Unload model from memory'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}
