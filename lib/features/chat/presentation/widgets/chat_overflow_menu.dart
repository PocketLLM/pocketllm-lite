import 'package:flutter/material.dart';

import '../../../../core/widgets/pulso/pulso_icon.dart';
import '../../../../core/widgets/pulso/pulso_icon_data.g.dart';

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
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: ChatMenuAction.voice,
          child: ListTile(
            leading:
                PulsoIcon(PulsoIcons.mic, size: 22, color: colors.onSurface),
            title: const Text('Voice conversation'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: ChatMenuAction.chatSettings,
          child: ListTile(
            leading: PulsoIcon(
              PulsoIcons.slidersHorizontal,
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
            leading:
                PulsoIcon(PulsoIcons.image, size: 22, color: colors.onSurface),
            title: Text('Media in this chat'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: ChatMenuAction.appSettings,
          child: ListTile(
            leading: PulsoIcon(
              PulsoIcons.settings,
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
              leading:
                  Icon(Icons.power_settings_new_rounded, color: colors.error),
              title: const Text('Unload model from memory'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}
