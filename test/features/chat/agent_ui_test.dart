import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/components/agent_orb.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/activity_trace.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/dictation_dune.dart';

Widget _host(Widget child) => MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
      home: Scaffold(body: Center(child: child)),
    );

ChatMessage _msg(String content) =>
    ChatMessage(role: 'assistant', content: content, timestamp: DateTime(2026));

void main() {
  group('AgentOrb', () {
    testWidgets('every state and look paints and animates', (tester) async {
      final looks = [
        for (final entry in agentOrbVariants.entries)
          for (final variant in entry.value) (entry.key, variant),
      ];
      expect(looks, hasLength(15));
      await tester.pumpWidget(
        _host(
          Wrap(
            children: [
              for (final (state, variant) in looks)
                AgentOrb(state: state, variant: variant, size: 48),
            ],
          ),
        ),
      );
      // Several seconds of frames: walks, lenses, sweeps and springs all run.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(find.byType(AgentOrb), findsNWidgets(15));
      expect(tester.takeException(), isNull);
    });

    test('nearest returns the closest points, nearest first', () {
      final pts = [
        [0.0, 0.0, 0.0],
        [3.0, 0.0, 0.0],
        [1.0, 0.0, 0.0],
        [2.0, 0.0, 0.0],
      ];
      expect(agentOrbNearest(pts, 0, 2), [2, 3]);
      expect(agentOrbNearest(pts, 0, 5), [2, 3, 1]);
    });
  });

  group('tool activity', () {
    final messages = [
      _msg('🔧 [TOOL_CALL] web_search\n{"query":"flutter glass"}'),
      _msg('🔧 [TOOL_RESPONSE] web_search\nSee https://docs.flutter.dev/x and '
          'https://pub.dev/packages/y.'),
      _msg('🔧 [TOOL_CALL] calculator\n{"expression":"2+2"}'),
      _msg('🔧 [TOOL_RESPONSE] calculator\nError: bad input'),
    ];

    test('pairs calls with results and spots failures', () {
      final tools = parseToolActivities(messages);
      expect(tools.map((t) => t.name), ['web_search', 'calculator']);
      expect(tools.first.done, isTrue);
      expect(tools.last.failed, isTrue);
      expect(toolChipContent(tools.first).detail, 'flutter glass');
      expect(
        sourcesIn(tools.first.result).map((u) => u.host),
        ['docs.flutter.dev', 'pub.dev'],
      );
      expect(
        toolGroupSummary(tools),
        'Searched 1 time · ran 1 calculation · 1 failed',
      );
    });

    testWidgets('detailed trace shows rows and opens a row', (tester) async {
      final tools = parseToolActivities(messages);
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 380,
            child: ActivityTrace(
              nodes: [for (final t in tools) ToolNode(t)],
              initiallyExpanded: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Web'), findsOneWidget);
      expect(find.text('Calculate'), findsOneWidget);

      await tester.tap(find.text('Web'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Input'), findsOneWidget);
      expect(find.text('Output'), findsOneWidget);
      expect(find.text('docs.flutter.dev'), findsOneWidget);
    });

    testWidgets('live thought row counts seconds and folds when settled',
        (tester) async {
      Widget build(bool live) => _host(
            SizedBox(
              width: 380,
              child: ActivityTrace(
                nodes: const [ThoughtNode('Let me check the units.')],
                live: live,
              ),
            ),
          );
      await tester.pumpWidget(build(true));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Thought process'), findsOneWidget);
      expect(find.text('Thinking…'), findsOneWidget);
      expect(find.textContaining('s', findRichText: true), findsWidgets);

      await tester.pumpWidget(build(false));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Thought it through'), findsOneWidget);
      expect(find.text('Thought process'), findsNothing);
    });
  });

  group('glass', () {
    testWidgets('glass sheet shows one handle and the content', (tester) async {
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showGlassSheet<void>(
                context: context,
                builder: (_) => const Text('Sheet body'),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Sheet body'), findsOneWidget);
      expect(find.byType(GlassSheetHandle), findsOneWidget);
      expect(find.byType(GlassPanel), findsOneWidget);
    });

    testWidgets('glass menu returns the chosen value', (tester) async {
      String? picked;
      await tester.pumpWidget(
        _host(
          GlassMenuButton<String>(
            onSelected: (value) => picked = value,
            itemBuilder: (_) => const [
              GlassMenuItem(value: 'a', label: 'Alpha', icon: Icons.abc),
              GlassMenuItem.divider(),
              GlassMenuItem(
                value: 'b',
                label: 'Bravo',
                icon: Icons.delete,
                destructive: true,
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);
      await tester.tap(find.text('Bravo'));
      await tester.pumpAndSettle();
      expect(picked, 'b');
      expect(find.text('Alpha'), findsNothing);
    });
  });

  testWidgets('dictation dune runs with words and level', (tester) async {
    final level = ValueNotifier(0.0);
    Widget build(String text) => _host(
          SizedBox(
            width: 360,
            child: DictationDune(text: text, level: level, listening: true),
          ),
        );
    await tester.pumpWidget(build(''));
    for (var i = 0; i < 10; i++) {
      level.value = (i % 3) / 3;
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpWidget(build('Pack the tent'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(DictationDune), findsOneWidget);
  });
}
