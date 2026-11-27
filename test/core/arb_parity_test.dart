import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the translation files. English is the template. A translation may be
/// missing (the app then shows English), but it may not invent keys, drop or
/// rename placeholders, or be empty, because those turn into crashes or blank
/// labels on a person's phone.
void main() {
  Map<String, dynamic> read(File f) =>
      jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;

  final dir = Directory('lib/l10n');
  final template = read(File('lib/l10n/app_en.arb'));
  final translations = {
    for (final f in dir.listSync().whereType<File>())
      if (RegExp(r'app_[a-z]{2}\.arb$').hasMatch(f.path) &&
          !f.path.endsWith('app_en.arb'))
        f.uri.pathSegments.last: read(f),
  };

  // A placeholder is `{name}` or the head of a plural/select, `{name, plural,`.
  // Words that begin a plural branch (`one{Delete ...`) are not placeholders.
  Set<String> placeholders(String text) => RegExp(r'\{(\w+)\s*(?:\}|,)')
      .allMatches(text)
      .map((m) => m.group(1)!)
      .toSet();

  bool isMessage(String key) => !key.startsWith('@');

  test('the template has at least one translation to compare', () {
    expect(translations, isNotEmpty);
  });

  for (final entry in translations.entries) {
    group(entry.key, () {
      test('has no keys that English does not have', () {
        final extra = entry.value.keys
            .where(isMessage)
            .where((k) => !template.containsKey(k))
            .toList();
        expect(extra, isEmpty, reason: 'unknown keys: $extra');
      });

      test('has no empty messages', () {
        final empty = entry.value.entries
            .where((e) => isMessage(e.key) && e.value is String)
            .where((e) => (e.value as String).trim().isEmpty)
            .map((e) => e.key)
            .toList();
        expect(empty, isEmpty);
      });

      test('uses the same placeholders as English', () {
        final problems = <String>[];
        for (final e in entry.value.entries) {
          if (!isMessage(e.key) || e.value is! String) continue;
          final english = template[e.key];
          if (english is! String) continue;
          // The first argument of a plural or select is the count variable,
          // which is the same set of names in every language.
          if (!placeholders(english).containsAll(placeholders(e.value)) ||
              !placeholders(e.value).containsAll(placeholders(english))) {
            problems.add(e.key);
          }
        }
        expect(problems, isEmpty, reason: 'placeholder mismatch: $problems');
      });
    });
  }
}
