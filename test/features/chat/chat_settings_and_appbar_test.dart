import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';
import 'package:pocketllm_lite/design_system/components/glass_app_bar.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/system_prompt.dart';
import 'package:pocketllm_lite/features/chat/presentation/dialogs/chat_settings_dialog.dart';
import 'package:pocketllm_lite/features/profile/presentation/screens/profile_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/tool_permissions_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/device_telemetry_service.dart';
import 'package:pocketllm_lite/services/local_app_connector_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _StubStorage extends StorageService {
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    settings[key] = value;
  }

  @override
  List<ChatPersona> getPersonas() => [
        ChatPersona(
          id: 'general_assistant',
          name: 'General',
          systemPrompt: 'Helpful',
          avatarSeed: 'av1_12345678',
        ),
      ];
}

void main() {
  testWidgets(
      'Connectors screen and M3AppBar always expose a consistent Back button',
      (tester) async {
    final storage = _StubStorage();
    final connectors = LocalAppConnectorService(
      invoker: (method, [args]) async {
        if (method == 'resolveApps') return <String, dynamic>{};
        if (method == 'getPermissionStatuses') return <String, dynamic>{};
        return null;
      },
    );
    final telemetry = DeviceTelemetryService(probe: () async => const {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          localAppConnectorServiceProvider.overrideWithValue(connectors),
          deviceTelemetryServiceProvider.overrideWithValue(telemetry),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ToolPermissionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Connectors uses the detached Liquid Glass bar with the glass back circle.
    expect(find.byType(LiquidGlassDetachedAppBar), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets(
      'ChatSettingsDialog uses Liquid Glass, black close circle, unfilled numeric fields, and no verbose subtitles',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_settings_test_');
    final storage = StorageService();
    await tester.runAsync(() async {
      await storage.init(testPath: tempDir.path);
      await storage.saveSystemPrompt(
        SystemPrompt(
          id: 'custom_coder',
          title: 'Concise Coder',
          content: 'Always write clean modular Dart code with full tests.',
        ),
      );
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await Hive.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: Center(child: ChatSettingsDialog()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassPanel), findsOneWidget);
    expect(find.byType(GlassCloseCircleButton), findsOneWidget);

    expect(find.text('Temperature'), findsOneWidget);
    expect(find.text('Top P'), findsOneWidget);
    expect(find.text('Knowledge Base (RAG)'), findsOneWidget);
    expect(find.text('Native Agentic Tools'), findsOneWidget);

    // Verbose hints and subtitles must be removed.
    expect(
      find.text('Controls randomness. Higher = more creative.'),
      findsNothing,
    );
    expect(
      find.text('Controls diversity via nucleus sampling.'),
      findsNothing,
    );
    expect(
      find.text('Search and include offline documents in answers'),
      findsNothing,
    );
    expect(
      find.text('Allow local models to query math and system tools'),
      findsNothing,
    );

    // Numeric TextFields must explicitly disable Material InputDecoration fill.
    final fields =
        tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(fields, hasLength(2));
    for (final tf in fields) {
      expect(tf.decoration?.filled, isFalse);
    }

    // System Prompt picker uses Liquid Glass sheet, titles only, no None (Default).
    expect(find.text('None (Default)'), findsNothing);
    expect(find.text('Persona default'), findsOneWidget);

    await tester.tap(find.text('Persona default'));
    await tester.pumpAndSettle();

    expect(find.byType(LiquidGlassSheetBody), findsOneWidget);
    expect(find.text('None (Default)'), findsNothing);
    expect(find.text('Concise Coder'), findsOneWidget);
    expect(
      find.text('Always write clean modular Dart code with full tests.'),
      findsNothing,
    );

    final targetItem = find.text('Concise Coder');
    await tester.ensureVisible(targetItem);
    await tester.pumpAndSettle();
    await tester.tap(targetItem);
    await tester.pumpAndSettle();

    expect(find.text('Concise Coder'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
  });

  testWidgets(
      'LiquidGlassDetachedAppBar skips empty spacers, centers title symmetrically, and wraps cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: LiquidGlassDetachedAppBar(
            title: 'Customize Profile',
            actions: [
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Save',
                onPressed: () {},
                icon: const Icon(Icons.check),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1 back button + 1 title capsule + 1 action slot (empty SizedBoxes skipped).
    expect(find.byType(GlassPanel), findsNWidgets(3));

    final backRect = tester.getRect(find.byType(LiquidGlassSquareButton));
    final actionRect = tester.getRect(find.byTooltip('Save'));
    final titleRect = tester.getRect(find.text('Customize Profile'));

    // Symmetric horizontal screen margins (14dp left and 14dp right).
    expect(backRect.left, closeTo(14.0, 0.5));
    expect(360.0 - actionRect.right, closeTo(14.0, 0.5));
    // Title is horizontally centered on the 360dp bar.
    expect(titleRect.center.dx, closeTo(180.0, 1.0));
  });

  testWidgets(
      'ProfileScreen renders title-only app bar with single Save action and avatar controls on preview card',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = _StubStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final appBar = tester.widget<LiquidGlassDetachedAppBar>(
      find.byType(LiquidGlassDetachedAppBar),
    );
    expect(appBar.title, 'Customize Profile');
    expect(appBar.subtitle, isNull);
    expect(appBar.actions, hasLength(1));

    expect(find.text('Up to date'), findsNothing);
    expect(find.text('Unsaved changes'), findsNothing);
    expect(find.byTooltip('Randomize avatar'), findsOneWidget);
    expect(find.byTooltip('Upload photo'), findsOneWidget);
    expect(find.byTooltip('Change backdrop color'), findsOneWidget);
    expect(find.byTooltip('No changes to save'), findsOneWidget);

    await tester.tap(find.byTooltip('Randomize avatar'));
    await tester.pump();
    expect(find.byTooltip('Save profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LiquidGlassDetachedAppBar adapts multi-action groups, expandTitle, and custom leading on 360dp',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // 4 actions auto-group into 1 shared glass capsule (3 GlassPanels total).
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: LiquidGlassDetachedAppBar(
            title: 'History',
            actions: [
              IconButton(
                tooltip: 'Search',
                onPressed: () {},
                icon: const Icon(Icons.search),
              ),
              IconButton(
                tooltip: 'Filter',
                onPressed: () {},
                icon: const Icon(Icons.filter_list),
              ),
              IconButton(
                tooltip: 'Archive',
                onPressed: () {},
                icon: const Icon(Icons.archive_outlined),
              ),
              IconButton(
                tooltip: 'Manage',
                onPressed: () {},
                icon: const Icon(Icons.checklist),
              ),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassPanel), findsNWidgets(3));
    expect(find.text('History'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // expandTitle + custom leading + titleWidget TextField fits cleanly.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: LiquidGlassDetachedAppBar(
            expandTitle: true,
            leading: IconButton(
              tooltip: 'Close search',
              onPressed: () {},
              icon: const Icon(Icons.arrow_back),
            ),
            titleWidget: const TextField(
              decoration: InputDecoration(
                hintText: 'Search chats...',
                filled: false,
                isDense: true,
                border: InputBorder.none,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Clear',
                onPressed: () {},
                icon: const Icon(Icons.clear),
              ),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassPanel), findsNWidgets(3));
    expect(find.byTooltip('Close search'), findsOneWidget);
    expect(find.text('Search chats...'), findsOneWidget);
    expect(find.byTooltip('Clear'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
