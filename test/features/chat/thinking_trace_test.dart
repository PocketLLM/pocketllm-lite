import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/components/agent_orb.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/thinking_steps_sheet.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/thinking_trace.dart';

Widget _host(Widget child) => MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6750A4)),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('headlineFor', () {
    test('turns intent phrases into gerunds', () {
      expect(
        headlineFor('Let me think about how to respond.'),
        'Thinking about how to respond',
      );
      expect(
        headlineFor('Okay, I should keep it friendly and casual.'),
        'Keeping it friendly',
      );
      expect(headlineFor("I'll write the code now."), 'Writing the code now');
      expect(headlineFor("I'm checking the units again."),
          'Checking the units again');
    });

    test('recognises the usual opening about the user', () {
      expect(
        headlineFor('Okay, the user said "Hiii". They seem cheerful.'),
        'Reading the message',
      );
      expect(
        headlineFor('The user is asking about binary search.'),
        'Understanding the request',
      );
    });

    test('keeps the first clause and at most six words', () {
      final headline = headlineFor(
        'Binary search halves the range each step, so it is logarithmic.',
      );
      expect(headline, 'Binary search halves the range each');
      expect(
        headlineFor('I need to explain recursion and give a short example.'),
        'Explaining recursion',
      );
      expect(headline.split(' ').length, lessThanOrEqualTo(6));
    });

    test('turns statements into a recalling headline', () {
      expect(
        headlineFor('First, the Pomodoro Technique is a time method.'),
        'Recalling the Pomodoro Technique',
      );
      expect(
        headlineFor('The main components are the 25-minute session.'),
        'Recalling the main components',
      );
    });

    test('never returns an empty headline', () {
      expect(headlineFor('Okay.'), 'Thinking');
      expect(headlineFor('   '), 'Thinking');
    });
  });

  group('parseThinkingSteps', () {
    test('one step per paragraph', () {
      final steps = parseThinkingSteps(
        'Okay, the user said hi.\n\nI should reply warmly and ask how they '
        'are.\n\nKeep it short.',
      );
      expect(steps, hasLength(3));
      expect(steps.first.title, 'Reading the message');
      expect(steps[1].title, 'Replying warmly');
      expect(steps[1].body, startsWith('I should reply warmly'));
    });

    test('uses explicit headings as titles', () {
      final steps = parseThinkingSteps(
        '**Checking the maths**\nTwo plus two is four.\n\n'
        '## Writing the answer\nState it plainly.',
      );
      expect(steps.map((s) => s.title), [
        'Checking the maths',
        'Writing the answer',
      ]);
      expect(steps.first.body, 'Two plus two is four.');
    });

    test('groups a single long paragraph into two-sentence steps', () {
      final steps = parseThinkingSteps(
        'First idea. Second idea. Third idea. Fourth idea. Fifth idea.',
      );
      expect(steps, hasLength(3));
      expect(steps.first.body, 'First idea. Second idea.');
    });

    test('strips think tags and markdown', () {
      final steps = parseThinkingSteps('<think>Use `jq` and **bold**.</think>');
      expect(steps.single.body, 'Use jq and bold.');
    });

    test('empty input gives no steps', () {
      expect(parseThinkingSteps(''), isEmpty);
      expect(parseThinkingSteps('<think></think>'), isEmpty);
    });
  });

  group('widgets', () {
    testWidgets('live thinking shows the newest step title and text',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 360,
            child: LiveThinking(
              thinking: 'Okay, the user said hi.\n\nI should keep the reply '
                  'light and upbeat',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Keeping the reply light'), findsOneWidget);
      expect(find.byType(AgentOrb), findsOneWidget);
      expect(
        find.textContaining('keep the reply', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a new step slides its title in', (tester) async {
      Widget build(String thinking) => _host(
            SizedBox(width: 360, child: LiveThinking(thinking: thinking)),
          );
      await tester.pumpWidget(build('Let me check the units.'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(
        build('Let me check the units.\n\nNow I will write the answer.'),
      );
      await tester.pump(const Duration(milliseconds: 120));
      // Both titles are on screen mid-transition.
      expect(find.text('Checking the units'), findsOneWidget);
      expect(find.text('Writing the answer'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Checking the units'), findsNothing);
    });

    testWidgets('show thinking opens the steps sheet', (tester) async {
      await tester.pumpWidget(
        _host(
          const ShowThinkingButton(
            thinking: 'Okay, the user said hi.\n\nI should greet them back.',
          ),
        ),
      );
      expect(find.text('Show thinking'), findsOneWidget);

      await tester.tap(find.text('Show thinking'));
      await tester.pumpAndSettle();

      expect(find.byType(ThinkingStepsSheet), findsOneWidget);
      expect(find.text('Steps'), findsOneWidget);
      expect(find.text('Reading the message'), findsOneWidget);
      expect(find.text('Greeting them back'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });
  });
}
