import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/splash/splash_screen.dart';
import 'package:pocketllm_lite/features/splash/widgets/botanical_matrix_splash.dart';

Widget _host(
  Widget child, {
  Size size = const Size(360, 640),
  Brightness brightness = Brightness.dark,
  bool reduceMotion = false,
}) =>
    MaterialApp(
      theme: ThemeData(brightness: brightness, useMaterial3: true),
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: reduceMotion,
        ),
        child: Scaffold(body: SizedBox.expand(child: child)),
      ),
    );

void main() {
  group('BotanicalMatrixSplash', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'renders and animates smoothly in ${brightness.name} mode',
        (tester) async {
          await tester.pumpWidget(
            _host(
              const BotanicalMatrixSplash(),
              brightness: brightness,
            ),
          );
          await tester.pump(const Duration(milliseconds: 800));
          expect(find.byType(CustomPaint), findsWidgets);
          expect(tester.takeException(), isNull);

          await tester.pump(const Duration(milliseconds: 2800));
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('fits short landscape screens without error', (tester) async {
      await tester.pumpWidget(
        _host(
          const BotanicalMatrixSplash(),
          size: const Size(640, 360),
        ),
      );
      await tester.pump(const Duration(milliseconds: 2000));
      expect(tester.takeException(), isNull);
    });

    testWidgets('with reduced motion it starts no ticker', (tester) async {
      await tester.pumpWidget(
        _host(const BotanicalMatrixSplash(), reduceMotion: true),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
    });

    testWidgets('exposes PocketLLM semantic label and omits old copy',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const BotanicalMatrixSplash()));
      expect(find.bySemanticsLabel('PocketLLM'), findsOneWidget);
      expect(find.textContaining('No account'), findsNothing);
      expect(find.textContaining('No cloud'), findsNothing);
      expect(find.text('Your private AI companion'), findsNothing);
      handle.dispose();
    });

    test('shouldRepaint compares configuration properties', () {
      final a = BotanicalMatrixPainter(
        seconds: ValueNotifier(1.0),
        bloomSeconds: 3.1,
        brightness: Brightness.dark,
        frozen: false,
      );
      final b = BotanicalMatrixPainter(
        seconds: ValueNotifier(2.0),
        bloomSeconds: 3.1,
        brightness: Brightness.dark,
        frozen: false,
      );
      final c = BotanicalMatrixPainter(
        seconds: ValueNotifier(2.0),
        bloomSeconds: 3.1,
        brightness: Brightness.light,
        frozen: false,
      );
      expect(a.shouldRepaint(b), isFalse);
      expect(a.shouldRepaint(c), isTrue);
    });
  });

  group('SplashScreen', () {
    testWidgets('hosts BotanicalMatrixSplash in light and dark themes',
        (tester) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: ThemeData(brightness: brightness, useMaterial3: true),
              home: const SplashScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(BotanicalMatrixSplash), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // Replace widget before 4600ms to ensure timer is disposed cleanly.
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });
}
