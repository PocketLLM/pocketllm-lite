import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers.dart';

class TagManagementScreen extends ConsumerStatefulWidget {
  const TagManagementScreen({super.key});

  @override
  ConsumerState<TagManagementScreen> createState() =>
      _TagManagementScreenState();
}

class _TagManagementScreenState extends ConsumerState<TagManagementScreen> {
  void _showRenameDialog(String tag) {
    final controller = TextEditingController(text: tag);
    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: const Text('Rename Tag'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'New tag name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final newTag = controller.text.trim();
              if (newTag.isEmpty || newTag == tag) return;
              await ref.read(storageServiceProvider).renameTag(tag, newTag);
              if (!context.mounted) return;
              HapticFeedback.selectionClick();
              Navigator.pop(context);
              if (mounted) setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(String tag) {
    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: const Text('Delete Tag'),
        content: Text('Remove "$tag" from all chats?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await ref.read(storageServiceProvider).deleteTag(tag);
              if (!context.mounted) return;
              HapticFeedback.mediumImpact();
              Navigator.pop(context);
              if (mounted) setState(() {});
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final counts = storage.getTagUsageCounts();
    final tags = counts.keys.toList()..sort();

    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Tag Management',
        onBack: () => Navigator.pop(context),
      ),
      body: tags.isEmpty
          ? Padding(
              padding: EdgeInsets.only(top: topInset),
              child: Center(
                child: Text(
                  'No tags yet.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.only(top: topInset),
              itemCount: tags.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final tag = tags[index];
                final count = counts[tag] ?? 0;
                return ListTile(
                  leading: const AppIcon(AppIcons.label),
                  title: Text(tag),
                  subtitle: Text('$count chats'),
                  trailing: GlassMenuButton<String>(
                    tooltip: 'Tag actions',
                    onSelected: (value) {
                      if (value == 'rename') {
                        _showRenameDialog(tag);
                      } else if (value == 'delete') {
                        _showDeleteDialog(tag);
                      }
                    },
                    itemBuilder: (context) => const [
                      GlassMenuItem(
                        value: 'rename',
                        label: 'Rename',
                        icon: Icons.edit_rounded,
                      ),
                      GlassMenuItem(
                        value: 'delete',
                        label: 'Delete',
                        icon: Icons.delete_outline_rounded,
                        destructive: true,
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
