import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/natural_date_parser.dart';

void main() {
  final anchor = DateTime(2026, 11, 28, 10, 15); // Saturday

  test('parses relative offsets like "in 20 minutes" and "in 1h 30m"', () {
    expect(
      NaturalDateParser.parseDateTime('in 20 minutes', now: anchor),
      DateTime(2026, 11, 28, 10, 35),
    );
    expect(
      NaturalDateParser.parseDateTime('in 1h 30m', now: anchor),
      DateTime(2026, 11, 28, 11, 45),
    );
  });

  test('parses "tomorrow at 2 PM" and "today 18:00"', () {
    expect(
      NaturalDateParser.parseDateTime('tomorrow at 2 PM', now: anchor),
      DateTime(2026, 11, 29, 14, 0),
    );
    expect(
      NaturalDateParser.parseDateTime('today 18:00', now: anchor),
      DateTime(2026, 11, 28, 18, 0),
    );
  });

  test('parses "next Monday at 9:30 AM"', () {
    // Saturday 2026-11-28 -> Monday is 2026-11-30
    expect(
      NaturalDateParser.parseDateTime('next Monday at 9:30 AM', now: anchor),
      DateTime(2026, 11, 30, 9, 30),
    );
  });

  test('validates explicit UTC offset suffixes', () {
    expect(NaturalDateParser.hasExplicitOffset('2026-11-28T14:00:00Z'), isTrue);
    expect(
      NaturalDateParser.hasExplicitOffset('2026-11-28T14:00:00+01:00'),
      isTrue,
    );
    expect(
      NaturalDateParser.hasExplicitOffset('2026-11-28T14:00:00'),
      isFalse,
    );
  });

  test('parses alarm times and duration strings', () {
    expect(NaturalDateParser.parseAlarmTime('7:00 AM'), (hour: 7, minute: 0));
    expect(NaturalDateParser.parseAlarmTime('6pm'), (hour: 18, minute: 0));
    expect(NaturalDateParser.parseAlarmTime('23:45'), (hour: 23, minute: 45));
    expect(NaturalDateParser.parseDurationSeconds('5 minutes'), 300);
    expect(NaturalDateParser.parseDurationSeconds('1h 15m'), 4500);
  });
}
