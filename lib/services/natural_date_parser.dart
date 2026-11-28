/// Normalizes fuzzy natural-language dates, times, and durations emitted by
/// small local models (1B–8B) using the device's local clock.
class NaturalDateParser {
  NaturalDateParser._();

  static final _offsetSuffix = RegExp(r'(?:Z|[+-]\d{2}:\d{2})$');

  static bool hasExplicitOffset(String raw) =>
      _offsetSuffix.hasMatch(raw.trim());

  /// Parses an ISO-8601 timestamp (offset-aware or local) or a natural phrase
  /// such as `"tomorrow at 2 PM"`, `"in 20 minutes"`, `"next Monday at 9:30am"`,
  /// `"today 18:00"`, or `"Friday at 6pm"`.
  static DateTime? parseDateTime(String input, {DateTime? now}) {
    final raw = input.trim();
    if (raw.isEmpty) return null;
    final base = now ?? DateTime.now();

    // 1. ISO 8601
    final iso = DateTime.tryParse(raw);
    if (iso != null) {
      return iso;
    }

    final lower = raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    // 2. Relative: "in 20 minutes", "in 2 hours", "in 1h 30m", "in 45 seconds"
    if (lower.startsWith('in ')) {
      final seconds = parseDurationSeconds(lower.substring(3));
      if (seconds != null && seconds > 0) {
        return base.add(Duration(seconds: seconds));
      }
    }

    // 3. Relative day + optional time
    DateTime? targetDate;
    var rest = lower;

    if (lower.startsWith('today')) {
      targetDate = DateTime(base.year, base.month, base.day);
      rest = lower.substring('today'.length).trim();
    } else if (lower.startsWith('tomorrow')) {
      final t = base.add(const Duration(days: 1));
      targetDate = DateTime(t.year, t.month, t.day);
      rest = lower.substring('tomorrow'.length).trim();
    } else if (lower.startsWith('day after tomorrow')) {
      final t = base.add(const Duration(days: 2));
      targetDate = DateTime(t.year, t.month, t.day);
      rest = lower.substring('day after tomorrow'.length).trim();
    } else {
      final weekdayMatch = RegExp(
        r'^(?:(next|this)\s+)?(monday|mon|tuesday|tue|wednesday|wed|thursday|thu|friday|fri|saturday|sat|sunday|sun)\b(.*)$',
      ).firstMatch(lower);
      if (weekdayMatch != null) {
        final modifier = weekdayMatch.group(1);
        final dayToken = weekdayMatch.group(2)!;
        final targetDow = _weekdayFromToken(dayToken);
        var delta = (targetDow - base.weekday) % 7;
        if (delta == 0 || modifier == 'next') {
          if (delta <= 0) delta += 7;
        }
        final d = base.add(Duration(days: delta));
        targetDate = DateTime(d.year, d.month, d.day);
        rest = (weekdayMatch.group(3) ?? '').trim();
      }
    }

    if (targetDate != null) {
      rest = rest.replaceFirst(RegExp(r'^(?:at|@)\s*'), '').trim();
      if (rest.isEmpty) {
        return DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          9,
          0,
        );
      }
      final time = parseAlarmTime(rest);
      if (time != null) {
        return DateTime(
          targetDate.year,
          targetDate.month,
          targetDate.day,
          time.hour,
          time.minute,
        );
      }
      return null;
    }

    // 4. Bare time like "2:30 PM" or "18:00" -> today (or tomorrow if already passed)
    final bareTime = parseAlarmTime(lower);
    if (bareTime != null) {
      var candidate = DateTime(
        base.year,
        base.month,
        base.day,
        bareTime.hour,
        bareTime.minute,
      );
      if (!candidate.isAfter(base)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    return null;
  }

  /// Parses `"7:00 AM"`, `"07:30"`, `"2 PM"`, `"19:45"`, `"6pm"`.
  static ({int hour, int minute})? parseAlarmTime(String input) {
    final clean = input.trim().toLowerCase().replaceAll('.', '');
    final match = RegExp(
      r'^(\d{1,2})(?::(\d{2}))?\s*(am|pm)?$',
    ).firstMatch(clean);
    if (match == null) return null;

    var hour = int.tryParse(match.group(1)!);
    final minute = match.group(2) != null ? int.tryParse(match.group(2)!) : 0;
    final ampm = match.group(3);
    if (hour == null || minute == null || minute < 0 || minute > 59) {
      return null;
    }

    if (ampm != null) {
      if (hour < 1 || hour > 12) return null;
      if (ampm == 'pm' && hour < 12) hour += 12;
      if (ampm == 'am' && hour == 12) hour = 0;
    } else if (hour < 0 || hour > 23) {
      return null;
    }
    return (hour: hour, minute: minute);
  }

  /// Parses `"20 minutes"`, `"1 hour 30 minutes"`, `"90s"`, `"1h 15m"`.
  static int? parseDurationSeconds(String input) {
    final clean = input.trim().toLowerCase();
    if (clean.isEmpty) return null;
    final bareInt = int.tryParse(clean);
    if (bareInt != null && bareInt > 0) return bareInt;

    final matches = RegExp(
      r'(\d+)\s*(hours?|hrs?|hr|h|minutes?|mins?|min|m|seconds?|secs?|sec|s)\b',
    ).allMatches(clean);
    var total = 0;
    var matchedAny = false;
    for (final m in matches) {
      matchedAny = true;
      final value = int.parse(m.group(1)!);
      final unit = m.group(2)!;
      if (unit.startsWith('h')) {
        total += value * 3600;
      } else if (unit.startsWith('m')) {
        total += value * 60;
      } else {
        total += value;
      }
    }
    return matchedAny && total > 0 ? total : null;
  }

  static int _weekdayFromToken(String token) {
    switch (token) {
      case 'monday':
      case 'mon':
        return DateTime.monday;
      case 'tuesday':
      case 'tue':
        return DateTime.tuesday;
      case 'wednesday':
      case 'wed':
        return DateTime.wednesday;
      case 'thursday':
      case 'thu':
        return DateTime.thursday;
      case 'friday':
      case 'fri':
        return DateTime.friday;
      case 'saturday':
      case 'sat':
        return DateTime.saturday;
      default:
        return DateTime.sunday;
    }
  }
}
