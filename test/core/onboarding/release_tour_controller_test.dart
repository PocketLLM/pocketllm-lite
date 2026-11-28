import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/onboarding/release_tour_engine.dart';

class _InMemoryTourStorage implements ReleaseTourStorage {
  String? storedVersion;

  @override
  Future<String?> getLastSeenVersion() async => storedVersion;

  @override
  Future<void> setLastSeenVersion(String version) async {
    storedVersion = version;
  }
}

ReleaseTourDefinition _sampleTour({
  String version = '1.0.52',
  VoidCallback? onOpenSidebar,
  VoidCallback? onCloseSidebar,
  GlobalKey? step1Key,
  GlobalKey? step2Key,
}) {
  return ReleaseTourDefinition(
    version: version,
    headline: "What's New",
    steps: [
      ReleaseTourStep(
        id: 'step_1',
        title: 'First Step',
        description: 'Step one explanation',
        targetKey: step1Key,
        onBeforeShow: onCloseSidebar,
      ),
      ReleaseTourStep(
        id: 'step_2',
        title: 'Second Step',
        description: 'Step two explanation',
        targetKey: step2Key,
        onBeforeShow: onOpenSidebar,
      ),
    ],
  );
}

void main() {
  test('starts once per version and persists version on completion', () async {
    final storage = _InMemoryTourStorage();
    final controller = ReleaseTourController(storage: storage);
    final tour = _sampleTour();

    final firstLaunchStarted = await controller.maybeStartForVersion(tour);
    expect(firstLaunchStarted, isTrue);
    expect(controller.isShowing, isTrue);
    expect(controller.stepIndex, 0);
    expect(storage.storedVersion, isNull);

    controller.next();
    expect(controller.stepIndex, 1);
    expect(controller.isLastStep, isTrue);

    controller.back();
    expect(controller.stepIndex, 0);

    controller.next();
    controller.next(); // finish
    await Future<void>.delayed(Duration.zero);

    expect(controller.isShowing, isFalse);
    expect(storage.storedVersion, '1.0.52');

    final secondLaunchStarted = await controller.maybeStartForVersion(tour);
    expect(secondLaunchStarted, isFalse);
    expect(controller.isShowing, isFalse);
  });

  test('new release version triggers a new tour automatically', () async {
    final storage = _InMemoryTourStorage()..storedVersion = '1.0.51';
    final controller = ReleaseTourController(storage: storage);

    final started = await controller.maybeStartForVersion(
      _sampleTour(version: '1.0.52'),
    );
    expect(started, isTrue);
    expect(controller.isShowing, isTrue);

    await controller.skip();
    expect(controller.isShowing, isFalse);
    expect(storage.storedVersion, '1.0.52');
  });

  test('ReleaseTourRegistry provides v1.0.52 tour steps', () {
    final composerKey = GlobalKey();
    final enhanceKey = GlobalKey();
    final menuKey = GlobalKey();
    final toolsKey = GlobalKey();

    final tour = ReleaseTourRegistry.forVersion(
      '1.0.52+52',
      composerKey: composerKey,
      enhanceButtonKey: enhanceKey,
      menuButtonKey: menuKey,
      sidebarToolsKey: toolsKey,
    );

    expect(tour, isNotNull);
    expect(tour!.version, '1.0.52');
    expect(tour.steps.length, 4);

    final v53Tour = ReleaseTourRegistry.forVersion(
      '1.0.53+53',
      composerKey: composerKey,
      enhanceButtonKey: enhanceKey,
      menuButtonKey: menuKey,
      sidebarToolsKey: toolsKey,
    );
    expect(v53Tour, isNotNull);
    expect(v53Tour!.version, '1.0.53');
    expect(v53Tour.steps.length, 4);
  });

  testWidgets('ReleaseTourOverlay renders steps and finishes on Got it',
      (tester) async {
    final storage = _InMemoryTourStorage();
    final controller = ReleaseTourController(storage: storage);
    final target1 = GlobalKey();
    final target2 = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                top: 40,
                left: 20,
                child: SizedBox(
                  key: target1,
                  width: 60,
                  height: 40,
                ),
              ),
              Positioned(
                bottom: 40,
                left: 20,
                right: 20,
                child: SizedBox(
                  key: target2,
                  height: 56,
                ),
              ),
              ReleaseTourOverlay(controller: controller),
            ],
          ),
        ),
      ),
    );

    controller.start(_sampleTour(step1Key: target1, step2Key: target2));
    await tester.pumpAndSettle();

    expect(find.text('First Step'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Second Step'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(controller.isShowing, isFalse);
    expect(storage.storedVersion, '1.0.52');
  });
}
