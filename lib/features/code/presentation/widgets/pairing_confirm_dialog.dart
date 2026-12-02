import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/navigation.dart';
import '../../../../design_system/design_system.dart';
import '../../services/bridge_pairing_service.dart';

/// Asks the user before a `blorple://pair` link adds a bridge or replaces the
/// token of one already paired. Any web page or installed app can open such a
/// link, so pairing never happens silently.
///
/// Waits briefly for the first frame when the link opened the app.
Future<bool> confirmBridgePairing(
  BridgePairingPayload payload, {
  required bool replacing,
}) async {
  BuildContext? context = rootNavigatorKey.currentContext;
  for (var i = 0; context == null && i < 40; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    context = rootNavigatorKey.currentContext;
  }
  if (context == null || !context.mounted) return false;
  return showGlassConfirmDialog(
    context: context,
    icon: LucideIcons.terminal,
    title: replacing ? 'Replace bridge?' : 'Pair bridge?',
    message: '${payload.name}\n${payload.host}:${payload.port}',
    confirmLabel: replacing ? 'Replace' : 'Pair',
  );
}
