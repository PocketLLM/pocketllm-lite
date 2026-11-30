import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/splash/widgets/botanical_matrix_splash.dart';

Future<void> _render(WidgetTester tester, int millis, String golden) async {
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
  await expectLater(
    find.byType(BotanicalMatrixSplash),
    matchesGoldenFile(golden),
  );
}

/// Frame-capture tool, not a regression test: it has no committed goldens.
/// Run with `CAPTURE_BLOOM=1 flutter test --update-goldens test/tmp_bloom_capture_test.dart`.
void main() {
  testWidgets('capture bloom frames',
      skip: Platform.environment['CAPTURE_BLOOM'] != '1', (tester) async {
    tester.view.physicalSize = const Size(576, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _render(tester, 800, 'tmp_goldens/bloom-0.8.png');
    await _render(tester, 2000, 'tmp_goldens/bloom-2.8.png');
  });
}
