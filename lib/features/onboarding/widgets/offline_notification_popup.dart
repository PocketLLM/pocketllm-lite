import '../../../design_system/design_system.dart';
import 'package:flutter/material.dart';

class OfflineNotificationPopup extends StatelessWidget {
  const OfflineNotificationPopup({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GlassDialog.alert(
      icon: AppIcon(
        AppIcons.wifiOffRounded,
        color: theme.colorScheme.primary,
        size: 32,
      ),
      title: Text(
        'Local-first privacy',
        style: theme.textTheme.headlineSmall?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Local inference can run without a cloud account.',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Models run on this phone with llama.cpp, or on a server you choose, such as Ollama or any OpenAI-compatible endpoint. Downloads, web search and updates use the network only when you turn them on.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'To get started:',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            _buildStep(
              context,
              '1',
              'Open Model Store and download a small model, or import a GGUF file',
            ),
            const SizedBox(height: 8),
            _buildStep(
              context,
              '2',
              'Or connect your own Ollama or compatible server in Privacy and network',
            ),
            const SizedBox(height: 8),
            _buildStep(
              context,
              '3',
              'Pick the model in chat and say hello',
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: const Text('Setup Guide'),
          onPressed: () {
            Navigator.of(context).pop(true);
          },
        ),
        FilledButton(
          child: const Text('I Understand'),
          onPressed: () {
            Navigator.of(context).pop(false);
          },
        ),
      ],
    );
  }

  Widget _buildStep(BuildContext context, String number, String text) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
