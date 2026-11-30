import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/chat_session_focus_overlay.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_composer.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/user_message_focus_overlay.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/pocket_glass_sidebar.dart';
import 'package:pocketllm_lite/models/local_model.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _TestModelManagerNotifier extends ModelManagerNotifier {
  @override
  ModelManagerState build() =>
      const ModelManagerState(models: <String, LocalModel>{});
}

class _TestNoDefaultModelChatNotifier extends ChatNotifier {
  @override
  ChatState build() => ChatState(
        messages: const [],
        isGenerating: false,
        selectedModel: '',
      );
}

class _StubBox<T> implements Box<T> {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MutableBoxListenable<T> extends ChangeNotifier
    implements ValueListenable<Box<T>> {
  final Box<T> _box = _StubBox<T>();

  @override
  Box<T> get value => _box;

  void notify() => notifyListeners();
}

class _MemorySidebarStorage extends StorageService {
  final _MutableBoxListenable<ChatSession> _chatsListenable =
      _MutableBoxListenable<ChatSession>();
  final _MutableBoxListenable<dynamic> _settingsListenable =
      _MutableBoxListenable<dynamic>();

  final Map<String, ChatSession> _sessions = <String, ChatSession>{};
  final List<String> _pinned = <String>[];
  final Map<String, dynamic> _settings = <String, dynamic>{};

  @override
  ValueListenable<Box<ChatSession>> get chatBoxListenable => _chatsListenable;

  @override
  ValueListenable<Box<dynamic>> get settingsBoxListenable =>
      _settingsListenable;

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      _settings.containsKey(key) ? _settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    _settings[key] = value;
    _settingsListenable.notify();
  }

  @override
  List<ChatSession> getChatSessions() => _sessions.values.toList();

  @override
  Future<void> saveChatSession(ChatSession session, {bool log = true}) async {
    _sessions[session.id] = session;
    _chatsListenable.notify();
  }

  @override
  Future<void> deleteChatSession(String id) async {
    _sessions.remove(id);
    _pinned.remove(id);
    _chatsListenable.notify();
    _settingsListenable.notify();
  }

  @override
  List<String> getPinnedChatIds() => List<String>.from(_pinned);

  @override
  bool isPinned(String chatId) => _pinned.contains(chatId);

  @override
  Future<void> togglePin(String chatId) async {
    if (_pinned.contains(chatId)) {
      _pinned.remove(chatId);
    } else {
      _pinned.add(chatId);
    }
    _settingsListenable.notify();
  }
}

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

  testWidgets(
      'PocketGlassSidebarBody omits footer/More/chat icons, adds Pinned section above Recent Chats, and long-press supports AI/manual Rename & Delete',
      (tester) async {
    tester.view.physicalSize = const Size(404, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final storage = _MemorySidebarStorage();
    await storage.saveChatSession(
      ChatSession(
        id: 'chat_1',
        title: 'First Question',
        model: '',
        createdAt: DateTime(2026, 11, 30, 10, 0),
        messages: [
          ChatMessage(
            role: 'user',
            content: 'Explain black holes concisely.',
            timestamp: DateTime(2026, 11, 30, 10, 0),
          ),
        ],
      ),
    );
    await storage.saveChatSession(
      ChatSession(
        id: 'chat_2',
        title: 'Second Question',
        model: '',
        createdAt: DateTime(2026, 11, 30, 9, 0),
        messages: const [],
      ),
    );
    final controller = LiquidGlassSidebarController()..open();
    final filterController = PocketSidebarFilterController();
    addTearDown(() {
      filterController.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          modelManagerProvider.overrideWith(_TestModelManagerNotifier.new),
          chatProvider.overrideWith(() => _TestNoDefaultModelChatNotifier()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: LiquidGlassSidebarScaffold(
            controller: controller,
            sidebarHeader: PocketGlassSidebarHeader(
              controller: controller,
              filterController: filterController,
            ),
            sidebarBody: PocketGlassSidebarBody(
              controller: controller,
              filterController: filterController,
            ),
            body: const Scaffold(body: SizedBox.expand()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No More option, no user/settings footer, no leading chat icon on chats.
    expect(find.text('More (Theme, Updates, Tour)'), findsNothing);
    expect(find.byIcon(LucideIcons.messageSquare), findsNothing);
    expect(find.byIcon(LucideIcons.settings), findsNothing);

    // No Pinned section until at least one chat is pinned; unpinned uses outlined pin.
    expect(find.text('PINNED'), findsNothing);
    expect(find.text('Recent Chats'), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.push_pin_rounded), findsNothing);

    // Pin the first chat: creates PINNED section above Recent Chats & filled pin icon.
    await tester.tap(find.byIcon(Icons.push_pin_outlined).first);
    await tester.pumpAndSettle();

    expect(find.text('PINNED'), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_rounded), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_outlined), findsOneWidget);
    final pinnedTop = tester.getTopLeft(find.text('PINNED')).dy;
    final recentTop = tester.getTopLeft(find.text('Recent Chats')).dy;
    expect(pinnedTop, lessThan(recentTop));

    // Long-press First Question -> tap AI to generate a short title.
    await tester.longPress(find.text('First Question'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI'));
    await tester.pumpAndSettle();

    expect(find.text('Explain black holes concisely'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Explain black holes concisely'), findsOneWidget);

    // Long-press Second Question -> blurred focus overlay with Rename & Delete.
    await tester.longPress(find.text('Second Question'));
    await tester.pumpAndSettle();

    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    expect(find.text('Rename chat'), findsOneWidget);
    expect(find.text('AI'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(Navigator),
        matching: find.byType(TextField),
      ),
      'Renamed Chat',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Renamed Chat'), findsOneWidget);

    // Long-press Renamed Chat -> Delete -> Confirm Delete removes it cleanly.
    await tester.longPress(find.text('Renamed Chat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete chat?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Renamed Chat'), findsNothing);
    expect(find.text('Delete chat?'), findsNothing);
    expect(find.byType(ChatSessionFocusOverlay), findsNothing);
  });
}
