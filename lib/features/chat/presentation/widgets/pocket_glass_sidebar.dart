import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/providers.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import '../../../../core/widgets/update_dialog.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/update_service.dart';
import '../../domain/models/chat_session.dart';
import '../providers/chat_provider.dart';

enum _HistoryFilter { all, pinned }

/// Docked frosted-glass workspace sidebar displaying real chats, search,
/// real app destinations, theme controls, manual update check, and release tour.
class PocketGlassSidebar extends ConsumerStatefulWidget {
  const PocketGlassSidebar({
    super.key,
    required this.controller,
    required this.onReplayTour,
    this.toolsTileKey,
  });

  final LiquidGlassSidebarController controller;
  final VoidCallback onReplayTour;
  final GlobalKey? toolsTileKey;

  @override
  ConsumerState<PocketGlassSidebar> createState() => _PocketGlassSidebarState();
}

class _PocketGlassSidebarState extends ConsumerState<PocketGlassSidebar> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _HistoryFilter _filter = _HistoryFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _navigateAndClose(String route) {
    widget.controller.close();
    context.push(route);
  }

  Future<void> _showMoreMenu(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final theme = Theme.of(context);
            final colors = theme.colorScheme;
            final currentTheme = ref.watch(themeProvider);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 8),
                      child: Text(
                        'Workspace Tools & Preferences',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(LucideIcons.monitor, size: 15),
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(LucideIcons.sun, size: 15),
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(LucideIcons.moon, size: 15),
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {currentTheme},
                        onSelectionChanged: (selection) {
                          HapticFeedback.selectionClick();
                          ref
                              .read(themeProvider.notifier)
                              .setThemeMode(selection.first);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      leading:
                          Icon(LucideIcons.flaskConical, color: colors.primary),
                      title: const Text('Prompt Lab'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _navigateAndClose('/settings/prompt-lab');
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(LucideIcons.stickyNote, color: colors.primary),
                      title: const Text('Notes'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _navigateAndClose('/settings/notes');
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(LucideIcons.activity, color: colors.primary),
                      title: const Text('Activity Log'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _navigateAndClose('/settings/activity-log');
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(LucideIcons.sparkles, color: colors.primary),
                      title: const Text("Replay \"What's New\" Tour"),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        widget.controller.close();
                        widget.onReplayTour();
                      },
                    ),
                    ListTile(
                      leading:
                          Icon(LucideIcons.refreshCw, color: colors.primary),
                      title: const Text('Check for Updates'),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        widget.controller.close();
                        final result =
                            await UpdateService().checkForUpdates(force: true);
                        if (!context.mounted) return;
                        if (result.updateAvailable && result.release != null) {
                          await UpdateDialog.show(context, result.release!);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                result.error ??
                                    'You are on the latest version.',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storage = ref.watch(storageServiceProvider);
    final currentSessionId = ref.watch(
      chatProvider.select((s) => s.currentSessionId),
    );
    final activeLoadedId = ref.watch(
      modelManagerProvider.select((s) => s.activeLoadedId),
    );
    final loadedModelName = activeLoadedId != null
        ? ref.watch(modelManagerProvider).models[activeLoadedId]?.name ??
            activeLoadedId
        : null;
    final isStrictOffline = NetworkPolicyService().isStrictOfflineMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Header + New Chat
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  LucideIcons.bot,
                  size: 18,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'PocketLLM',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Close sidebar',
                onPressed: widget.controller.close,
                icon: const Icon(LucideIcons.panelLeftClose, size: 19),
              ),
            ],
          ),
        ),

        // Primary New Chat + inline Search
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: FilledButton.tonalIcon(
            onPressed: () {
              HapticFeedback.selectionClick();
              ref.read(chatProvider.notifier).newChat();
              widget.controller.close();
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(LucideIcons.squarePen, size: 17),
            label: const Text('New Chat'),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Search chats…',
              isDense: true,
              prefixIcon: const Icon(LucideIcons.search, size: 16),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(LucideIcons.x, size: 15),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.55),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Scrollable workspace links + real chat history
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: storage.chatBoxListenable,
            builder: (context, _, __) {
              final pinnedIds = storage.getPinnedChatIds().toSet();
              final allSessions = storage.getChatSessions();

              final filtered = allSessions.where((ChatSession s) {
                if (_filter == _HistoryFilter.pinned &&
                    !pinnedIds.contains(s.id)) {
                  return false;
                }
                if (_query.isEmpty) return true;
                if (s.title.toLowerCase().contains(_query)) return true;
                return s.messages.any(
                  (m) => m.content.toLowerCase().contains(_query),
                );
              }).toList()
                ..sort((a, b) {
                  final aPin = pinnedIds.contains(a.id) ? 0 : 1;
                  final bPin = pinnedIds.contains(b.id) ? 0 : 1;
                  if (aPin != bPin) return aPin.compareTo(bPin);
                  return b.createdAt.compareTo(a.createdAt);
                });

              return ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  _SidebarSectionLabel(label: 'Workspace'),
                  LiquidGlassSidebarTile(
                    icon: LucideIcons.sparkles,
                    label: 'Personas',
                    onTap: () => _navigateAndClose('/settings/personas'),
                  ),
                  LiquidGlassSidebarTile(
                    icon: LucideIcons.store,
                    label: 'Model Store',
                    onTap: () => _navigateAndClose('/settings/model-catalog'),
                  ),
                  LiquidGlassSidebarTile(
                    icon: LucideIcons.cpu,
                    label: 'Local Models',
                    onTap: () => _navigateAndClose('/settings/local-models'),
                  ),
                  LiquidGlassSidebarTile(
                    icon: LucideIcons.library,
                    label: 'Knowledge Base',
                    onTap: () => _navigateAndClose('/document-manager'),
                  ),
                  LiquidGlassSidebarTile(
                    icon: LucideIcons.star,
                    label: 'Starred Messages',
                    onTap: () =>
                        _navigateAndClose('/settings/starred-messages'),
                  ),
                  Container(
                    key: widget.toolsTileKey,
                    child: LiquidGlassSidebarTile(
                      icon: LucideIcons.slidersHorizontal,
                      label: 'Tools & Permissions',
                      onTap: () =>
                          _navigateAndClose('/settings/tool-permissions'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Text(
                          'Recent Chats',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        _FilterMiniChip(
                          label: 'All',
                          selected: _filter == _HistoryFilter.all,
                          onTap: () =>
                              setState(() => _filter = _HistoryFilter.all),
                        ),
                        const SizedBox(width: 4),
                        _FilterMiniChip(
                          label: 'Pinned',
                          selected: _filter == _HistoryFilter.pinned,
                          onTap: () =>
                              setState(() => _filter = _HistoryFilter.pinned),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Text(
                        _query.isNotEmpty
                            ? 'No matching chats.'
                            : _filter == _HistoryFilter.pinned
                                ? 'No pinned chats yet.'
                                : 'Start a conversation to see history here.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ...filtered.take(25).map((session) {
                      final isPinned = pinnedIds.contains(session.id);
                      final isCurrent = session.id == currentSessionId;
                      final displayTitle = session.title.trim().isNotEmpty
                          ? session.title.trim()
                          : (session.messages.isNotEmpty
                              ? session.messages.first.content.split('\n').first
                              : 'Untitled chat');

                      return LiquidGlassSidebarTile(
                        icon: isPinned
                            ? Icons.push_pin_rounded
                            : LucideIcons.messageSquare,
                        label: displayTitle,
                        isSelected: isCurrent,
                        onTap: () {
                          ref.read(chatProvider.notifier).loadSession(session);
                          widget.controller.close();
                        },
                        trailing: IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: isPinned ? 'Unpin chat' : 'Pin chat',
                          icon: Icon(
                            isPinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            size: 15,
                            color: isPinned
                                ? colors.primary
                                : colors.onSurfaceVariant
                                    .withValues(alpha: 0.6),
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            storage.togglePin(session.id);
                          },
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        ),

        // Docked footer: local model / offline status + More + Settings
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      isStrictOffline
                          ? LucideIcons.shieldCheck
                          : LucideIcons.cpu,
                      size: 15,
                      color: loadedModelName != null
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        loadedModelName ??
                            (isStrictOffline
                                ? 'Strict Offline'
                                : 'No model loaded'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'More actions & theme',
                icon: const Icon(LucideIcons.ellipsis, size: 19),
                onPressed: () => _showMoreMenu(context),
              ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(LucideIcons.settings, size: 19),
                onPressed: () => _navigateAndClose('/settings'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SidebarSectionLabel extends StatelessWidget {
  const _SidebarSectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 16, 4),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _FilterMiniChip extends StatelessWidget {
  const _FilterMiniChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: selected
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
        ),
      ),
    );
  }
}
