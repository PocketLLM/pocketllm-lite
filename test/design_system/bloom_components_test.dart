import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 640),
          disableAnimations: reduceMotion,
        ),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  group('BloomBurst', () {
    testWidgets('draws and keeps animating', (tester) async {
      await tester.pumpWidget(_host(const BloomBurst(size: 200)));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('with reduced motion it starts no ticker', (tester) async {
      await tester.pumpWidget(
        _host(const BloomBurst(size: 200), reduceMotion: true),
      );
      // A running ticker would keep scheduling frames, so pumpAndSettle would
      // time out. A still widget settles at once.
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
    });

    testWidgets('is hidden from screen readers except for a label',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const BloomBurst(size: 200)));
      expect(find.bySemanticsLabel('Animated bloom'), findsOneWidget);
      handle.dispose();
    });

    test('the same filament count paints the same shape every time', () {
      final a = BloomBurstPainter(
        seconds: ValueNotifier(5),
        colors: const [Color(0xFF000000), Color(0xFF111111), Color(0xFF222222)],
        bloomSeconds: 2,
        filaments: 80,
      );
      final b = BloomBurstPainter(
        seconds: ValueNotifier(5),
        colors: const [Color(0xFF000000), Color(0xFF111111), Color(0xFF222222)],
        bloomSeconds: 2,
        filaments: 80,
      );
      expect(a.shouldRepaint(b), isFalse);
    });
  });

  group('AuroraBackground and OrbitHero', () {
    testWidgets('aurora shows its child on a coloured surface', (tester) async {
      await tester.pumpWidget(
        _host(const SizedBox(
          width: 300,
          height: 300,
          child: AuroraBackground(child: Text('over colour')),
        )),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('over colour'), findsOneWidget);
    });

    testWidgets('orbit hero draws every icon and does not overflow',
        (tester) async {
      await tester.pumpWidget(
        _host(const OrbitHero(
          size: 260,
          inner: [AppIcons.lock, AppIcons.mic],
          outer: [AppIcons.tools, AppIcons.image, AppIcons.libraryBooks],
        )),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AppIcon), findsNWidgets(1 + 2 + 3));
      expect(tester.takeException(), isNull);
    });
  });

  group('settings-style components', () {
    testWidgets('AppNavTile shows title, hint and calls onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AppNavTile(
            title: 'Privacy',
            subtitle: 'Offline mode',
            icon: AppIcons.shieldRounded,
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('Privacy'), findsOneWidget);
      expect(find.text('Offline mode'), findsOneWidget);
      await tester.tap(find.text('Privacy'));
      expect(taps, 1);
    });

    testWidgets('AppNavTile without onTap shows no arrow', (tester) async {
      await tester.pumpWidget(
        _host(
          const AppNavTile(title: 'Version', icon: AppIcons.infoOutline),
        ),
      );
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('AppPromoCard calls onAction', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AppPromoCard(
            title: 'Get a model',
            message: 'Chat offline.',
            actionLabel: 'Browse',
            onAction: () => taps++,
          ),
        ),
      );
      await tester.tap(find.text('Browse'));
      expect(taps, 1);
    });

    testWidgets('AppPillButton taps, and ignores taps when disabled',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(AppPillButton(label: 'Next', onPressed: () => taps++)),
      );
      await tester.tap(find.text('Next'));
      expect(taps, 1);

      await tester.pumpWidget(
        _host(const AppPillButton(label: 'Next', onPressed: null)),
      );
      await tester.tap(find.text('Next'));
      expect(taps, 1);
    });

    testWidgets('AppPillButton shows a spinner and blocks taps while loading',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          AppPillButton(label: 'Save', loading: true, onPressed: () => taps++),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(AppPillButton));
      expect(taps, 0);
    });
  });
}
