import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';
import 'package:pocketllm_lite/design_system/gallery/design_system_gallery_screen.dart';
import 'package:pocketllm_lite/design_system/pages/app_pages.dart';

Widget _host(Widget child) => MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
      home: Scaffold(body: child),
    );

void main() {
  shapeTests();
  tearDown(() => AppIconStyleSetting.value = AppIconStyle.animated);

  group('AppIcon', () {
    testWidgets('draws the animated icon by default', (tester) async {
      await tester.pumpWidget(_host(const AppIcon(AppIcons.send)));
      expect(find.byType(PulsoIcon), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('switches to the plain Material icon when style is classic',
        (tester) async {
      await tester.pumpWidget(_host(const AppIcon(AppIcons.send)));
      AppIconStyleSetting.value = AppIconStyle.classic;
      await tester.pump();
      expect(find.byType(PulsoIcon), findsNothing);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    });

    testWidgets('an icon with no animated version always uses Material',
        (tester) async {
      const plain = AppIconSpec(Icons.cake);
      await tester.pumpWidget(_host(const AppIcon(plain)));
      expect(find.byIcon(Icons.cake), findsOneWidget);
    });

    test('every pulso key named in AppIcons exists in the bundled set', () {
      for (final (name, spec) in AppIcons.catalog) {
        final key = spec.pulso;
        if (key != null) {
          expect(PulsoIcon.exists(key), isTrue, reason: '$name -> $key');
        }
      }
    });

    test('catalog has unique names', () {
      final names = AppIcons.catalog.map((e) => e.$1).toList();
      expect(names.toSet().length, names.length);
    });
  });

  group('components', () {
    testWidgets('AppBanner shows title and message for each kind',
        (tester) async {
      for (final kind in AppBannerKind.values) {
        await tester.pumpWidget(
          _host(AppBanner(kind: kind, title: 'T-$kind', message: 'M-$kind')),
        );
        expect(find.text('T-$kind'), findsOneWidget);
        expect(find.text('M-$kind'), findsOneWidget);
      }
    });

    testWidgets('AppListTile meets the touch target and reports taps',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AppListTile(
            title: 'Privacy',
            icon: AppIcons.lock,
            onTap: () => taps++,
          ),
        ),
      );
      expect(tester.getSize(find.byType(AppListTile)).height,
          greaterThanOrEqualTo(48));
      await tester.tap(find.text('Privacy'));
      expect(taps, 1);
    });

    testWidgets('AppIconButton is at least 48dp and labelled', (tester) async {
      await tester.pumpWidget(
        _host(
          AppIconButton(
            icon: AppIcons.send,
            tooltip: 'Send message',
            onPressed: () {},
          ),
        ),
      );
      final size = tester.getSize(find.byType(IconButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(find.byTooltip('Send message'), findsOneWidget);
    });

    testWidgets('showAppConfirm returns the choice', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showAppConfirm(
                context: context,
                title: 'Delete?',
                message: 'Really?',
                confirmLabel: 'Delete',
                destructive: true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('AppEntrance shows the child at once under reduced motion',
        (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _host(const AppEntrance(child: Text('hello'))),
        ),
      );
      final opacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacity.opacity, 1);
    });
  });

  group('gallery', () {
    testWidgets('renders every tab without errors at a phone size',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
          home: const DesignSystemGalleryScreen(),
        ),
      );
      for (final tab in ['Components', 'Icons', 'Tokens', 'Pages']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: tab);
      }
    });
  });

  group('page index', () {
    final router = File('lib/core/router.dart').readAsStringSync();

    test('every listed route exists in the router', () {
      for (final page in appPages) {
        final segments = page.route.split('/').where((s) => s.isNotEmpty);
        final last = segments.last;
        final nested = segments.length > 1;
        final pattern = nested ? "path: '$last'" : "path: '${page.route}'";
        expect(router, contains(pattern), reason: page.route);
      }
    });

    test('every router path is listed in the page index', () {
      final listed = appPages
          .map((p) => p.route.split('/').where((s) => s.isNotEmpty).last)
          .toSet();
      final paths = RegExp(r"path: '/?([^']+)'")
          .allMatches(router)
          .map((m) => m.group(1)!)
          .where((p) => !p.contains(':'));
      for (final path in paths) {
        expect(listed, contains(path), reason: 'add "$path" to appPages');
      }
    });
  });
}

void shapeTests() {
  group('AppShape', () {
    test('every shape stays inside its box', () {
      const size = Size(100, 100);
      for (final shape in AppShape.values) {
        final bounds = appShapePath(shape, size).getBounds();
        expect(bounds.left, greaterThanOrEqualTo(-0.5), reason: '$shape');
        expect(bounds.top, greaterThanOrEqualTo(-0.5), reason: '$shape');
        expect(bounds.right, lessThanOrEqualTo(100.5), reason: '$shape');
        expect(bounds.bottom, lessThanOrEqualTo(100.5), reason: '$shape');
        expect(bounds.width, greaterThan(60), reason: '$shape');
      }
    });

    testWidgets('AppShapeContainer renders each shape with its child',
        (tester) async {
      for (final shape in AppShape.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: AppShapeContainer(
                shape,
                width: 80,
                height: 80,
                child: const Text('x'),
              ),
            ),
          ),
        );
        expect(find.text('x'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
