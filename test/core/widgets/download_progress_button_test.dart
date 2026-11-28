import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/widgets/download_progress_button.dart';

void main() {
  testWidgets(
      'shows idle button then morphs to inline progress bar with cancel',
      (tester) async {
    var downloadTapped = false;
    var cancelTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                return DownloadProgressButton(
                  isDownloading: downloadTapped,
                  progress: downloadTapped ? 0.42 : null,
                  idleLabel: 'Download Model',
                  onPressed: () => setState(() => downloadTapped = true),
                  onCancel: () {
                    cancelTapped = true;
                    setState(() => downloadTapped = false);
                  },
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Download Model'), findsOneWidget);

    await tester.tap(find.text('Download Model'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Download Model'), findsNothing);
    expect(find.text('Downloading… 42%'), findsOneWidget);
    expect(find.text('42%'), findsOneWidget);
    expect(find.byType(FractionallySizedBox), findsWidgets);

    final cancelIcon = find.byTooltip('Cancel download');
    expect(cancelIcon, findsOneWidget);
    await tester.tap(cancelIcon);
    await tester.pump(const Duration(milliseconds: 50));

    expect(cancelTapped, isTrue);
    expect(find.text('Download Model'), findsOneWidget);
  });

  testWidgets('shows indeterminate progress bar when progress is null',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DownloadProgressButton(
            isDownloading: true,
            progress: null,
            idleLabel: 'Download',
          ),
        ),
      ),
    );

    expect(find.text('Starting download…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
