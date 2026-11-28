import 'dart:math' as math;

/// Optional colour-harmony biases when minting new random seeds.
///
/// Even with a mood set, every minted seed still produces a unique pattern and
/// hue; the mood only narrows the base hue to a family.
enum PixelOrbMood {
  any,

  /// Forest → emerald → mint (research, document Q&A).
  emerald,

  /// Plum → crimson → coral (code review, analysis).
  orchid,

  /// Olive → warm gold → lemon (planning, orchestration).
  gold,

  /// Eggplant → violet → electric pink (creative, voice).
  fuchsia,

  /// Rust → orange → honey amber (ops, deploy, tools).
  ember,
}

/// The standard 32-bit Mulberry32 generator.
///
/// This is the published algorithm (the one most JavaScript code uses), so the
/// same seed gives the same sequence in Dart and in JS. Values are checked
/// against Node in `test/core/avatar/pixel_orb_seed_test.dart`.
class Mulberry32 {
  Mulberry32(int seed) : _state = seed & _mask;

  static const int _mask = 0xFFFFFFFF;
  int _state;

  /// The next value in [0.0, 1.0).
  double next() {
    _state = (_state + 0x6D2B79F5) & _mask;
    var t = mul32(_state ^ (_state >>> 15), _state | 1);
    t = (t ^ ((t + mul32(t ^ (t >>> 7), t | 61)) & _mask)) & _mask;
    return ((t ^ (t >>> 14)) & _mask) / 4294967296.0;
  }

  /// Unsigned 32-bit multiply, equal to JavaScript's `Math.imul(a, b) >>> 0`.
  /// Written with 16-bit halves so it is also exact when Dart runs as JS.
  static int mul32(int a, int b) {
    final aLo = a & 0xFFFF;
    final aHi = (a >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final lo = aLo * bLo;
    final mid = (aHi * bLo + aLo * bHi) & 0xFFFF;
    return (lo + (mid << 16)) & _mask;
  }
}

/// Mints and reads versioned avatar seeds: `av1_` plus 8 lowercase hex digits
/// (a 32-bit value). Pure Dart, so repositories, isolates, migrations and
/// agent orchestrators can all use it.
class PixelOrbSeedGenerator {
  PixelOrbSeedGenerator._();

  static const String prefix = 'av1_';
  static final math.Random _secureRng = math.Random.secure();
  static final RegExp _format = RegExp(r'^av1_[0-9a-f]{8}$');

  static const Map<PixelOrbMood, List<(double, double)>> _moodRanges = {
    PixelOrbMood.any: [(0, 360)],
    PixelOrbMood.emerald: [(138, 178)],
    PixelOrbMood.orchid: [(312, 355)],
    PixelOrbMood.gold: [(46, 78)],
    PixelOrbMood.fuchsia: [(282, 315)],
    PixelOrbMood.ember: [(14, 38)],
  };

  /// Whether [seed] is exactly `av1_` followed by 8 lowercase hex digits.
  static bool isValidSeed(String? seed) =>
      seed != null && _format.hasMatch(seed);

