import '../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../sharing/providers/share_provider.dart';
import '../launcher/launcher_provider.dart';
import '../chat/presentation/providers/chat_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();

    // The wordmark fades in once the bloom is mostly open.
    _animController = AnimationController(
      duration: const Duration(milliseconds: 2200),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.55, 1, curve: Curves.easeOut),
    );

    _animController.forward();

    _checkFirstLaunch();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _checkFirstLaunch() async {
    await Future.delayed(const Duration(milliseconds: 2600));
    // A share that launched the app goes straight to the share screen.
    final launchShare =
        await ref.read(shareIntakeServiceProvider).takeInitialShare();
    if (launchShare != null &&
        await ref.read(shareProvider.notifier).ingest(launchShare)) {
      if (mounted) context.go('/share');
      return;
    }
    final storage = ref.read(storageServiceProvider);
    final isFirstLaunch = storage.getSetting(
      AppConstants.isFirstLaunchKey,
      defaultValue: true,
    );
    // A launcher shortcut or Quick Settings tile that started the app.
    final launchAction =
        await ref.read(launcherActionServiceProvider).takeInitialAction();
    if (launchAction != null && isFirstLaunch != true && mounted) {
      applyLauncherAction(
        launchAction,
        router: GoRouter.of(context),
        newChat: ref.read(chatProvider.notifier).newChat,
      );
      return;
    }

    if (mounted) {
      if (isFirstLaunch) {
        context.go('/onboarding');
      } else {
        context.go('/chat');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final screen = MediaQuery.sizeOf(context);
    // Fit the bloom and the wordmark on short (landscape) screens too.
    final bloomSize = (screen.shortestSide * 0.86)
        .clamp(120.0, 360.0)
        .clamp(0.0, screen.height * 0.5);

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              // The hyper bloom: opens from a seed, then turns and breathes.
              BloomBurst(size: bloomSize),
              const SizedBox(height: 8),
              FadeTransition(
                opacity: _fadeAnim,
                child: Column(
                  children: [
                    Text(
                      'PocketLLM',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your private AI companion',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 4),
            ],
          ),
        ),
      ),
    );
  }
}
