import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import '../../../../core/widgets/update_dialog.dart';
import '../../../../services/update_service.dart';
import '../../domain/models/chat_session.dart';
import '../screens/chat_history_screen.dart';
import '../providers/chat_provider.dart';

enum SidebarHistoryFilter { all, pinned }

/// Shared filter/search state across the docked sidebar header & body.
class PocketSidebarFilterController extends ChangeNotifier {
  final TextEditingController searchController = TextEditingController();
  bool _searchVisible = false;
  String _query = '';
  SidebarHistoryFilter _filter = SidebarHistoryFilter.all;

  bool get searchVisible => _searchVisible;
  String get query => _query;
  SidebarHistoryFilter get filter => _filter;

  void toggleSearch() {
    _searchVisible = !_searchVisible;
    if (!_searchVisible) {
      searchController.clear();
      _query = '';
    }
    notifyListeners();
  }

  void setQuery(String value) {
    final normalized = value.trim().toLowerCase();
    if (_query == normalized) return;
    _query = normalized;
    notifyListeners();
  }

  void clearQuery() {
    searchController.clear();
    if (_query.isEmpty) return;
    _query = '';
    notifyListeners();
  }

  void setFilter(SidebarHistoryFilter next) {
    if (_filter == next) return;
    _filter = next;
    notifyListeners();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

/// Top header of the docked Liquid Glass sidebar (brand, search toggle, close).
class PocketGlassSidebarHeader extends StatelessWidget {
  const PocketGlassSidebarHeader({
    super.key,
    required this.controller,
    required this.filterController,
  });

  final LiquidGlassSidebarController controller;
  final PocketSidebarFilterController filterController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return AnimatedBuilder(
      animation: filterController,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 32,
                        height: 32,
                        color: colors.primaryContainer,
                        child: Icon(
                          LucideIcons.sparkles,
                          size: 18,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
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
                    tooltip: filterController.searchVisible
                        ? 'Hide search'
                        : 'Search chats',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      filterController.toggleSearch();
                    },
                    icon: Icon(
                      filterController.searchVisible
                          ? LucideIcons.searchX
                          : LucideIcons.search,
                      size: 18,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close sidebar',
                    onPressed: controller.close,
                    icon: const Icon(LucideIcons.panelLeftClose, size: 19),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: filterController.searchVisible
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: TextField(
                          controller: filterController.searchController,
                          autofocus: true,
                          onChanged: filterController.setQuery,
                          style: theme.textTheme.bodyMedium,
                          decoration: InputDecoration(
                            hintText: 'Search chats…',
                            isDense: true,
                            prefixIcon:
                                const Icon(LucideIcons.search, size: 16),
                            suffixIcon: filterController.query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(LucideIcons.x, size: 15),
                                    onPressed: filterController.clearQuery,
                                  )
                                : null,
                            filled: true,
                            fillColor: colors.surfaceContainerHighest
                                .withValues(alpha: 0.55),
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
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Scrollable navigation + real chat history inside [LiquidGlassSidebarScaffold].
class PocketGlassSidebarBody extends ConsumerWidget {
  const PocketGlassSidebarBody({
    super.key,
    required this.controller,
    required this.filterController,
    required this.onReplayTour,
    this.toolsTileKey,
  });

  final LiquidGlassSidebarController controller;
  final PocketSidebarFilterController filterController;
  final VoidCallback onReplayTour;
  final GlobalKey? toolsTileKey;

  void _navigateAndClose(BuildContext context, String route) {
    HapticFeedback.selectionClick();
    controller.close();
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
                      child: PocketGlassSegmentedControl<ThemeMode>(
                        selected: currentTheme,
                        height: 44,
                        options: const [
                          PocketSegmentOption(
                            value: ThemeMode.system,
                            label: 'System',
                            icon: LucideIcons.monitor,
                          ),
                          PocketSegmentOption(
                            value: ThemeMode.light,
                            label: 'Light',
                            icon: LucideIcons.sun,
                          ),
                          PocketSegmentOption(
                            value: ThemeMode.dark,
                            label: 'Dark',
                            icon: LucideIcons.moon,
                          ),
                        ],
                        onChanged: (mode) {
                          HapticFeedback.selectionClick();
                          ref.read(themeProvider.notifier).setThemeMode(mode);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      leading: Icon(
                        LucideIcons.flaskConical,
                        color: colors.primary,
                      ),
                      title: const Text('Prompt Lab'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _navigateAndClose(context, '/settings/prompt-lab');
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        LucideIcons.stickyNote,
                        color: colors.primary,
                      ),
                      title: const Text('Notes'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _navigateAndClose(context, '/settings/notes');
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        LucideIcons.activity,
                        color: colors.primary,
                      ),
                      title: const Text('Activity Log'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        _navigateAndClose(context, '/settings/activity-log');
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        LucideIcons.sparkles,
                        color: colors.primary,
                      ),
                      title: const Text("Replay \"What's New\" Tour"),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        controller.close();
                        onReplayTour();
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        LucideIcons.play,
                        color: colors.primary,
                      ),
                      title: const Text('Replay Onboarding'),
                      onTap: () {
                        Navigator.pop(sheetCtx);
                        controller.close();
                        context.go('/onboarding');
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        LucideIcons.refreshCw,
                        color: colors.primary,
                      ),
                      title: const Text('Check for Updates'),
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        controller.close();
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
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storage = ref.watch(storageServiceProvider);
    final currentSessionId = ref.watch(
      chatProvider.select((s) => s.currentSessionId),
    );

    return AnimatedBuilder(
      animation: filterController,
      builder: (context, _) {
        final query = filterController.query;
        final filter = filterController.filter;

        return ValueListenableBuilder(
          valueListenable: storage.chatBoxListenable,
          builder: (context, _, __) {
            final pinnedIds = storage.getPinnedChatIds().toSet();
            final allSessions = storage.getChatSessions();

            final filtered = allSessions.where((ChatSession s) {
              if (filter == SidebarHistoryFilter.pinned &&
                  !pinnedIds.contains(s.id)) {
                return false;
              }
              if (query.isEmpty) return true;
              if (s.title.toLowerCase().contains(query)) return true;
              return s.messages.any(
                (m) => m.content.toLowerCase().contains(query),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      ref.read(chatProvider.notifier).newChat();
                      controller.close();
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(LucideIcons.squarePen, size: 17),
                    label: const Text('New Chat'),
                  ),
                ),
                const _SidebarSectionLabel(label: 'Workspace'),
                LiquidGlassSidebarTile(
                  leading: const Icon(LucideIcons.refreshCw),
                  title: 'Check for Updates',
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    controller.close();
                    final result =
                        await UpdateService().checkForUpdates(force: true);
                    if (!context.mounted) return;
                    if (result.updateAvailable && result.release != null) {
                      await UpdateDialog.show(context, result.release!);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            result.error ?? 'You are on the latest version.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
                LiquidGlassSidebarTile(
                  leading: const Icon(LucideIcons.store),
                  title: 'Model Store',
                  onTap: () =>
                      _navigateAndClose(context, '/settings/model-catalog'),
                ),
                LiquidGlassSidebarTile(
                  leading: const Icon(LucideIcons.cpu),
                  title: 'Local Models',
                  onTap: () =>
                      _navigateAndClose(context, '/settings/local-models'),
                ),
                LiquidGlassSidebarTile(
                  leading: const Icon(LucideIcons.library),
                  title: 'Knowledge Base',
                  onTap: () => _navigateAndClose(context, '/document-manager'),
                ),
                LiquidGlassSidebarTile(
                  leading: const Icon(LucideIcons.star),
                  title: 'Starred Messages',
                  onTap: () =>
                      _navigateAndClose(context, '/settings/starred-messages'),
                ),
                Container(
                  key: toolsTileKey,
                  child: LiquidGlassSidebarTile(
                    leading: const Icon(LucideIcons.slidersHorizontal),
                    title: 'Tools & Permissions',
                    onTap: () => _navigateAndClose(
                        context, '/settings/tool-permissions'),
                  ),
                ),
                LiquidGlassSidebarTile(
                  leading: const Icon(LucideIcons.ellipsis),
                  title: 'More (Theme, Updates, Tour)',
                  onTap: () => _showMoreMenu(context),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          controller.close();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ChatHistoryScreen(),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Recent Chats',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 13,
                                color: colors.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      _FilterMiniChip(
                        label: 'All',
                        selected: filter == SidebarHistoryFilter.all,
                        onTap: () => filterController
                            .setFilter(SidebarHistoryFilter.all),
                      ),
                      const SizedBox(width: 4),
                      _FilterMiniChip(
                        label: 'Pinned',
                        selected: filter == SidebarHistoryFilter.pinned,
                        onTap: () => filterController
                            .setFilter(SidebarHistoryFilter.pinned),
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
                      query.isNotEmpty
                          ? 'No matching chats.'
                          : filter == SidebarHistoryFilter.pinned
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
                      leading: Icon(
                        isPinned
                            ? Icons.push_pin_rounded
                            : LucideIcons.messageSquare,
                      ),
                      title: displayTitle,
                      isActive: isCurrent,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(chatProvider.notifier).loadSession(session);
                        controller.close();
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
                              : colors.onSurfaceVariant.withValues(alpha: 0.6),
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
        );
      },
    );
  }
}

/// Sticky docked sidebar footer displaying the user's name and Settings icon.
class PocketGlassSidebarFooter extends ConsumerWidget {
  const PocketGlassSidebarFooter({
    super.key,
    required this.controller,
  });

  final LiquidGlassSidebarController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final storage = ref.watch(storageServiceProvider);
    final rawName = storage.getSetting(
      AppConstants.profileNameKey,
      defaultValue: 'User',
    );
    final username = (rawName is String && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'User';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              username[0].toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(LucideIcons.settings, size: 19),
            onPressed: () {
              HapticFeedback.selectionClick();
              controller.close();
              context.push('/settings');
            },
          ),
        ],
      ),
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