  /// Encodes an unsigned 32-bit value as `av1_xxxxxxxx`.
  static String encode(int uint32) =>
      '$prefix${(uint32 & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0')}';

  /// Reads a valid seed as a number, or hashes any other string (a legacy id
  /// or name) deterministically.
  static int parseSeed(String seedOrFallback) {
    if (isValidSeed(seedOrFallback)) {
      return int.parse(seedOrFallback.substring(prefix.length), radix: 16);
    }
    return _fnv1a32(seedOrFallback.isEmpty ? 'agent' : seedOrFallback);
  }

  /// A deterministic seed derived from a stable key such as a persona id.
  /// Used to give records that predate avatars the same look on every device.
  static String fromLegacyKey(String legacyKey) =>
      encode(_fnv1a32(legacyKey.trim().toLowerCase()));

  /// The orb's primary hue in [0, 360), identical to what the engine uses.
  static double baseHueOf(String seed) =>
      Mulberry32(parseSeed(seed)).next() * 360.0;

  /// Mints a random seed for a new persona or agent.
  ///
  /// With [useHueSpacing], picks the candidate whose hue is farthest from the
  /// most recent [existingSeeds], so consecutive creations never look alike.
  /// Pass [random] to make minting reproducible (tests).
  static String createUnique({
    Iterable<String> existingSeeds = const [],
    PixelOrbMood mood = PixelOrbMood.any,
    bool useHueSpacing = true,
    math.Random? random,
  }) {
    final rng = random ?? _secureRng;
    final existingList = existingSeeds.where((s) => s.isNotEmpty).toList();
    final existingSet = existingList.toSet();
    final recentHues = existingList
        .skip(math.max(0, existingList.length - 8))
        .map(baseHueOf)
        .toList();

    final wanted = (useHueSpacing && recentHues.isNotEmpty) ? 32 : 1;
    final candidates = <(String, double)>[];

    var attempts = 0;
    while (candidates.length < wanted && attempts < 600) {
      attempts++;
      final cand = encode(_nextUint32(rng));
      if (existingSet.contains(cand)) continue;
      final hue = baseHueOf(cand);
      if (_hueInMood(hue, mood)) candidates.add((cand, hue));
    }

    if (candidates.isEmpty) return encode(_nextUint32(rng));
    if (!useHueSpacing || recentHues.isEmpty) return candidates.first.$1;

    var bestSeed = candidates.first.$1;
    var bestMinDist = -1.0;
    for (final (seed, hue) in candidates) {
      var minDist = 360.0;
      for (final other in recentHues) {
        final dist = _circularHueDistance(hue, other);
        if (dist < minDist) minDist = dist;
      }
      if (minDist > bestMinDist) {
        bestMinDist = minDist;
        bestSeed = seed;
      }
    }
    return bestSeed;
  }

  /// Mints a seed for a spawned subagent.
  ///
  /// With [harmonizeWithParent], the hue stays within 18°–75° of the parent
  /// (a visible family resemblance) while staying apart from [siblingSeeds].
  static String createSubagentSeed({
    required String parentSeed,
    Iterable<String> siblingSeeds = const [],
    bool harmonizeWithParent = false,
    math.Random? random,
  }) {
    final rng = random ?? _secureRng;
    if (!harmonizeWithParent) {
      return createUnique(
        existingSeeds: [parentSeed, ...siblingSeeds],
        random: rng,
      );
    }

    final parentHue = baseHueOf(parentSeed);
    final avoid = [parentSeed, ...siblingSeeds];
    final avoidSet = avoid.toSet();
    final avoidHues = avoid.map(baseHueOf).toList();

    String? best;
    var bestScore = -1.0;
    for (var i = 0; i < 320; i++) {
      final cand = encode(_nextUint32(rng));
      if (avoidSet.contains(cand)) continue;
      final hue = baseHueOf(cand);
      final toParent = _circularHueDistance(hue, parentHue);
      if (toParent < 18.0 || toParent > 75.0) continue;

      var minSibling = 360.0;
      for (final h in avoidHues) {
        final d = _circularHueDistance(hue, h);
        if (d < minSibling) minSibling = d;
      }
      if (minSibling > bestScore) {
        bestScore = minSibling;
        best = cand;
      }
    }
    // The family window is 114° wide; failing 320 draws is astronomically
    // unlikely, but never return nothing.
    return best ?? createUnique(existingSeeds: avoid, random: rng);
  }

  /// Mints [count] mutually hue-spaced seeds in one call, for a swarm.
  static List<String> createSwarmSeeds(
    int count, {
    Iterable<String> existingSeeds = const [],
    PixelOrbMood mood = PixelOrbMood.any,
    math.Random? random,
  }) {
    final result = <String>[];
    final pool = <String>[...existingSeeds];
    for (var i = 0; i < count; i++) {
      final seed = createUnique(
        existingSeeds: pool,
        mood: mood,
        random: random,
      );
      result.add(seed);
      pool.add(seed);
    }
    return result;
  }

  static int _nextUint32(math.Random rng) {
    final hi = rng.nextInt(0x10000);
    final lo = rng.nextInt(0x10000);
    return ((hi << 16) | lo) & 0xFFFFFFFF;
  }

  static int _fnv1a32(String input) {
    var h = 0x811C9DC5;
    for (final code in input.codeUnits) {
      h ^= code;
      h = Mulberry32.mul32(h, 0x01000193);
    }
    h ^= h >>> 16;
    h = Mulberry32.mul32(h, 0x85EBCA6B);
    h ^= h >>> 13;
    h = Mulberry32.mul32(h, 0xC2B2AE35);
    h ^= h >>> 16;
    return h & 0xFFFFFFFF;
  }

  static bool _hueInMood(double hue, PixelOrbMood mood) {
    for (final (lo, hi) in _moodRanges[mood]!) {
      if (hue >= lo && hue <= hi) return true;
    }
    return false;
  }

  static double _circularHueDistance(double a, double b) {
    final d = (a - b).abs() % 360.0;
    return d > 180.0 ? 360.0 - d : d;
  }
}
