import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/avatar/avatar_identity_service.dart';
import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../core/providers.dart';
import '../providers/audio_provider.dart';
import '../providers/chat_provider.dart';

/// The active persona's living orb for the chat header. It rests calmly, speeds
/// up while the model is thinking, drifts while a reply streams, breathes while
/// you dictate, and eases back to calm when idle.
class ActivePersonaOrb extends ConsumerWidget {
  const ActivePersonaOrb({super.key, this.size = 32});

  final double size;

  static PixelOrbMotion motionFor({
    required bool listening,
    required bool generating,
    required bool hasContent,
  }) {
    if (listening) return PixelOrbMotion.voice;
    if (generating) {
      return hasContent ? PixelOrbMotion.streaming : PixelOrbMotion.thinking;
    }
    return PixelOrbMotion.calm;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final personaId =
        ref.watch(chatProvider.select((s) => s.activePersonaId)) ??
            'general_assistant';
    final motion = ref.watch(
      chatProvider.select(
        (s) => motionFor(
          listening: false,
          generating: s.isGenerating || s.isModelLoading,
          hasContent: s.streamingContent.isNotEmpty,
        ),
      ),
    );
    final listening = ref.watch(sttProvider.select((s) => s.isListening));
    final storage = ref.watch(storageServiceProvider);

    return ValueListenableBuilder(
      valueListenable: storage.personaBoxListenable,
      builder: (context, _, __) {
        final persona =
            storage.getPersonas().where((p) => p.id == personaId).firstOrNull;
        final seed = persona == null
            ? null
            : const AvatarIdentityService().ensureSeed(persona).avatarSeed;
        return PixelOrbAvatar(
          seed: seed,
          fallbackKey: personaId,
          size: size,
          ringWidth: 0,
          semanticLabel: persona == null
              ? 'Active persona'
              : 'Active persona: ${persona.name}',
          motion: listening ? PixelOrbMotion.voice : motion,
        );
      },
    );
  }
}
