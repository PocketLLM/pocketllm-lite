# Translating PocketLLM Lite

This guide is for volunteers translating the app's interface. You only edit
ARB (JSON) files under `lib/l10n/` — never the generated Dart files.

## Where the files are

| File | Purpose |
| --- | --- |
| `lib/l10n/app_en.arb` | Template. Every key is defined here first. |
| `lib/l10n/app_<code>.arb` | One file per translated language (`app_es.arb`, `app_zh.arb`, …). |
| `l10n.yaml` | Tells Flutter where the ARBs are and what to generate. |
| `lib/l10n/app_localizations*.dart` | Generated code, committed to the repo. Do not edit by hand. |

`l10n.yaml` sets `arb-dir: lib/l10n`, `template-arb-file: app_en.arb` and
`output-class: AppLocalizations`. `nullable-getter: false` means Dart code can
call `AppLocalizations.of(context).someKey` without a null check.

## Languages that exist

| Code | File | Shown in the picker as | Reviewed |
| --- | --- | --- | --- |
| `en` | `app_en.arb` | English | yes (template) |
| `es` | `app_es.arb` | Español | no |
| `hi` | `app_hi.arb` | हिन्दी | no |
| `ja` | `app_ja.arb` | 日本語 | no |
| `ko` | `app_ko.arb` | 한국어 | no |
| `zh` | `app_zh.arb` | 中文 | no |

The picker list lives in `supportedAppLanguages` in
`lib/core/localization/app_locale.dart`. A language is only offered there if it
has both an ARB file and an entry in that list.

## Adding a new language

1. Copy `lib/l10n/app_en.arb` to `lib/l10n/app_<code>.arb`, using the ISO 639-1
   code (for example `app_fr.arb` for French, `app_pt.arb` for Portuguese).
2. Set the locale on the first line: `"@@locale": "fr"`. It must match the file
   name and the code you add in step 4.
3. Translate the values, not the keys. Keep every key that exists in English;
   delete a key only if English deletes it too.
4. Add the language to `supportedAppLanguages` in
   `lib/core/localization/app_locale.dart`:

   ```dart
   AppLanguage('fr', 'Français'), // reviewed defaults to false
   ```

   Use the language's own name so users can find it in any UI language.
5. Regenerate the Dart code (see below), then run the localization tests:
   `flutter test test/core/localization_test.dart`. The test fails if a listed
   language has no ARB file, so add the file before the list entry.
6. Commit the ARB file and the regenerated `lib/l10n/app_localizations*.dart`.

## Placeholders

A message can contain a value the app fills in. The key gets a matching `@key`
block describing it. No current message uses placeholders, but the pattern is:

```json
"deleteChatTitle": "Delete {name}?",
"@deleteChatTitle": {
  "placeholders": {
    "name": { "type": "String" }
  }
}
```

Generated Dart becomes `String deleteChatTitle(String name)`, and the app calls
it as `l10n.deleteChatTitle(chatName)`. Rules:

* The placeholder name inside `{}` must match the name in `@key`.
* Every translation must use the same placeholder names; you may move them
  within the sentence to fit the grammar.
* `type` is `String`, `int`, `double` or `num`. `int`/`num` become `int`/`num`
  parameters, so don't change a type in a translation file.

## Plurals

Use ICU plural syntax for counts, again with a `@key` block:

```json
"messageCount": "{count, plural, =0{No messages} one{{count} message} other{{count} messages}}",
"@messageCount": {
  "placeholders": {
    "count": { "type": "int" }
  }
}
```

Add only the categories your language needs (`zero`, `one`, `two`, `few`,
`many`, `other`); `other` is required. The generated getter takes the count and
picks the form from the active locale. English text in `app_en.arb` is the
source of truth — translate the finished sentence, not the ICU keywords.

## Generating the Dart code

Run this after any ARB change:

```bash
flutter gen-l10n
```

It reads `l10n.yaml` and rewrites `lib/l10n/app_localizations*.dart`. The
generated files are committed, so include them in your change. A normal build
also regenerates them because `pubspec.yaml` has `generate: true`, but running
the command makes mistakes visible immediately.

## Testing in the app

1. Launch the app and open **Settings**.
2. Tap the **Language** row (top of the settings list).
3. Pick your language in the sheet, or **Device language** to follow the phone.
   Languages without native review show "Translation not yet reviewed".
4. Walk through Chat, Settings and the chat settings dialog. Any key you have
   not translated yet falls back to English, so English text in the middle of
   your language is expected until coverage is complete.
5. The choice is saved and restored on the next launch.

An unsupported device language resolves to English. If a language is missing
from the sheet entirely, check that it is in `supportedAppLanguages`.

## A note on review status

The non-English files were produced with machine assistance and have not been
checked by native speakers. They are useful drafts, not finished translations.
Please treat every existing string as a suggestion: correct tone, grammar,
gender, punctuation and technical terms as a native speaker would.

`AppLanguage.reviewed` is `false` for every language except English, and a test
asserts that. After a native speaker has reviewed a language, a maintainer
changes its entry to `reviewed: true`; that removes the "not yet reviewed" note
in the picker. Do not mark a language reviewed on your own.

## Ground rules

* Keep valid JSON: double quotes, commas between entries, no comments.
* Never rename or remove a key that exists in `app_en.arb`; other code depends
  on it.
* Never edit `app_localizations*.dart`; your changes will be overwritten.
* Keep `@@locale` correct and unique.
* Translate UI terms consistently (for example, pick one word for "chat" and
  use it everywhere).
* Prefer short, plain wording — these are buttons and labels, not prose.
