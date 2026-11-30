import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/splash/widgets/botanical_matrix_splash.dart';

Future<void> _render(WidgetTester tester, int millis) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      home: const MediaQuery(
        data: MediaQueryData(
          size: Size(576, 1024),
          devicePixelRatio: 1,
        ),
        child: SizedBox(
          width: 576,
          height: 1024,
          child: BotanicalMatrixSplash(),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(Duration(milliseconds: millis));
  expect(find.byType(BotanicalMatrixSplash), findsOneWidget);
  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('renders bloom at two animation points', (tester) async {
    tester.view.physicalSize = const Size(576, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _render(tester, 800);
    await _render(tester, 2000);
  });
}
