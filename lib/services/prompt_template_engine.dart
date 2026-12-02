/// One parameter discovered inside a Pals-style parameterised system prompt
/// (e.g. `{audience}` or `{tone:concise|detailed|friendly}`).
class PromptParameterSpec {
  final String name;
  final List<String> options;
  final String? defaultValue;

  const PromptParameterSpec({
    required this.name,
    this.options = const [],
    this.defaultValue,
  });

  bool get isSelect => options.isNotEmpty;
}

/// Resolves Pals-style `{param}` placeholders and built-in runtime tags
/// (`{date}`, `{time}`, `{datetime}`, `{weekday}`, `{user_name}`) inside
/// persona and system prompts.
class PromptTemplateEngine {
  static const Set<String> builtInTokens = {
    'date',
    'time',
    'datetime',
    'weekday',
    'user_name',
  };

  static final RegExp _tokenPattern =
      RegExp(r'\{([a-zA-Z][a-zA-Z0-9_]{0,31})(?::([^}]+))?\}');

  const PromptTemplateEngine();

  /// Lists all custom (non-built-in) parameter placeholders in [template],
  /// preserving first-seen order.
  List<PromptParameterSpec> extractParameters(String template) {
    final specs = <PromptParameterSpec>[];
    final seen = <String>{};
    for (final match in _tokenPattern.allMatches(template)) {
      final name = match.group(1)!;
      final lower = name.toLowerCase();
      if (builtInTokens.contains(lower) || !seen.add(lower)) continue;
      final rawSpec = match.group(2)?.trim();
      if (rawSpec != null && rawSpec.contains('|')) {
        final opts = rawSpec
            .split('|')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
        specs.add(
          PromptParameterSpec(
            name: name,
            options: opts,
            defaultValue: opts.isEmpty ? null : opts.first,
          ),
        );
      } else {
        specs.add(
          PromptParameterSpec(
            name: name,
            defaultValue: rawSpec?.isNotEmpty == true ? rawSpec : null,
          ),
        );
      }
    }
    return specs;
  }

  /// Renders [template] by substituting [values] and built-in tags
  /// (`{date}`, `{time}`, `{datetime}`, `{weekday}`, `{user_name}`).
  /// Unresolved custom tokens with a default value fall back to their default;
  /// otherwise they remain intact.
  String render(
    String template, {
    Map<String, String> values = const {},
    String? userName,
    DateTime? now,
  }) {
    if (!template.contains('{')) return template;
    final clock = now ?? DateTime.now();
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    String two(int n) => n.toString().padLeft(2, '0');
    final isoDate = '${clock.year}-${two(clock.month)}-${two(clock.day)}';
    final time24 = '${two(clock.hour)}:${two(clock.minute)}';
    final normalizedValues = {
      for (final entry in values.entries) entry.key.toLowerCase(): entry.value,
    };

    return template.replaceAllMapped(_tokenPattern, (match) {
      final name = match.group(1)!;
      final lower = name.toLowerCase();
      final rawSpec = match.group(2)?.trim();

      switch (lower) {
        case 'date':
          return isoDate;
        case 'time':
          return time24;
        case 'datetime':
          return '$isoDate $time24';
        case 'weekday':
          return weekdays[clock.weekday - 1];
        case 'user_name':
          final trimmed = userName?.trim();
          return (trimmed != null && trimmed.isNotEmpty) ? trimmed : 'User';
      }

      final supplied = normalizedValues[lower];
      if (supplied != null && supplied.trim().isNotEmpty) {
        return supplied.trim();
      }
      if (rawSpec != null && rawSpec.isNotEmpty) {
        if (rawSpec.contains('|')) {
          final first = rawSpec
              .split('|')
              .map((e) => e.trim())
              .firstWhere((e) => e.isNotEmpty, orElse: () => '');
          if (first.isNotEmpty) return first;
        } else {
          return rawSpec;
        }
      }
      return match.group(0)!;
    });
  }
}
