import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design_system/design_system.dart';
import '../../services/network_policy_service.dart';
import '../navigation.dart';

class MlKitNotAllowed implements Exception {
  const MlKitNotAllowed();

  @override
  String toString() => 'Google ML Kit is not allowed.';
}

Future<bool>? _asking;

/// Google ML Kit sends Google diagnostic data, so nothing calls it before the
/// user agrees. Asks until the answer is yes, then remembers it.
Future<bool> askMlKitConsent() {
  if (NetworkPolicyService().isMlKitAllowed) return Future.value(true);
  return _asking ??= _ask().whenComplete(() => _asking = null);
}

Future<void> requireMlKitConsent() async {
  if (!await askMlKitConsent()) throw const MlKitNotAllowed();
}

Future<bool> _ask() async {
  final context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return false;
  final allowed = await showGlassConfirmDialog(
    context: context,
    icon: LucideIcons.shieldCheck,
    title: 'Allow Google ML Kit?',
    message: 'Text and images are processed on your phone. Google receives '
        'diagnostic data, including device details and a per-install ID.',
    confirmLabel: 'Allow',
    cancelLabel: 'Not now',
  );
  if (allowed) await NetworkPolicyService().setMlKitAllowed(true);
  return allowed;
}
