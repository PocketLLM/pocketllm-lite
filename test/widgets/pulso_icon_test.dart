import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/widgets/pulso/pulso_icon.dart';
import 'package:pocketllm_lite/core/widgets/pulso/pulso_icon_data.g.dart';
import 'package:pocketllm_lite/core/widgets/pulso/pulso_icon_model.dart';
import 'package:pocketllm_lite/core/widgets/pulso/pulso_recipes.dart';

void main() {
  test('every bundled icon builds geometry and has a known recipe', () {
    expect(pulsoIconData.length, greaterThan(60));
    for (final data in pulsoIconData.values) {
      expect(data.nodes, isNotEmpty, reason: data.key);
      for (final node in data.nodes) {
        final path = buildShapePath(node);
        final bounds = path.getBounds();
        expect(bounds.width == 0 && bounds.height == 0, isFalse,
            reason: '${data.key} ${node.tag} produced no geometry');
        final motion = node.motion;
        if (motion != null) {
          final state = pulsoRecipeFor(motion);
          expect(state.values, isNotEmpty,
              reason: '${data.key} uses unknown recipe ${motion.recipe}');
        }
      }
    }
  });

  test('every recipe ends at the resting values', () {
    const recipes = [
      'draw',
      'drawBack',
      'drawOut',
      'redraw',
      'pop',
      'press',
      'spin',
      'turn',
      'ring',
      'beat',
      'pulse',
      'slide',
      'shoot',
      'bounce',
      'shake',
      'tilt',
      'swing',
      'lift',
      'blink',
      'flip',
      'open',
      'fold',
      'fade',
      'twinkle',
      'float',
      'grow',
      'drop',
      'rise',
      'stamp',
      'jelly',
      'roll',
      'sway',
      'flicker',
      'wobble',
      'growX',
    ];
    for (final name in recipes) {
      final state = pulsoRecipeFor(PulsoMotion(name, x: 1, y: 1, a: 0));
      expect(state.values, isNotEmpty, reason: name);
      for (final prop in state.values.keys) {
        final end = state.sample(prop, state.totalSeconds + 1);
        final rest = pulsoRestValue(prop);
        // `spin` and `roll` finish a full turn, which looks identical to rest.
        if (prop == PulsoProp.rotate && (name == 'spin' || name == 'roll')) {
          expect((end % 360).abs() < 0.001 || (end.abs() - 360).abs() < 0.001,
              isTrue,
              reason: '$name rotate ended at $end');
          continue;
        }
        expect(end, closeTo(rest, 0.001), reason: '$name $prop');
      }
    }
  });

  test('keyframe sampling respects delay and midpoint values', () {
    final state = pulsoRecipeFor(const PulsoMotion('pulse', d: 0.2, a: 0.1));
    expect(state.sample(PulsoProp.scale, 0.1), 1); // still waiting
    expect(state.sample(PulsoProp.scale, 0.2 + 0.3), closeTo(1.1, 0.001));
  });

  test('draw-on extracts only the requested fraction of the stroke', () {
    final data = pulsoIconData['send']!;
    final node = data.nodes.first;
    final path = buildShapePath(node);
    final total = path
        .computeMetrics()
        .fold<double>(0, (sum, metric) => sum + metric.length);
    final half = extractFraction(path, total, 0, 0.5);
    final halfLength = half
        .computeMetrics()
        .fold<double>(0, (sum, metric) => sum + metric.length);
    expect(halfLength, closeTo(total / 2, total * 0.01));
  });

  testWidgets('renders and plays without errors', (tester) async {
    final controller = PulsoIconController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PulsoIcon(
              PulsoIcons.bell,
              size: 48,
              controller: controller,
              semanticLabel: 'Notifications',
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Notifications'), findsOneWidget);
    controller.play();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not animate when the system asks for reduced motion',
      (tester) async {
    final controller = PulsoIconController();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: PulsoIcon(PulsoIcons.send, controller: controller),
          ),
        ),
      ),
    );
    controller.play();
    await tester.pump();
    // No ticker was started, so no animation callbacks are pending.
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('icon button meets the 48dp touch target and calls back',
      (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: PulsoIconButton(
              icon: PulsoIcons.send,
              tooltip: 'Send',
              onPressed: () => pressed++,
            ),
          ),
        ),
      ),
    );
    final size = tester.getSize(find.byType(IconButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    expect(pressed, 1);
  });

  testWidgets('a looping icon keeps animating and disposes cleanly',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PulsoIcon(PulsoIcons.download, loop: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, greaterThan(0),
        reason: 'the loop should keep a ticker running');
    // Removing the widget must stop the ticker without errors.
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
