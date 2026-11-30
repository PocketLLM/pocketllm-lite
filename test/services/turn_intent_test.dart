import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/turn_intent.dart';

void main() {
  const classifier = TurnIntentClassifier();

  group('small talk gets no tools, lookups or thinking', () {
    for (final text in [
      'hello',
      'Hi!',
      'hey there',
      'good morning',
      'how are you?',
      'thanks a lot',
      'ok',
      'who are you?',
      'bye',
    ]) {
      test(text, () {
        final intent = classifier.classify(text);
        expect(intent.chitChat, isTrue);
        expect(intent.tools, isEmpty);
        expect(intent.needsReasoning, isFalse);
        expect(intent.wantsDocuments, isFalse);
        expect(intent.wantsWeb, isFalse);
      });
    }
  });

  test('a calculation offers only the calculator', () {
    final intent = classifier.classify('what is 1234 * 56?');
    expect(intent.chitChat, isFalse);
    expect(intent.tools, contains('calculator'));
    expect(intent.tools, isNot(contains('search_contacts')));
  });

  test('actions map to their tools', () {
    expect(classifier.classify('set a timer for 5 minutes').tools,
        contains('set_timer'));
    expect(classifier.classify('remind me to call mom at 6pm').tools,
        contains('reminders'));
    expect(classifier.classify("what's on my calendar tomorrow").tools,
        contains('list_calendar_events'));
    expect(classifier.classify('what is my battery level').tools,
        contains('device_telemetry'));
  });

  test('a writing request offers no tools', () {
    final intent = classifier.classify('write a short poem about the sea');
    expect(intent.tools, isEmpty);
    expect(intent.chitChat, isFalse);
  });

  test('current or factual questions want the web', () {
    expect(classifier.classify('latest news about Flutter').wantsWeb, isTrue);
    expect(
        classifier.classify('who won the world cup in 2022?').wantsWeb, isTrue);
    expect(classifier.classify('tell me a joke').wantsWeb, isFalse);
  });

  test('analysis and code turn thinking on; plain chat does not', () {
    expect(classifier.classify('explain why the sky is blue').needsReasoning,
        isTrue);
    expect(classifier.classify('debug this: ```print(x```').needsReasoning,
        isTrue);
    expect(classifier.classify('tell me a joke').needsReasoning, isFalse);
  });

  test('"yes, do it" inherits the previous request', () {
    final intent = classifier.classify(
      'yes do it',
      previousUserMessage: 'can you set an alarm for 7am?',
    );
    expect(intent.chitChat, isFalse);
    expect(intent.tools, contains('set_alarm'));
  });

  test('non-Latin scripts are not restricted', () {
    final intent = classifier.classify('明天的天气怎么样？请帮我查一下');
    expect(intent.chitChat, isFalse);
    expect(intent.tools, isNotEmpty);
  });

  test('unambiguous requests force their tool', () {
    expect(classifier.classify('what is 1234 * 56').forcedTool, 'calculator');
    expect(classifier.classify('12 plus 30?').forcedTool, 'calculator');
    expect(classifier.classify('set a timer for 10 minutes').forcedTool,
        'set_timer');
    expect(classifier.classify('set an alarm for 7am').forcedTool, 'set_alarm');
    expect(classifier.classify('tell me about the 1990s').forcedTool, isNull);
    expect(classifier.classify('hello').forcedTool, isNull);
  });
}
