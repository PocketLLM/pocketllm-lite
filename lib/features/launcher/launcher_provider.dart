import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router.dart';
import '../../services/launcher_action_service.dart';
import '../chat/presentation/providers/chat_provider.dart';

final launcherActionServiceProvider = Provider<LauncherActionService>((ref) {
  final service = LauncherActionService();
  ref.onDispose(service.dispose);
  return service;
});

/// Opens the right screen for a launcher shortcut or Quick Settings tile.
void applyLauncherAction(
  LauncherAction action, {
  required GoRouter router,
  required void Function() newChat,
}) {
  switch (action) {
    case LauncherAction.newChat:
      newChat();
      router.go('/chat');
    case LauncherAction.modelStore:
      router.go('/settings/model-catalog');
  }
}

/// Listens for shortcut and tile taps while the app is open. A tap that
/// launched the app is picked up by the splash screen.
final launcherCoordinatorProvider = Provider<void>((ref) {
  final service = ref.watch(launcherActionServiceProvider);
  final subscription = service.actions.listen(
    (action) => applyLauncherAction(
      action,
      router: ref.read(routerProvider),
      newChat: ref.read(chatProvider.notifier).newChat,
    ),
  );
  ref.onDispose(subscription.cancel);
});
