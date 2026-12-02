import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/navigation.dart';
import '../../../../design_system/design_system.dart';
import '../../services/bridge_pairing_service.dart';

/// Asks the user before a `blorple://pair` link adds a bridge or replaces the
/// token of one already paired. Any web page or installed app can open such a
/// link, so pairing never happens silently.
Future<bool> confirmBridgePairing(
  BridgePairingPayload payload, {
  required bool replacing,
}) async {
  final context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return false;
  return showGlassConfirmDialog(
    context: context,
    icon: LucideIcons.terminal,
    title: replacing ? 'Replace bridge?' : 'Pair bridge?',
    message: '${payload.name}\n${payload.host}:${payload.port}',
    confirmLabel: replacing ? 'Replace' : 'Pair',
  );
}

/// Opens Code mode above the chat, so Back from it returns there instead of
/// closing the app.
void openCodeHome(GoRouter router) {
  router.go('/chat');
  unawaited(router.push<void>('/code'));
}

/// Completes once the splash and onboarding pages are gone. A dialog opened over
/// either is dismissed when that page is replaced, which would silently drop the
/// link that opened the app.
Future<void> waitForStartup(GoRouter router) async {
  bool starting() => const {'', '/splash', '/onboarding'}
      .contains(router.routerDelegate.currentConfiguration.uri.path);
  if (!starting()) return;
  final left = Completer<void>();
  void check() {
    if (!starting() && !left.isCompleted) left.complete();
  }

  router.routerDelegate.addListener(check);
  await left.future;
  router.routerDelegate.removeListener(check);
  // The navigator swaps pages in the next frame.
  await WidgetsBinding.instance.endOfFrame;
}
