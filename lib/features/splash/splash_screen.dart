import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../chat/presentation/providers/chat_provider.dart';
import '../launcher/launcher_provider.dart';
import '../sharing/providers/share_provider.dart';
import 'widgets/botanical_matrix_splash.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _launchTimer;

  @override
  void initState() {
    super.initState();
    // Allow enough time for the 3.1s stem-to-blossom bloom and living wind
    // sway to be clearly enjoyed before navigating.
    _launchTimer = Timer(
      const Duration(milliseconds: 4600),
      _checkFirstLaunch,
    );
  }

  @override
  void dispose() {
    _launchTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkFirstLaunch() async {
    if (!mounted) return;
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
        ) ==
        true;
    final hasCompletedCinematicOnboarding = storage.getSetting(
          AppConstants.cinematicOnboardingCompletedKey,
          defaultValue: false,
        ) ==
        true;
    final needsOnboarding = isFirstLaunch || !hasCompletedCinematicOnboarding;
    // A launcher shortcut or Quick Settings tile that started the app.
    final launchAction =
        await ref.read(launcherActionServiceProvider).takeInitialAction();
    if (launchAction != null && !needsOnboarding && mounted) {
      applyLauncherAction(
        launchAction,
        router: GoRouter.of(context),
        newChat: ref.read(chatProvider.notifier).newChat,
      );
      return;
    }

    if (mounted) {
      if (needsOnboarding) {
        context.go('/onboarding');
      } else {
        context.go('/chat');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle =
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: const Scaffold(
        body: SizedBox.expand(
          child: BotanicalMatrixSplash(),
        ),
      ),
    );
  }
}
