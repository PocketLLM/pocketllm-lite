import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/providers.dart';
import '../../../../core/widgets/liquid_glass_chat/chat_session_focus_overlay.dart';
import '../../../../core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import '../../../../core/widgets/update_dialog.dart';
import '../../../../services/update_service.dart';
import '../../domain/models/chat_session.dart';
import '../providers/chat_provider.dart';
import '../screens/chat_history_screen.dart';

/// Shared search state across the docked sidebar header & body.
class PocketSidebarFilterController extends ChangeNotifier {
  final TextEditingController searchController = TextEditingController();
  bool _searchVisible = false;
  String _query = '';

  bool get searchVisible => _searchVisible;
  String get query => _query;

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
                      'assets/branding/app/blorple-logo-256.png',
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
                      'Blorple',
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
    this.toolsTileKey,
  });

  final LiquidGlassSidebarController controller;
  final PocketSidebarFilterController filterController;
  final GlobalKey? toolsTileKey;

  void _navigateAndClose(BuildContext context, String route) {
    HapticFeedback.selectionClick();
    controller.close();
    context.push(route);
  }

  String _sessionTitle(ChatSession session) {
    if (session.title.trim().isNotEmpty) return session.title.trim();
    if (session.messages.isNotEmpty) {
      return session.messages.first.content.split('\n').first;
    }
    return 'Untitled chat';
  }

  void _openFocusMenu(
    BuildContext tileContext,
    WidgetRef ref,
    ChatSession session,
    bool isPinned,
  ) {
    final renderObject = tileContext.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;
    final origin = renderObject.localToGlobal(Offset.zero);
    final sourceRect = origin & renderObject.size;
    final storage = ref.read(storageServiceProvider);
    final chatNotifier = ref.read(chatProvider.notifier);

    ChatSessionFocusOverlay.show(
      context: tileContext,
      sourceRect: sourceRect,
      title: _sessionTitle(session),
      isPinned: isPinned,
      onTogglePin: () => storage.togglePin(session.id),
      onRename: (newTitle) => chatNotifier.renameSession(session, newTitle),
      onGenerateAiTitle: () => chatNotifier.generateChatTitle(session),
      onDelete: () => chatNotifier.deleteSessionById(session.id),
    );
  }

  Widget _buildSessionTile(
    BuildContext context,
    WidgetRef ref, {
    required ChatSession session,
    required bool isPinned,
    required bool isCurrent,
  }) {
    final colors = Theme.of(context).colorScheme;
    final storage = ref.read(storageServiceProvider);
    final displayTitle = _sessionTitle(session);

    return Builder(
      builder: (tileCtx) => LiquidGlassSidebarTile(
        title: displayTitle,
        isActive: isCurrent,
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(chatProvider.notifier).loadSession(session);
          controller.close();
        },
        onLongPress: () => _openFocusMenu(tileCtx, ref, session, isPinned),
        trailing: IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: isPinned ? 'Unpin chat' : 'Pin chat',
          icon: Icon(
            isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            size: 18,
            color: isPinned
                ? colors.primary
                : colors.onSurfaceVariant.withValues(alpha: 0.72),
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            storage.togglePin(session.id);
          },
        ),
      ),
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
      animation: Listenable.merge([
        filterController,
        storage.chatBoxListenable,
        storage.settingsBoxListenable,
      ]),
      builder: (context, _) {
        final query = filterController.query;
        final pinnedIds = storage.getPinnedChatIds().toSet();
        final allSessions = storage.getChatSessions();

        final filtered = allSessions.where((ChatSession s) {
          if (query.isEmpty) return true;
          if (s.title.toLowerCase().contains(query)) return true;
          return s.messages.any(
            (m) => m.content.toLowerCase().contains(query),
          );
        }).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final pinnedSessions = filtered
            .where((s) => pinnedIds.contains(s.id))
            .toList(growable: false);
        final recentSessions = filtered
            .where((s) => !pinnedIds.contains(s.id))
            .toList(growable: false);

        return ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              child: FilledButton.tonalIcon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ref.read(chatProvider.notifier).newChat();
                  controller.close();
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(LucideIcons.squarePen, size: 18),
                label: Text(
                  'New Chat',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
              onTap: () => _navigateAndClose(context, '/settings/local-models'),
            ),
            LiquidGlassSidebarTile(
              leading: const Icon(LucideIcons.library),
              title: 'Knowledge Base',
              onTap: () => _navigateAndClose(context, '/document-manager'),
            ),
            LiquidGlassSidebarTile(
              leading: const Icon(LucideIcons.languages),
              title: 'Translator',
              onTap: () => _navigateAndClose(context, '/translator'),
            ),
            LiquidGlassSidebarTile(
              leading: const Icon(LucideIcons.imagePlus),
              title: 'Image Studio',
              onTap: () => _navigateAndClose(context, '/image-studio'),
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
                leading: const Icon(LucideIcons.plug),
                title: 'Connectors',
                onTap: () =>
                    _navigateAndClose(context, '/settings/tool-permissions'),
              ),
            ),
            if (pinnedSessions.isNotEmpty) ...[
              const SizedBox(height: 12),
              const _SidebarSectionLabel(label: 'Pinned'),
              const SizedBox(height: 2),
              for (final session in pinnedSessions)
                _buildSessionTile(
                  context,
                  ref,
                  session: session,
                  isPinned: true,
                  isCurrent: session.id == currentSessionId,
                ),
            ],
            const SizedBox(height: 12),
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
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 13.0,
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            LucideIcons.chevronRight,
                            size: 15,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            if (recentSessions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Text(
                  query.isNotEmpty
                      ? (pinnedSessions.isEmpty
                          ? 'No matching chats.'
                          : 'No matching recent chats.')
                      : (pinnedSessions.isNotEmpty
                          ? 'No other recent chats.'
                          : 'Start a conversation to see history here.'),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final session in recentSessions.take(25))
                _buildSessionTile(
                  context,
                  ref,
                  session: session,
                  isPinned: false,
                  isCurrent: session.id == currentSessionId,
                ),
          ],
        );
      },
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
        style: theme.textTheme.labelMedium?.copyWith(
          fontSize: 12.0,
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
