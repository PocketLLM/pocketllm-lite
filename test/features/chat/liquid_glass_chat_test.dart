import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_composer.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/user_message_focus_overlay.dart';

void main() {
  testWidgets(
      'LiquidGlassComposerShell preserves action slots and shows Accept/Reject only while reviewing',
      (tester) async {
    var enhanceState = PromptEnhanceState.idle;
    var accepted = false;
    var rejected = false;
    var micTapped = false;
    var sendTapped = false;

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
                  leadingActions: [
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.add),
                    ),
                    IconButton(
                      onPressed: () => micTapped = true,
                      icon: const Icon(Icons.mic),
                    ),
                  ],
                  trailingAction: IconButton(
                    onPressed: () => sendTapped = true,
                    icon: const Icon(Icons.arrow_upward),
                  ),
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

    expect(find.text('Accept'), findsNothing);
    expect(find.text('Reject'), findsNothing);

    await tester.tap(find.byIcon(Icons.mic));
    await tester.tap(find.byIcon(Icons.arrow_upward));
    expect(micTapped, isTrue);
    expect(sendTapped, isTrue);

    await tester.tap(find.byType(LiquidGlassEnhanceButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));

    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);

    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();

    expect(rejected, isTrue);
    expect(accepted, isFalse);
    expect(find.text('Accept'), findsNothing);
  });

  testWidgets(
      'UserMessageFocusOverlay opens anchored actions, toggles Star, and submits inline edit',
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
                    sourceRect: const Rect.fromLTWH(120, 180, 200, 48),
                    messageText: 'Original message',
                    formattedTime: 'Just now',
                    isStarred: starred,
                    onToggleStar: (val) => starred = val,
                    onCopy: () => copied = true,
                    onSaveEdit: (val) => submittedEdit = val,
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

    expect(find.text('Sent · Just now'), findsOneWidget);
    expect(find.text('Star'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);

    await tester.tap(find.text('Star'));
    await tester.pump();
    expect(starred, isTrue);
    expect(find.text('Starred'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Updated message');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(submittedEdit, 'Updated message');
    expect(copied, isFalse);
  });

  testWidgets('LiquidGlassSidebarScaffold opens and closes cleanly',
      (tester) async {
    final controller = LiquidGlassSidebarController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LiquidGlassSidebarScaffold(
          controller: controller,
          sidebarHeader: const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Sidebar Header'),
          ),
          sidebarBody: ListView(
            children: const [
              LiquidGlassSidebarTile(
                title: 'Personas',
                leading: Icon(Icons.auto_awesome),
                isActive: true,
              ),
            ],
          ),
          sidebarFooter: const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Sidebar Footer'),
          ),
          body: Scaffold(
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

    expect(find.text('Sidebar Header'), findsNothing);

    await tester.tap(find.text('Open Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Sidebar Header'), findsOneWidget);
    expect(find.text('Personas'), findsOneWidget);
    expect(find.text('Sidebar Footer'), findsOneWidget);
    expect(controller.isOpen, isTrue);

    controller.close();
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
  });

  testWidgets(
      'LiquidGlassSidebarScaffold provides a Material ancestor for ink widgets',
      (tester) async {
    // Regression: the docked sidebar is a sibling of the chat Scaffold, so it
    // used to have no Material ancestor. Bare InkWell/IconButton children then
    // threw "No Material widget found" and overflowed the panel.
    final controller = LiquidGlassSidebarController()..open();
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: LiquidGlassSidebarScaffold(
          controller: controller,
          sidebarHeader: IconButton(
            tooltip: 'Search chats',
            onPressed: () {},
            icon: const Icon(Icons.search),
          ),
          sidebarBody: ListView(
            children: [
              InkWell(
                onTap: () => tapped = true,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Recent Chats'),
                ),
              ),
            ],
          ),
          body: const Scaffold(body: SizedBox.expand()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent Chats'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(InkWell),
        matching: find.byType(Material),
      ),
      findsWidgets,
    );

    await tester.tap(find.text('Recent Chats'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });
}
