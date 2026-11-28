import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/chat/domain/models/chat_persona.dart';
import 'pixel_orb_seed.dart';

/// The one place that decides what an avatar seed is.
///
/// Personas, agents, subagents and swarms all mint and repair seeds here, so
/// every current and future multi-agent feature gets the same rules:
///
/// * a seed is minted once, stored, and never derived from a name, so renaming
///   does not change a look; only [reroll] does;
/// * records that predate avatars get a stable seed derived from their id, so
///   the same persona looks the same on every device and after a restore;
/// * new records are hue-spaced against the seeds already in use.
///
/// Pure Dart with no I/O, so it is safe in repositories, isolates and tests.
class AvatarIdentityService {
  const AvatarIdentityService();

  /// The seed for a record that predates avatars. Deterministic per [key].
  String legacySeed(String key) => PixelOrbSeedGenerator.fromLegacyKey(key);

  /// A fresh seed for a new persona or agent, hue-spaced from [existingSeeds].
  String mintSeed({
    Iterable<String?> existingSeeds = const [],
    PixelOrbMood mood = PixelOrbMood.any,
  }) =>
      PixelOrbSeedGenerator.createUnique(
        existingSeeds: _valid(existingSeeds),
        mood: mood,
      );

  /// A new seed for an explicit "Reroll". Never equals the current seed, and
  /// is spaced from [existingSeeds].
  String reroll({
    String? current,
    Iterable<String?> existingSeeds = const [],
    PixelOrbMood mood = PixelOrbMood.any,
  }) {
    final avoid = <String>[..._valid(existingSeeds)];
    if (current != null && current.isNotEmpty) avoid.add(current);
    return PixelOrbSeedGenerator.createUnique(
      existingSeeds: avoid,
      mood: mood,
    );
  }

  /// Seeds for [count] agents spawned together as a swarm, spaced from each
  /// other and from [existingSeeds].
  List<String> mintSwarm(
    int count, {
    Iterable<String?> existingSeeds = const [],
    PixelOrbMood mood = PixelOrbMood.any,
  }) =>
      PixelOrbSeedGenerator.createSwarmSeeds(
        count,
        existingSeeds: _valid(existingSeeds),
        mood: mood,
      );

  /// A seed for a subagent spawned by [parentSeed]. With [harmonize] its hue
  /// stays in the parent's family.
  String mintSubagent({
    required String parentSeed,
    Iterable<String?> siblingSeeds = const [],
    bool harmonize = true,
  }) =>
      PixelOrbSeedGenerator.createSubagentSeed(
        parentSeed: parentSeed,
        siblingSeeds: _valid(siblingSeeds),
        harmonizeWithParent: harmonize,
      );

  /// Returns [persona] with a valid seed. Unchanged when it already has one;
  /// otherwise it gets [legacySeed] of its id (never its name).
  ChatPersona ensureSeed(ChatPersona persona) {
    if (PixelOrbSeedGenerator.isValidSeed(persona.avatarSeed)) return persona;
    return persona.copyWith(avatarSeed: legacySeed(persona.id));
  }

  /// Returns [persona] with a valid seed, minting a hue-spaced one when it has
  /// none. Used when a persona is created.
  ChatPersona ensureSeedForNew(
    ChatPersona persona,
    Iterable<String?> existingSeeds,
  ) {
    if (PixelOrbSeedGenerator.isValidSeed(persona.avatarSeed)) return persona;
    return persona.copyWith(avatarSeed: mintSeed(existingSeeds: existingSeeds));
  }

  Iterable<String> _valid(Iterable<String?> seeds) => [
        for (final s in seeds)
          if (PixelOrbSeedGenerator.isValidSeed(s)) s!,
      ];
}

final avatarIdentityServiceProvider =
    Provider<AvatarIdentityService>((ref) => const AvatarIdentityService());
