import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_seed.dart';

double _hueDistance(String a, String b) {
  final d =
      (PixelOrbSeedGenerator.baseHueOf(a) - PixelOrbSeedGenerator.baseHueOf(b))
              .abs() %
          360.0;
  return d > 180 ? 360 - d : d;
}

void main() {
  group('Mulberry32 matches the JavaScript reference', () {
    // Reference values from Node, using the standard JS implementation.
    test('seed 0x12345678', () {
      final r = Mulberry32(0x12345678);
      expect(r.next(), closeTo(0.106152008753, 1e-11));
      expect(r.next(), closeTo(0.941276284168, 1e-11));
      expect(r.next(), closeTo(0.939870615257, 1e-11));
    });

    test('seed 0', () {
      final r = Mulberry32(0);
      expect(r.next(), closeTo(0.266429208685, 1e-11));
      expect(r.next(), closeTo(0.000329745701, 1e-11));
      expect(r.next(), closeTo(0.223272027448, 1e-11));
    });

    test('seed 0xdeadbeef (high bit set)', () {
      final r = Mulberry32(0xdeadbeef);
      expect(r.next(), closeTo(0.941369614098, 1e-11));
      expect(r.next(), closeTo(0.267195749795, 1e-11));
      expect(r.next(), closeTo(0.772033357527, 1e-11));
    });
  });

  group('seed format', () {
    test('minted seeds are av1_ plus 8 lowercase hex digits', () {
      for (var i = 0; i < 200; i++) {
        final seed = PixelOrbSeedGenerator.createUnique();
        expect(seed, matches(RegExp(r'^av1_[0-9a-f]{8}$')));
        expect(PixelOrbSeedGenerator.isValidSeed(seed), isTrue);
      }
    });

    test('validation is strict', () {
      expect(PixelOrbSeedGenerator.isValidSeed(null), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed(''), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av1_1234567'), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av1_123456789'), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av1_1234567G'), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av1_ABCDEF12'), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av2_abcdef12'), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av1_abcdef12\n'), isFalse);
      expect(PixelOrbSeedGenerator.isValidSeed('av1_abcdef12'), isTrue);
    });

    test('encode pads and masks to 32 bits', () {
      expect(PixelOrbSeedGenerator.encode(0xAB), 'av1_000000ab');
      expect(PixelOrbSeedGenerator.encode(0x1FFFFFFFF), 'av1_ffffffff');
    });

    test('parseSeed reads a valid seed and hashes anything else', () {
      expect(PixelOrbSeedGenerator.parseSeed('av1_000000ff'), 255);
      final a = PixelOrbSeedGenerator.parseSeed('legacy-id');
      expect(a, PixelOrbSeedGenerator.parseSeed('legacy-id'));
      expect(a, inInclusiveRange(0, 0xFFFFFFFF));
      expect(PixelOrbSeedGenerator.parseSeed(''),
          PixelOrbSeedGenerator.parseSeed('agent'));
    });
  });

  group('legacy fallback is stable', () {
    // Pinned against the same FNV-1a variant run in Node: these must never
    // change, or existing personas would change their look.
    test('the default personas', () {
      expect(PixelOrbSeedGenerator.fromLegacyKey('general_assistant'),
          'av1_2307e864');
      expect(
          PixelOrbSeedGenerator.fromLegacyKey('python_coder'), 'av1_36ab2523');
      expect(PixelOrbSeedGenerator.fromLegacyKey('socratic_tutor'),
          'av1_4d606010');
      expect(PixelOrbSeedGenerator.fromLegacyKey('creative_writer'),
          'av1_c6e12335');
    });

    test('ignores case and surrounding spaces, differs per key', () {
      expect(PixelOrbSeedGenerator.fromLegacyKey('  Python_Coder '),
          PixelOrbSeedGenerator.fromLegacyKey('python_coder'));
      expect(PixelOrbSeedGenerator.fromLegacyKey('a'),
          isNot(PixelOrbSeedGenerator.fromLegacyKey('b')));
    });

    test('the four default personas are well spaced in hue', () {
      final seeds = [
        for (final k in [
          'general_assistant',
          'python_coder',
          'socratic_tutor',
          'creative_writer',
        ])
          PixelOrbSeedGenerator.fromLegacyKey(k),
      ];
      for (var i = 0; i < seeds.length; i++) {
        for (var j = i + 1; j < seeds.length; j++) {
          expect(_hueDistance(seeds[i], seeds[j]), greaterThan(40));
        }
      }
    });
  });

  group('createUnique', () {
    test('is reproducible with a seeded random', () {
      final a = PixelOrbSeedGenerator.createUnique(random: math.Random(7));
      final b = PixelOrbSeedGenerator.createUnique(random: math.Random(7));
      expect(a, b);
    });

    test('never returns an existing seed', () {
      final rng = math.Random(1);
      final existing = <String>[];
      for (var i = 0; i < 100; i++) {
        final s = PixelOrbSeedGenerator.createUnique(
          existingSeeds: existing,
          random: rng,
        );
        expect(existing, isNot(contains(s)));
        existing.add(s);
      }
    });

    test('hue spacing keeps consecutive creations apart', () {
      final rng = math.Random(42);
      final seeds = <String>[];
      for (var i = 0; i < 8; i++) {
        seeds.add(PixelOrbSeedGenerator.createUnique(
            existingSeeds: seeds, random: rng));
      }
      for (var i = 1; i < seeds.length; i++) {
        var nearest = 360.0;
        for (var j = 0; j < i; j++) {
          nearest = math.min(nearest, _hueDistance(seeds[i], seeds[j]));
        }
        expect(nearest, greaterThan(12), reason: 'seed $i too close');
      }
    });

    test('a mood narrows the hue family', () {
      final rng = math.Random(3);
      for (var i = 0; i < 20; i++) {
        final s = PixelOrbSeedGenerator.createUnique(
          mood: PixelOrbMood.emerald,
          random: rng,
        );
        expect(
            PixelOrbSeedGenerator.baseHueOf(s), inInclusiveRange(138.0, 178.0));
      }
    });
  });

  group('swarms and subagents', () {
    test('createSwarmSeeds returns count distinct valid seeds', () {
      final seeds =
          PixelOrbSeedGenerator.createSwarmSeeds(6, random: math.Random(5));
      expect(seeds, hasLength(6));
      expect(seeds.toSet(), hasLength(6));
      expect(seeds.every(PixelOrbSeedGenerator.isValidSeed), isTrue);
    });

    test('swarm members are mutually apart in hue', () {
      final seeds =
          PixelOrbSeedGenerator.createSwarmSeeds(5, random: math.Random(11));
      for (var i = 1; i < seeds.length; i++) {
        var nearest = 360.0;
        for (var j = 0; j < i; j++) {
          nearest = math.min(nearest, _hueDistance(seeds[i], seeds[j]));
        }
        expect(nearest, greaterThan(8));
      }
    });

    test('a harmonised subagent stays in its parent family', () {
      const parent = 'av1_2307e864';
      final siblings = <String>[];
      for (var i = 0; i < 4; i++) {
        final s = PixelOrbSeedGenerator.createSubagentSeed(
          parentSeed: parent,
          siblingSeeds: siblings,
          harmonizeWithParent: true,
          random: math.Random(i + 1),
        );
        final d = _hueDistance(s, parent);
        expect(d, inInclusiveRange(18.0, 75.0));
        expect(s, isNot(parent));
        siblings.add(s);
      }
    });

    test('an unharmonised subagent differs from parent and siblings', () {
      const parent = 'av1_2307e864';
      final s = PixelOrbSeedGenerator.createSubagentSeed(
        parentSeed: parent,
        siblingSeeds: const ['av1_36ab2523'],
        random: math.Random(9),
      );
      expect(s, isNot(parent));
      expect(s, isNot('av1_36ab2523'));
      expect(PixelOrbSeedGenerator.isValidSeed(s), isTrue);
    });
  });
}
