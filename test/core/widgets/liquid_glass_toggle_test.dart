import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_toggle/liquid_glass_toggle.dart';

void main() {
  testWidgets('toggles value on tap and settles ticker cleanly',
      (tester) async {
    var value = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Center(
                child: LiquidGlassToggle(
                  value: value,
                  semanticLabel: 'Test toggle',
                  onChanged: (next) => setState(() => value = next),
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byType(LiquidGlassToggle));
    await tester.pumpAndSettle();
    expect(value, isTrue);

    await tester.tap(find.byType(LiquidGlassToggle));
    await tester.pumpAndSettle();
    expect(value, isFalse);
  });

  testWidgets('renders cleanly across presets in dark theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Column(
            children: [
              LiquidGlassToggle(
                value: true,
                preset: LiquidGlassTogglePreset.standard,
                onChanged: (_) {},
              ),
              LiquidGlassToggle(
                value: false,
                preset: LiquidGlassTogglePreset.snappy,
                onChanged: (_) {},
              ),
              LiquidGlassToggle(
                value: true,
                preset: LiquidGlassTogglePreset.vivid,
                enabled: false,
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pump();
    expect(find.byType(LiquidGlassToggle), findsNWidgets(3));
  });
}
