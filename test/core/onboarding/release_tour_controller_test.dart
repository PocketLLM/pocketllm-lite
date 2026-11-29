import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/onboarding/release_tour_engine.dart';

class _InMemoryTourStorage implements ReleaseTourStorage {
  String? storedVersion;

  @override
  Future<String?> getLastSeenTourVersion() async => storedVersion;

  @override
  Future<void> setLastSeenTourVersion(String version) async {
    storedVersion = version;
  }
}

Map<String, ReleaseTourDefinition> _sampleReleases({
  String version = '1.0.54',
  VoidCallback? onOpenSidebar,
  VoidCallback? onCloseSidebar,
  required GlobalKey step1Key,
  required GlobalKey step2Key,
}) {
  return {
    version: ReleaseTourDefinition(
      version: version,
      badgeLabel: "What's New · v$version",
      steps: [
        ReleaseTourStep(
          targetKey: step1Key,
          title: 'First Step',
          description: 'Step one explanation',
          tip: 'Tap to refine prompts on device.',
          onBeforeEnter: onCloseSidebar,
          settleDelay: Duration.zero,
        ),
        ReleaseTourStep(
          targetKey: step2Key,
          title: 'Second Step',
          description: 'Step two explanation',
          onBeforeEnter: onOpenSidebar,
          settleDelay: Duration.zero,
        ),
      ],
    ),
  };
}

void main() {
  test('starts once per version and persists version on completion', () async {
    final storage = _InMemoryTourStorage();
    final key1 = GlobalKey();
    final key2 = GlobalKey();
    final controller = ReleaseTourController(
      storage: storage,
      releases: _sampleReleases(step1Key: key1, step2Key: key2),
    );

    await controller.maybeStartForVersion('1.0.54+54');
    expect(controller.isVisible, isTrue);
    expect(controller.stepIndex, 0);
    expect(storage.storedVersion, isNull);

    await controller.next();
    expect(controller.stepIndex, 1);

    await controller.back();
    expect(controller.stepIndex, 0);

    await controller.next();
    await controller.next(); // finish
    expect(controller.isVisible, isFalse);
    expect(storage.storedVersion, '1.0.54');

    // Should not show again on next launch for the same version.
    await controller.maybeStartForVersion('1.0.54+54');
    expect(controller.isVisible, isFalse);
  });

  test('new release version triggers a fresh tour and persists on skip',
      () async {
    final storage = _InMemoryTourStorage()..storedVersion = '1.0.53';
    final controller = ReleaseTourController(
      storage: storage,
      releases: _sampleReleases(
        version: '1.0.54',
        step1Key: GlobalKey(),
        step2Key: GlobalKey(),
      ),
    );

    await controller.maybeStartForVersion('1.0.54');
    expect(controller.isVisible, isTrue);

    await controller.skip();
    expect(controller.isVisible, isFalse);
    expect(storage.storedVersion, '1.0.54');
  });

  test(
      'ReleaseTourRegistry provides unique per-release tour steps including current pubspec version',
      () {
    final releases = ReleaseTourRegistry.buildReleases(
      composerKey: GlobalKey(),
      enhanceButtonKey: GlobalKey(),
      menuButtonKey: GlobalKey(),
      sidebarToolsKey: GlobalKey(),
      modelPickerKey: GlobalKey(),
    );

    final pubspec = File('pubspec.yaml').readAsStringSync();
    final versionMatch =
        RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)', multiLine: true)
            .firstMatch(pubspec);
    expect(versionMatch, isNotNull);
    final currentVersion = versionMatch!.group(1)!;

    expect(releases[currentVersion], isNotNull,
        reason: 'Current pubspec version $currentVersion must have a tour');
    expect(releases[currentVersion]!.steps, isNotEmpty);

    // Every registered release must have distinct step titles so updates never
    // show the exact same recycled "What's New" tour.
    final seenSignatures = <String>{};
    for (final entry in releases.entries) {
      final signature = entry.value.steps.map((s) => s.title).join(' | ');
      expect(
        seenSignatures.add(signature),
        isTrue,
        reason: 'Release ${entry.key} reuses identical tour steps: $signature',
      );
    }
  });

  testWidgets('ReleaseTourOverlay renders spotlight steps, tip, and Got it',
      (tester) async {
    final storage = _InMemoryTourStorage();
    final target1 = GlobalKey();
    final target2 = GlobalKey();
    var completedCallbackCount = 0;

    final controller = ReleaseTourController(
      storage: storage,
      releases: _sampleReleases(step1Key: target1, step2Key: target2),
      onCompleteOrSkip: () => completedCallbackCount++,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ReleaseTourOverlay(
          controller: controller,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  top: 40,
                  left: 20,
                  child: SizedBox(key: target1, width: 80, height: 40),
                ),
                Positioned(
                  bottom: 40,
                  left: 20,
                  right: 20,
                  child: SizedBox(key: target2, height: 56),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await controller.startTour('1.0.54', force: true);
    await tester.pumpAndSettle();

    expect(find.text('First Step'), findsOneWidget);
    expect(find.text('Tap to refine prompts on device.'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Second Step'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(controller.isVisible, isFalse);
    expect(storage.storedVersion, '1.0.54');
    expect(completedCallbackCount, 1);
  });

  testWidgets(
      'ReleaseTourOverlay renders non-blocking What\'s New notification banner and persists on dismiss',
      (tester) async {
    final storage = _InMemoryTourStorage();
    var underlyingTapCount = 0;

    final controller = ReleaseTourController(
      storage: storage,
      releases: ReleaseTourRegistry.buildReleases(
        composerKey: GlobalKey(),
        enhanceButtonKey: GlobalKey(),
        menuButtonKey: GlobalKey(),
        sidebarToolsKey: GlobalKey(),
        modelPickerKey: GlobalKey(),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ReleaseTourOverlay(
          controller: controller,
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: ElevatedButton(
                  onPressed: () => underlyingTapCount++,
                  child: const Text('Tap Ocean'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await controller.maybeStartForVersion('1.0.58+58');
    await tester.pumpAndSettle();

    expect(controller.isVisible, isTrue);
    expect(controller.isBlockingOverlay, isFalse);
    expect(find.text("What's New · v1.0.58"), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Next'), findsNothing);

    // Underlying UI stays 100% interactive while notification is visible.
    await tester.tap(find.text('Tap Ocean'));
    await tester.pump();
    expect(underlyingTapCount, 1);

    // Dismissing marks v1.0.58 as seen so it only appears once.
    await tester.tap(find.byTooltip('Dismiss'));
    await tester.pumpAndSettle();
    expect(controller.isVisible, isFalse);
    expect(storage.storedVersion, '1.0.58');
  });
}
