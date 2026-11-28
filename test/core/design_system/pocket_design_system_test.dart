import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/design_system/pocket_design_system.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';

void main() {
  for (final mode in [ThemeMode.dark, ThemeMode.light]) {
    final modeName = mode == ThemeMode.dark ? 'Dark' : 'Light';
    final theme =
        mode == ThemeMode.dark ? AppTheme.darkTheme : AppTheme.lightTheme;

    group('Pocket Design System ($modeName theme)', () {
      testWidgets('PocketGlassSegmentedControl switches selection',
          (tester) async {
        var selected = ThemeMode.dark;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Center(
                  child: PocketGlassSegmentedControl<ThemeMode>(
                    selected: selected,
                    options: const [
                      PocketSegmentOption(
                        value: ThemeMode.light,
                        label: 'Light',
                      ),
                      PocketSegmentOption(
                        value: ThemeMode.dark,
                        label: 'Dark',
                      ),
                      PocketSegmentOption(
                        value: ThemeMode.system,
                        label: 'System',
                      ),
                    ],
                    onChanged: (v) => setState(() => selected = v),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Light'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(selected, ThemeMode.light);

        await tester.tap(find.text('System'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(selected, ThemeMode.system);
      });

      testWidgets('PocketPrecisionBarSlider & PocketDotStepSelector render',
          (tester) async {
        var temp = 0.7;
        var maxTok = 1024;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: StatefulBuilder(
                  builder: (context, setState) => Column(
                    children: [
                      PocketPrecisionBarSlider(
                        label: 'Temperature',
                        value: temp,
                        min: 0,
                        max: 2,
                        step: 0.1,
                        decimals: 1,
                        onChanged: (v) => setState(() => temp = v),
                      ),
                      const SizedBox(height: 16),
                      PocketDotStepSelector<int>(
                        label: 'Max tokens',
                        options: const [
                          PocketSegmentOption(value: 256, label: '256'),
                          PocketSegmentOption(value: 512, label: '512'),
                          PocketSegmentOption(value: 1024, label: '1K'),
                          PocketSegmentOption(value: 2048, label: '2K'),
                        ],
                        selected: maxTok,
                        onChanged: (v) => setState(() => maxTok = v),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Temperature'), findsOneWidget);
        expect(find.text('Max tokens'), findsOneWidget);
        expect(find.text('1K'), findsOneWidget);
      });

      testWidgets('PocketOdometerScrubber renders ticks and pill',
          (tester) async {
        var mins = 15.0;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: PocketOdometerScrubber(
                    value: mins,
                    min: 1,
                    max: 60,
                    formatBadge: (v) => '${v.round()}m',
                    onChanged: (v) => mins = v,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(PocketOdometerScrubber), findsOneWidget);
      });

      testWidgets('PocketContactsMatchCard shows top matches and selects',
          (tester) async {
        String? selectedId;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: PocketContactsMatchCard(
                  query: 'Abhay',
                  selectedId: 'c1',
                  onSelect: (c) => selectedId = c.id,
                  candidates: const [
                    ContactMatchCandidate(
                      id: 'c1',
                      displayName: 'Abhay Sharma',
                      subtitle: '+91 98765 43210',
                      confidence: 0.96,
                    ),
                    ContactMatchCandidate(
                      id: 'c2',
                      displayName: 'Abhay Verma',
                      subtitle: '+91 91234 56789',
                      confidence: 0.84,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(find.text('Abhay Sharma'), findsOneWidget);
        expect(find.text('96%'), findsOneWidget);
        await tester.tap(find.text('Abhay Verma'));
        await tester.pump();
        expect(selectedId, 'c2');
      });

      testWidgets('PocketStatusModal opens and dismisses cleanly',
          (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: PocketActionButton(
                    label: 'Open Status',
                    onPressed: () {
                      PocketStatusModal.show(
                        context: context,
                        tone: PocketStatusTone.warning,
                        title: 'Memory Notice',
                        description: 'Model context reduced to 2048 tokens.',
                        primaryLabel: 'Got it',
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Status'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Memory Notice'), findsOneWidget);

        await tester.tap(find.text('Got it'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Memory Notice'), findsNothing);
      });
    });
  }
}
