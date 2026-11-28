import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_avatar.dart';
import 'package:pocketllm_lite/core/avatar/pixel_orb_engine.dart';

Widget _host(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  const seed = 'av1_2307e864';

  testWidgets('a static orb paints once and schedules no more frames',
      (tester) async {
    await tester.pumpWidget(_host(const PixelOrbAvatar(seed: seed, size: 40)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(PixelOrbAvatar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a calm orb keeps animating', (tester) async {
    await tester.pumpWidget(_host(const PixelOrbAvatar(
      seed: seed,
      size: 40,
      motion: PixelOrbMotion.calm,
    )));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion holds the orb still', (tester) async {
    await tester.pumpWidget(_host(
      const PixelOrbAvatar(
        seed: seed,
        size: 40,
        motion: PixelOrbMotion.streaming,
      ),
      disableAnimations: true,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('motion changes ease and then settle back to rest',
      (tester) async {
    Widget build(PixelOrbMotion m) =>
        _host(PixelOrbAvatar(seed: seed, size: 40, motion: m));

    await tester.pumpWidget(build(PixelOrbMotion.thinking));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isTrue);

    await tester.pumpWidget(build(PixelOrbMotion.staticFrame));
    // Ease out: it is still moving just after the switch...
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue);
    // ...and fully stopped once settled.
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('changing the seed repaints without errors', (tester) async {
    await tester.pumpWidget(_host(const PixelOrbAvatar(seed: seed)));
    await tester.pumpWidget(_host(const PixelOrbAvatar(seed: 'av1_36ab2523')));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a missing seed still renders from the fallback key',
      (tester) async {
    await tester.pumpWidget(_host(
      const PixelOrbAvatar(seed: null, fallbackKey: 'python_coder'),
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping an orb in a row still reaches the row', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(
      InkWell(
        onTap: () => taps++,
        child: const PixelOrbAvatar(seed: seed, size: 48),
      ),
    ));
    await tester.tap(find.byType(PixelOrbAvatar));
    await tester.pump();
    expect(taps, 1);
    // The ripple runs and then settles.
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isTrue);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('an orb is hidden from screen readers unless labelled',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const PixelOrbAvatar(seed: seed)));
    expect(find.bySemanticsLabel('Python Coder avatar'), findsNothing);

    await tester.pumpWidget(_host(const PixelOrbAvatar(
      seed: seed,
      semanticLabel: 'Python Coder avatar',
    )));
    expect(find.bySemanticsLabel('Python Coder avatar'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a ring does not break layout and keeps the size',
      (tester) async {
    await tester.pumpWidget(_host(PixelOrbAvatar(
      seed: seed,
      size: 56,
      ringColor: Colors.purple,
      ringWidth: 2.5,
    )));
    expect(tester.getSize(find.byType(PixelOrbAvatar)), const Size(56, 56));
  });

  testWidgets('the swarm cluster shows an overflow chip', (tester) async {
    await tester.pumpWidget(_host(const PixelOrbSwarmCluster(
      seeds: [
        'av1_2307e864',
        'av1_36ab2523',
        'av1_4d606010',
        'av1_c6e12335',
        'av1_00000001',
        'av1_00000002',
      ],
      maxVisible: 4,
    )));
    expect(find.byType(PixelOrbAvatar), findsNWidgets(4));
    expect(find.text('+2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
