import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_composer.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/user_message_focus_overlay.dart';

void main() {
  testWidgets(
      'LiquidGlassComposerShell shows Keep/Revert bar only while reviewing',
      (tester) async {
    var enhanceState = PromptEnhanceState.idle;
    var accepted = false;
    var rejected = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Align(
                alignment: Alignment.bottomCenter,
                child: LiquidGlassComposerShell(
                  enhanceState: enhanceState,
                  onEnhanceTap: () => setState(
                      () => enhanceState = PromptEnhanceState.reviewing),
                  onAcceptEnhance: () {
                    accepted = true;
                    setState(() => enhanceState = PromptEnhanceState.idle);
                  },
                  onRejectEnhance: () {
                    rejected = true;
                    setState(() => enhanceState = PromptEnhanceState.idle);
                  },
                  leadingActions: const [
                    Icon(Icons.add),
                    Icon(Icons.mic),
                  ],
                  trailingAction: const Icon(Icons.arrow_upward),
                  inputChild: const TextField(
                    decoration: InputDecoration(hintText: 'Message'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Keep'), findsNothing);
    expect(find.text('Revert'), findsNothing);

    await tester.tap(find.byType(LiquidGlassEnhanceButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));

    expect(find.text('Keep'), findsOneWidget);
    expect(find.text('Revert'), findsOneWidget);

    await tester.tap(find.text('Revert'));
    await tester.pumpAndSettle();

    expect(rejected, isTrue);
    expect(accepted, isFalse);
    expect(find.text('Keep'), findsNothing);
  });

  testWidgets(
      'UserMessageFocusOverlay opens anchored actions and submits inline edit',
      (tester) async {
    String? submittedEdit;
    var starred = false;
    var copied = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  UserMessageFocusOverlay.show(
                    context: context,
                    bubblePosition: const Offset(120, 180),
                    bubbleSize: const Size(200, 48),
                    content: 'Original message',
                    formattedTimestamp: 'Just now',
                    bubbleColor: Theme.of(context).colorScheme.primaryContainer,
                    textColor: Theme.of(context).colorScheme.onPrimaryContainer,
                    isStarred: starred,
                    onToggleStar: () => starred = !starred,
                    onCopy: () => copied = true,
                    onEditSubmitted: (val) => submittedEdit = val,
                  );
                },
                child: const Text('Focus Bubble'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Focus Bubble'));
    await tester.pumpAndSettle();

    expect(find.text('Just now'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Star'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Updated message');
    await tester.tap(find.text('Save & Send'));
    await tester.pumpAndSettle();

    expect(submittedEdit, 'Updated message');
    expect(copied, isFalse);
    expect(starred, isFalse);
  });

  testWidgets('LiquidGlassSidebarScaffold opens and closes cleanly',
      (tester) async {
    final controller = LiquidGlassSidebarController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LiquidGlassSidebarScaffold(
          controller: controller,
          sidebarBuilder: (context) => const Text('Sidebar Drawer'),
          child: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: controller.open,
                child: const Text('Open Menu'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Sidebar Drawer'), findsNothing);

    await tester.tap(find.text('Open Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Sidebar Drawer'), findsOneWidget);
    expect(controller.isOpen, isTrue);

    controller.close();
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
  });
}
