import 'core/build_config.dart';
import 'features/model_browser/providers/download_resume_provider.dart';
import 'core/localization/app_locale.dart';
import 'l10n/app_localizations.dart';
import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_constants.dart';
import 'core/navigation.dart';
import 'core/theme/app_theme.dart';
import 'design_system/design_system.dart';
import 'core/router.dart';
import 'features/launcher/launcher_provider.dart';
import 'features/sharing/providers/share_provider.dart';
import 'features/code/providers/code_providers.dart';
import 'core/providers.dart';
import 'core/theme/theme_provider.dart';
import 'core/widgets/update_dialog.dart';
import 'services/interrupted_reply_store.dart';
import 'services/storage_service.dart';
import 'services/error_log_service.dart';
import 'services/update_service.dart';

import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'package:cactus/cactus.dart' as cactus;
import 'services/network_policy_service.dart';
import 'services/local_memory_service.dart';
import 'services/app_secret_service.dart';
import 'services/background_task_service.dart';

bool _isUpdateDialogOpen = false;

void main() async {
  // Release builds write nothing to logcat: prompts, file paths and model
  // output must not leak through `adb logcat`. Errors still reach the local
  // error log.
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // PulsoIcon's licence asks to be shipped with the app. Registering it here
  // makes it appear on the Open-source licenses page.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['PulsoIcon (animated icons) and the icon sets it builds on'],
      await rootBundle.loadString('third_party/pulsoicon/LICENSE'),
    );
  });

  cactus.CactusConfig.isTelemetryEnabled = false;

  final storageService = StorageService();
  await storageService.init();
  // A reply that was being written when the app last stopped is saved to its
  // chat, so it is not lost.
  await InterruptedReplyStore(storageService).recover();
  final backgroundTaskService = BackgroundTaskService();
  await backgroundTaskService.init();
  await const AppSecretService().migrateLegacySecrets(storageService);
  await LocalMemoryService().init(storageService);

  AppIconStyleSetting.value = storageService.getSetting(
            AppConstants.animatedIconsKey,
            defaultValue: true,
          ) ==
          false
      ? AppIconStyle.classic
      : AppIconStyle.animated;

  NetworkPolicyService().init(storageService);

  final errorLogService = ErrorLogService();
  await errorLogService.init();
  _installErrorLogging(errorLogService);

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storageService),
        backgroundTaskServiceProvider.overrideWithValue(backgroundTaskService),
        errorLogServiceProvider.overrideWithValue(errorLogService),
      ],
      child: const PocketLLMApp(),
    ),
  );

  // Keep the native splash up until Flutter has actually painted its first
  // frame. Removing it before runApp leaves a blank frame while the router and
  // theme are built.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    FlutterNativeSplash.remove();
  });

  // Check for updates only if explicitly allowed and not in Strict Offline Mode.
  if (BuildConfig.updaterAvailable &&
      !NetworkPolicyService().isStrictOfflineMode &&
      NetworkPolicyService().isAutoUpdateCheckEnabled) {
    Future.delayed(const Duration(seconds: 3), () {
      _checkForUpdates();
    });
  }
}

// Check for updates from GitHub releases
Future<void> _checkForUpdates() async {
  if (_isUpdateDialogOpen || NetworkPolicyService().isStrictOfflineMode) return;
  try {
    final updateService = UpdateService();
    final result = await updateService.checkForUpdates();

    if (result.updateAvailable && result.release != null) {
      unawaited(updateService.notifyUpdateAvailable(result.release!));
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted && !_isUpdateDialogOpen) {
        _isUpdateDialogOpen = true;
        try {
          await UpdateDialog.show(context, result.release!);
        } finally {
          _isUpdateDialogOpen = false;
        }
      }
    }
  } catch (e) {
    // Silently fail - don't interrupt user experience for update check failures
    debugPrint('Update check failed: $e');
  }
}

void _installErrorLogging(ErrorLogService errorLogService) {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    errorLogService.logFlutterError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    errorLogService.logCritical(
      category: ErrorCategory.storage,
      message: 'Unexpected app error',
      details: error.toString(),
      stackTrace: stack.toString(),
      suggestedFix: 'Restart the app. If this repeats, export the error log.',
    );
    return false;
  };
}

class PocketLLMApp extends ConsumerStatefulWidget {
  const PocketLLMApp({super.key});

  @override
  ConsumerState<PocketLLMApp> createState() => _PocketLLMAppState();
}

class _PocketLLMAppState extends ConsumerState<PocketLLMApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!BuildConfig.updaterAvailable ||
        NetworkPolicyService().isStrictOfflineMode ||
        !NetworkPolicyService().isAutoUpdateCheckEnabled) {
      return;
    }
    unawaited(_maybeRecheckOnResume());
  }

  Future<void> _maybeRecheckOnResume() async {
    final last = await UpdateService().getLastUpdateCheck();
    if (last != null && DateTime.now().difference(last).inHours < 6) {
      return;
    }
    await _checkForUpdates();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    ref.watch(shareCoordinatorProvider);
    ref.watch(launcherCoordinatorProvider);
    ref.watch(bridgePairingCoordinatorProvider);
    ref.watch(downloadResumeProvider);
    final themeMode = ref.watch(themeProvider);
    final locale = ref.watch(appLocaleProvider);

    return ThemeTransitionScope(
      child: Builder(
        builder: (context) => MaterialApp.router(
          title: 'Blorple',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          themeAnimationDuration:
              ThemeTransitionScope.maybeOf(context)?.isTransitioning == true
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}
