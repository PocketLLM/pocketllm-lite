import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/onboarding/release_tour_engine.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/model_manager_provider.dart';
import '../../../services/storage_service.dart';
import '../../media/presentation/screens/media_gallery_screen.dart';
import '../../splash/widgets/botanical_matrix_splash.dart';
import 'dialogs/chat_settings_dialog.dart';
import 'providers/chat_provider.dart';
import 'providers/models_provider.dart';
import 'widgets/active_persona_orb.dart';
import 'widgets/chat_body.dart';
import 'widgets/chat_input.dart';
import 'widgets/chat_overflow_menu.dart';
import 'widgets/model_picker_chip.dart';
import 'widgets/pocket_glass_sidebar.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  final LiquidGlassSidebarController _sidebarController =
      LiquidGlassSidebarController();
  late final ReleaseTourController _tourController;

  final GlobalKey _menuBtnKey = GlobalKey(debugLabel: 'tour_menu_btn');
  final GlobalKey _composerKey = GlobalKey(debugLabel: 'tour_composer');
  final GlobalKey _enhanceBtnKey = GlobalKey(debugLabel: 'tour_enhance_btn');
  final GlobalKey _sidebarToolsKey =
      GlobalKey(debugLabel: 'tour_sidebar_tools');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tourController = ReleaseTourController(
      storage: StorageReleaseTourStorage(ref.read(storageServiceProvider)),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_maybeStartReleaseTour());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sidebarController.dispose();
    _tourController.dispose();
    super.dispose();
  }

  ReleaseTourDefinition? _buildTourForVersion(String version) {
    return ReleaseTourRegistry.forVersion(
      version,
      composerKey: _composerKey,
      enhanceButtonKey: _enhanceBtnKey,
      menuButtonKey: _menuBtnKey,
      sidebarToolsKey: _sidebarToolsKey,
      onOpenSidebar: _sidebarController.open,
      onCloseSidebar: _sidebarController.close,
    );
  }

  Future<void> _maybeStartReleaseTour() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      final tour = _buildTourForVersion(info.version);
      if (tour != null) {
        await _tourController.maybeStartForVersion(tour);
      }
    } catch (_) {
      // Ignore in widget tests / environments without platform package info.
    }
  }

  Future<void> _replayCurrentTour() async {
    var version = '1.0.53';
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.version;
    } catch (_) {}
    if (!mounted) return;
    final tour =
        _buildTourForVersion(version) ?? _buildTourForVersion('1.0.53');
    if (tour != null) {
      _tourController.start(tour, markSeenOnComplete: true);
    }
  }

  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    final state = ref.read(modelManagerProvider);
    if (state.activeLoadedId != null) {
      ref.read(modelManagerProvider.notifier).unloadActiveModel();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              AppIcon(
                AppIcons.warningAmberRounded,
                color: Theme.of(context).colorScheme.onError,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Memory Pressure Alert: Local model unloaded from RAM to prevent application crash.',
                ),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// The title shown in the top bar: the saved chat's title (it follows
  /// renames), else the first line of the first message, else "New chat".
  static String _resolveTitle(
    StorageService storage,
    String? sessionId,
    String? firstUserLine,
  ) {
    if (sessionId != null) {
      final title = storage.getChatSession(sessionId)?.title.trim();
      if (title != null && title.isNotEmpty) return title;
    }
    return firstUserLine ?? 'New chat';
  }

  @override
  Widget build(BuildContext context) {
    final selectedModel = ref.watch(
      chatProvider.select((s) => s.selectedModel),
    );
    final hasConversation = ref.watch(
      chatProvider.select((s) => s.messages.isNotEmpty || s.isGenerating),
    );
    final modelsAsync = ref.watch(unifiedModelsProvider);
    final localState = ref.watch(modelManagerProvider);
    final activeLoadedId = localState.activeLoadedId;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final sessionId = ref.watch(chatProvider.select((s) => s.currentSessionId));
    final firstUserLine = ref.watch(
      chatProvider.select((s) {
        for (final m in s.messages) {
          if (m.role == 'user' && m.content.trim().isNotEmpty) {
            return m.content.trim().split('\n').first;
          }
        }
        return null;
      }),
    );
    final storage = ref.watch(storageServiceProvider);

    void haptic() {
      if (ref.read(storageServiceProvider).getSetting(
            AppConstants.hapticFeedbackKey,
            defaultValue: true,
          )) {
        HapticFeedback.selectionClick();
      }
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_sidebarController, _tourController]),
      builder: (context, child) {
        return PopScope(
          canPop: !_sidebarController.isOpen && !_tourController.isShowing,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_tourController.isShowing) {
              unawaited(_tourController.skip());
            } else if (_sidebarController.isOpen) {
              _sidebarController.close();
            }
          },
          child: child!,
        );
      },
      child: Stack(
        children: [
          LiquidGlassSidebarScaffold(
            controller: _sidebarController,
            sidebarBuilder: (context) => PocketGlassSidebar(
              controller: _sidebarController,
              toolsTileKey: _sidebarToolsKey,
              onReplayTour: _replayCurrentTour,
            ),
            child: Scaffold(
              backgroundColor: colorScheme.surface,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  // Subtle blurred botanical splash artwork ambient backdrop. The
                  // empty state paints its own, sharper bloom instead.
                  if (hasConversation) ...[
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ImageFiltered(
                            imageFilter:
                                ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                            child: const BotanicalMatrixSplash(
                              showWordmark: false,
                              subtleAmbient: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: colorScheme.surface.withValues(
                            alpha: isDark ? 0.80 : 0.86,
                          ),
                        ),
                      ),
                    ),
                  ],

                  // Foreground Chat UI
                  SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        // Minimal sleek top bar (matching AI Chatbot reference)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 10, 6),
                          child: Row(
                            children: [
                              _TopBarSquareButton(
                                key: _menuBtnKey,
                                icon: LucideIcons.alignLeft,
                                tooltip: AppLocalizations.of(context).history,
                                onTap: () {
                                  haptic();
                                  _sidebarController.toggle();
                                },
                              ),
                              const SizedBox(width: 8),
                              const ActivePersonaOrb(size: 30),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: modelsAsync.when(
                                    data: (models) {
                                      if (models.isNotEmpty &&
                                          !models.any(
                                              (m) => m.id == selectedModel)) {
                                        final fallback = models.first.id;
                                        Future.microtask(
                                          () => ref
                                              .read(chatProvider.notifier)
                                              .setModel(fallback),
                                        );
                                      }
                                      return ValueListenableBuilder(
                                        valueListenable:
                                            storage.chatBoxListenable,
                                        builder: (context, _, __) =>
                                            ModelPickerChip(
                                          title: _resolveTitle(
                                            storage,
                                            sessionId,
                                            firstUserLine,
                                          ),
                                          models: models,
                                          selectedId: selectedModel,
                                          activeLoadedId: activeLoadedId,
                                          onGetModels: () => context
                                              .push('/settings/model-catalog'),
                                          onSelected: (newModel) {
                                            if (newModel == selectedModel) {
                                              return;
                                            }
                                            ref
                                                .read(chatProvider.notifier)
                                                .setModel(newModel);
                                            final activeId = ref
                                                .read(modelManagerProvider)
                                                .activeLoadedId;
                                            if (activeId != null &&
                                                activeId != newModel) {
                                              ref
                                                  .read(modelManagerProvider
                                                      .notifier)
                                                  .unloadActiveModel();
                                            }
                                          },
                                        ),
                                      );
                                    },
                                    loading: () => const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                    error: (e, s) => ActionChip(
                                      avatar: AppIcon(
                                        AppIcons.errorOutlineRounded,
                                        color: colorScheme.error,
                                      ),
                                      label: const Text('Models unavailable'),
                                      onPressed: () => context
                                          .push('/settings/model-catalog'),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Consumer(
                                builder: (context, ref, child) {
                                  final chatState = ref.watch(chatProvider);
                                  final lastTps = chatState.lastTps;
                                  if (chatState.isGenerating &&
                                      lastTps != null &&
                                      lastTps > 0) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 4),
                                      child: Text(
                                        '${lastTps.toStringAsFixed(1)} t/s',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                              _TopBarSquareButton(
                                icon: LucideIcons.squarePen,
                                tooltip: 'New chat',
                                onTap: () {
                                  haptic();
                                  ref.read(chatProvider.notifier).newChat();
                                },
                              ),
                              ChatOverflowMenu(
                                modelLoaded: activeLoadedId != null,
                                onSelected: (action) {
                                  haptic();
                                  switch (action) {
                                    case ChatMenuAction.chatSettings:
                                      showDialog<void>(
                                        context: context,
                                        builder: (context) =>
                                            const ChatSettingsDialog(),
                                      );
                                    case ChatMenuAction.mediaGallery:
                                      final sessionId = ref
                                          .read(chatProvider)
                                          .currentSessionId;
                                      if (sessionId == null) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'No media yet for this chat.'),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
                                      final session = ref
                                          .read(storageServiceProvider)
                                          .getChatSession(sessionId);
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              MediaGalleryScreen(
                                            chatId: sessionId,
                                            chatTitle: session?.title ?? 'Chat',
                                          ),
                                        ),
                                      );
                                    case ChatMenuAction.appSettings:
                                      context.push('/settings');
                                    case ChatMenuAction.unloadModel:
                                      ref
                                          .read(modelManagerProvider.notifier)
                                          .unloadActiveModel();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Local model unloaded from memory.',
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
                        Expanded(
                          child: Stack(
                            children: [
                              const Positioned.fill(child: ChatBody()),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: ChatInput(
                                  composerKey: _composerKey,
                                  enhanceButtonKey: _enhanceBtnKey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ReleaseTourOverlay(controller: _tourController),
        ],
      ),
    );
  }
}

class _TopBarSquareButton extends StatelessWidget {
  const _TopBarSquareButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 40,
      height: 40,
      child: Material(
        color: colors.surfaceContainerHigh.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, size: 19, color: colors.onSurface),
          ),
        ),
      ),
    );
  }
}
