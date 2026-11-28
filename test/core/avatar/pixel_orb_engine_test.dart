import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_engine.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_seed.dart';

Uint32List _frame(
  String seed,
  double t, {
  int grid = 8,
  double think = 0,
  double voice = 0,
  double stream = 0,
  double pulseAge = 99,
}) {
  final buffer = PixelOrbFrameBuffer(grid);
  buffer.solve(
    genome: PixelOrbEngine.genomeFor(seed),
    timeSec: t,
    thinkMix: think,
    voiceMix: voice,
    streamMix: stream,
    streamPhase: stream * t,
    pulseAge: pulseAge,
  );
  return Uint32List.fromList(buffer.argbPixels);
}

void main() {
  const seed = 'av1_2307e864';

  test('the same seed always gives the same genome and frame', () {
    final a = PixelOrbEngine.genomeFor(seed);
    final b = PixelOrbEngine.genomeFor(seed);
    expect(identical(a, b), isTrue, reason: 'cached');
    expect(_frame(seed, 3.0), _frame(seed, 3.0));
  });

  test('different seeds look different', () {
    expect(_frame('av1_2307e864', 3.0), isNot(_frame('av1_36ab2523', 3.0)));
  });

  test('a missing seed falls back to a stable look for the key', () {
    final a = PixelOrbEngine.genomeFor(null, fallbackKey: 'python_coder');
    final b = PixelOrbEngine.genomeFor('av1_36ab2523');
    expect(a.seedInt, b.seedInt);
    expect(PixelOrbEngine.accentColor(null, fallbackKey: 'python_coder'),
        PixelOrbEngine.accentColor('av1_36ab2523'));
  });

  test('every pixel is opaque and the grid is fully written', () {
    final frame = _frame(seed, 1.7);
    expect(frame, hasLength(64));
    for (final px in frame) {
      expect(px >>> 24, 0xFF);
    }
  });

  test('time moves the pattern, and a still clock does not', () {
    expect(_frame(seed, 1.0), isNot(_frame(seed, 4.0)));
    expect(_frame(seed, 2.0), _frame(seed, 2.0));
  });

  test('the activity effects change the frame', () {
    final calm = _frame(seed, 3.0);
    expect(_frame(seed, 3.0, think: 1), isNot(calm));
    expect(_frame(seed, 3.0, voice: 1), isNot(calm));
    expect(_frame(seed, 3.0, stream: 1), isNot(calm));
    expect(_frame(seed, 3.0, pulseAge: 0.3), isNot(calm));
  });

  test('eased mixes are continuous: a tiny mix is a tiny change', () {
    final a = _frame(seed, 3.0, think: 0);
    final b = _frame(seed, 3.0, think: 0.0005);
    var changed = 0;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) changed++;
    }
    expect(changed, lessThan(8));
  });

  test('the frame buffer resizes', () {
    final buffer = PixelOrbFrameBuffer(8);
    buffer.ensureGridSize(12);
    buffer.solve(genome: PixelOrbEngine.genomeFor(seed), timeSec: 1);
    expect(buffer.argbPixels, hasLength(144));
  });

  test('gradient noise is deterministic, bounded and continuous', () {
    final perm = PixelOrbEngine.genomeFor(seed).perm;
    var maxAbs = 0.0;
    for (var i = 0; i < 2000; i++) {
      final x = i * 0.137;
      final v = PixelOrbEngine.gradNoise3D(x, x * 0.71, x * 0.33, perm);
      expect(v, PixelOrbEngine.gradNoise3D(x, x * 0.71, x * 0.33, perm));
      maxAbs = v.abs() > maxAbs ? v.abs() : maxAbs;
      final v2 =
          PixelOrbEngine.gradNoise3D(x + 0.001, x * 0.71, x * 0.33, perm);
      expect((v - v2).abs(), lessThan(0.05));
    }
    expect(maxAbs, lessThan(1.6));
  });

  test('hslToArgb gives known colours', () {
    expect(PixelOrbEngine.hslToArgb(0, 1, 0.5), 0xFFFF0000);
    expect(PixelOrbEngine.hslToArgb(120, 1, 0.5), 0xFF00FF00);
    expect(PixelOrbEngine.hslToArgb(240, 1, 0.5), 0xFF0000FF);
    expect(PixelOrbEngine.hslToArgb(0, 0, 0.5), 0xFF808080);
    expect(PixelOrbEngine.hslToArgb(-120, 1, 0.5), 0xFF0000FF);
  });

  test('the genome cache stays bounded', () {
    for (var i = 0; i < 600; i++) {
      PixelOrbEngine.genomeFor(PixelOrbSeedGenerator.encode(i * 7919));
    }
    expect(PixelOrbEngine.cacheSize, lessThanOrEqualTo(256));
  });

  test('solving a frame is cheap enough for 120 fps', () {
    final buffer = PixelOrbFrameBuffer(8);
    final genome = PixelOrbEngine.genomeFor(seed);
    for (var i = 0; i < 50; i++) {
      buffer.solve(genome: genome, timeSec: i * 0.016, thinkMix: 1);
    }
    final sw = Stopwatch()..start();
    const frames = 500;
    for (var i = 0; i < frames; i++) {
      buffer.solve(
          genome: genome, timeSec: 5 + i * 0.016, thinkMix: 1, voiceMix: 0.5);
    }
    sw.stop();
    final perFrameUs = sw.elapsedMicroseconds / frames;
    // ignore: avoid_print
    print('PixelOrb solve: ${perFrameUs.toStringAsFixed(1)} us per 8x8 frame '
        '(desktop JIT; a 120 fps frame budget is 8333 us)');
    // Generous on purpose: this guards against an order-of-magnitude
    // regression, not against the exact figure.
    expect(perFrameUs, lessThan(2000));
  });
}
