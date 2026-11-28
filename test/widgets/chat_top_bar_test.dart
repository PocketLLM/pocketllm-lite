import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/widgets/m3_app_bar.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/chat_overflow_menu.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/model_picker_chip.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';

UnifiedModel _model(String id, String name,
        {bool local = true, int size = 0}) =>
    UnifiedModel(
      id: id,
      name: name,
      isLocal: local,
      size: size,
      backend: local ? 'cactus' : 'ollama',
    );

Future<void> _pumpBar(
  WidgetTester tester, {
  required List<UnifiedModel> models,
  String selected = 'a',
  String? loaded,
  double textScale = 1,
  ValueChanged<String>? onSelected,
  VoidCallback? onGetModels,
  ValueChanged<ChatMenuAction>? onMenu,
  String? title,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 640),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          appBar: M3AppBar(
            title: '',
            automaticallyImplyLeading: false,
            titleWidget: ModelPickerChip(
              title: title,
              models: models,
              selectedId: selected,
              activeLoadedId: loaded,
              onSelected: onSelected ?? (_) {},
              onGetModels: onGetModels ?? () {},
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.history_rounded),
                tooltip: 'History',
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(Icons.add_comment_outlined),
                tooltip: 'New chat',
                onPressed: () {},
              ),
              ChatOverflowMenu(
                modelLoaded: loaded != null,
                onSelected: onMenu ?? (_) {},
              ),
            ],
          ),
          body: const SizedBox.expand(),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  const longName = 'Qwen3 4B Instruct Q4_K_M with a very long catalog name';

  testWidgets('long model name fits beside three actions at 360 dp',
      (tester) async {
    await _pumpBar(tester, models: [_model('a', longName)]);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Qwen3 4B'), findsOneWidget);
    expect(find.byTooltip('History'), findsOneWidget);
    expect(find.byTooltip('New chat'), findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);
    // Chip is a comfortable touch target.
    final size = tester.getSize(find.byType(ModelPickerChip));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('fits at 130% and 200% text scale', (tester) async {
    for (final scale in [1.3, 2.0]) {
      await _pumpBar(
        tester,
        models: [_model('a', longName)],
        textScale: scale,
      );
      expect(tester.takeException(), isNull, reason: 'scale $scale');
    }
  });

  testWidgets('sheet groups models and reports the selection', (tester) async {
    String? picked;
    await _pumpBar(
      tester,
      models: [
        _model('a', 'Local small', size: 600 * 1024 * 1024),
        _model('b', 'Remote big', local: false),
      ],
      loaded: 'a',
      onSelected: (id) => picked = id,
    );
    await tester.tap(find.text('Local small').first);
    await tester.pumpAndSettle();

    expect(find.text('Models'), findsOneWidget);
    expect(find.text('On this device'), findsOneWidget);
    expect(find.text('Connected server'), findsOneWidget);
    expect(find.text('Loaded'), findsOneWidget);
    expect(find.text('Get more models'), findsOneWidget);

    await tester.tap(find.text('Remote big'));
    await tester.pumpAndSettle();
    expect(picked, 'b');
  });

  testWidgets('empty list offers setup instead of a dead dropdown',
      (tester) async {
    var setup = 0;
    await _pumpBar(tester, models: const [], onGetModels: () => setup++);
    expect(find.text('Set up a model'), findsOneWidget);
    await tester.tap(find.text('Set up a model'));
    expect(setup, 1);
  });

  testWidgets('overflow menu exposes secondary actions; unload only if loaded',
      (tester) async {
    final actions = <ChatMenuAction>[];
    await _pumpBar(
      tester,
      models: [_model('a', 'Local')],
      onMenu: actions.add,
    );
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Chat settings'), findsOneWidget);
    expect(find.text('Media in this chat'), findsOneWidget);
    expect(find.text('App settings'), findsOneWidget);
    expect(find.text('Unload model from memory'), findsNothing);
    await tester.tap(find.text('Chat settings'));
    await tester.pumpAndSettle();
    expect(actions, [ChatMenuAction.chatSettings]);

    await _pumpBar(tester, models: [_model('a', 'Local')], loaded: 'a');
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Unload model from memory'), findsOneWidget);
  });

  testWidgets('with a chat title: title on top, model below, no chip fill',
      (tester) async {
    const longTitle =
        'Draft an email for the team about the quarterly planning offsite';
    await _pumpBar(
      tester,
      models: [_model('a', longName)],
      title: longTitle,
    );
    expect(tester.takeException(), isNull);
    expect(find.text(longTitle), findsOneWidget);
    expect(find.textContaining('Qwen3 4B'), findsOneWidget);
    expect(find.byIcon(Icons.smartphone_rounded), findsNothing);
    final titleBox = tester.getRect(find.text(longTitle));
    final modelBox = tester.getRect(find.textContaining('Qwen3 4B'));
    expect(modelBox.top, greaterThan(titleBox.top));
    expect(
      tester.getSize(find.byType(ModelPickerChip)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('tapping the title opens the model sheet', (tester) async {
    String? picked;
    await _pumpBar(
      tester,
      models: [
        _model('a', 'Local small'),
        _model('b', 'Remote big', local: false)
      ],
      title: 'My chat',
      onSelected: (id) => picked = id,
    );
    await tester.tap(find.text('My chat'));
    await tester.pumpAndSettle();
    expect(find.text('Models'), findsOneWidget);
    await tester.tap(find.text('Remote big'));
    await tester.pumpAndSettle();
    expect(picked, 'b');
  });

  testWidgets('the titled bar survives large text', (tester) async {
    for (final scale in [1.3, 2.0]) {
      await _pumpBar(
        tester,
        models: [_model('a', longName)],
        title: 'A fairly long chat title that will not fit',
        textScale: scale,
      );
      expect(tester.takeException(), isNull, reason: 'scale $scale');
    }
  });
}
