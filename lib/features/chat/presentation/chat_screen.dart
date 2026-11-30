import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/onboarding/release_tour_engine.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/ascii_art_engine/ascii_art_engine.dart';
import '../../../core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/model_manager_provider.dart';
import '../../../services/storage_service.dart';
import '../../media/presentation/screens/media_gallery_screen.dart';
import 'dialogs/chat_settings_dialog.dart';
import 'providers/chat_provider.dart';
import 'providers/models_provider.dart';
import 'widgets/active_persona_orb.dart';
import 'widgets/chat_body.dart';
import 'widgets/chat_input.dart';
import 'widgets/chat_overflow_menu.dart';
import 'widgets/model_picker_chip.dart';
import 'widgets/model_setup_sheet.dart';
import 'widgets/pocket_glass_sidebar.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    this.animateChromeEntrance = false,
  });

  /// When `true` (arriving straight from the onboarding shark dive), the
  /// foreground chrome gently fades in while the shark continues swimming
  /// seamlessly underneath without a route cross-fade freeze.
  final bool animateChromeEntrance;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  final LiquidGlassSidebarController _sidebarController =
      LiquidGlassSidebarController();
  final PocketSidebarFilterController _sidebarFilterController =
      PocketSidebarFilterController();
  late final ReleaseTourController _tourController;

  final GlobalKey _menuBtnKey = GlobalKey(debugLabel: 'tour_menu_btn');
  final GlobalKey _composerKey = GlobalKey(debugLabel: 'tour_composer');
  final GlobalKey _enhanceBtnKey = GlobalKey(debugLabel: 'tour_enhance_btn');
  final GlobalKey _sidebarToolsKey =
      GlobalKey(debugLabel: 'tour_sidebar_tools');
  final GlobalKey _modelPickerKey = GlobalKey(debugLabel: 'tour_model_picker');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tourController = ReleaseTourController(
      storage: StorageReleaseTourStorage(ref.read(storageServiceProvider)),
      releases: ReleaseTourRegistry.buildReleases(
        composerKey: _composerKey,
        enhanceButtonKey: _enhanceBtnKey,
        menuButtonKey: _menuBtnKey,
        sidebarToolsKey: _sidebarToolsKey,
        modelPickerKey: _modelPickerKey,
        onOpenSidebar: _sidebarController.open,
        onCloseSidebar: _sidebarController.close,
      ),
      onCompleteOrSkip: _sidebarController.close,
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
    _sidebarFilterController.dispose();
    _tourController.dispose();
    super.dispose();
  }

  Future<void> _maybeStartReleaseTour() async {
    try {
      if (widget.animateChromeEntrance) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        if (!mounted) return;
      }
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      await _tourController.maybeStartForVersion(info.version);
    } catch (_) {
      // Ignore in widget tests / environments without platform package info.
    }
  }

  Future<void> _replayCurrentTour() async {
    var version = '1.0.58';
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.version;
    } catch (_) {}
    if (!mounted) return;
    await _tourController.startTour(version, force: true);
    if (!_tourController.isVisible && mounted) {
      await _tourController.startTour('1.0.58', force: true);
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
      animation: _tourController,
      builder: (context, child) {
        return PopScope(
          canPop: !_tourController.isBlockingOverlay,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _tourController.isBlockingOverlay) {
              unawaited(_tourController.skip());
            }
          },
          child: child!,
        );
      },
      child: ReleaseTourOverlay(
        controller: _tourController,
        child: LiquidGlassSidebarScaffold(
          controller: _sidebarController,
          sidebarHeader: PocketGlassSidebarHeader(
            controller: _sidebarController,
            filterController: _sidebarFilterController,
          ),
          sidebarBody: PocketGlassSidebarBody(
            controller: _sidebarController,
            filterController: _sidebarFilterController,
            toolsTileKey: _sidebarToolsKey,
            onReplayTour: _replayCurrentTour,
          ),
          sidebarFooter: PocketGlassSidebarFooter(
            controller: _sidebarController,
          ),
          body: Scaffold(
            backgroundColor: isDark
                ? AsciiEnginePalette.dark.frameBg
                : AsciiEnginePalette.light.frameBg,
            body: Stack(
              fit: StackFit.expand,
              children: [
                // Full-bleed autonomous + touch-reactive ASCII & Halftone Bitmap Shark.
                // Crisp & interactive in the empty stage; smoothly dims to 0.13
                // opacity and ignores pointer hits during active conversations.
                Positioned.fill(
                  child: InteractiveSharkCanvas(
                    dimmedForActiveChat: hasConversation,
                    interactive: !hasConversation,
                  ),
                ),

                // Foreground Chat UI (fades smoothly over the live swimming
                // shark when arriving directly from the onboarding dive).
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: widget.animateChromeEntrance ? 0.0 : 1.0,
                    end: 1.0,
                  ),
                  duration: widget.animateChromeEntrance
                      ? const Duration(milliseconds: 360)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  builder: (context, t, child) {
                    if (t >= 0.999) return child!;
                    return Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, (1.0 - t) * 14.0),
                        child: child,
                      ),
                    );
                  },
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        // Minimal sleek top bar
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
                              const ActivePersonaOrb(size: 32),
                              const SizedBox(width: 8),
                              Expanded(
                                key: _modelPickerKey,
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
                                          title: hasConversation
                                              ? _resolveTitle(
                                                  storage,
                                                  sessionId,
                                                  firstUserLine,
                                                )
                                              : null,
                                          models: models,
                                          selectedId: selectedModel,
                                          activeLoadedId: activeLoadedId,
                                          onGetModels: () =>
                                              showModelSetupSheet(context),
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
                                      onPressed: () =>
                                          showModelSetupSheet(context),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              _TopBarSquareButton(
                                icon: LucideIcons.squarePen,
                                tooltip: 'New chat',
                                onTap: () {
                                  haptic();
                                  ref.read(chatProvider.notifier).newChat();
                                },
                              ),
                              const SizedBox(width: 6),
                              ChatOverflowMenu(
                                modelLoaded: activeLoadedId != null,
                                onSelected: (action) {
                                  haptic();
                                  switch (action) {
                                    case ChatMenuAction.chatSettings:
                                      showDialog<void>(
                                        context: context,
                                        barrierColor: colorScheme.scrim
                                            .withValues(alpha: 0.26),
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
                ),
              ],
            ),
          ),
        ),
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
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 42,
        height: 42,
        child: GlassPanel(
          radius: 14,
          density: GlassDensity.thin,
          shadow: true,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Center(
                child: Icon(icon, size: 19, color: colors.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
