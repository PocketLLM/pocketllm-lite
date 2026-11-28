# PocketLLM Lite v1.0.57 - Rock-Solid Sidebar Rendering

PocketLLM Lite v1.0.57 fixes the crash that could hit when the docked workspace
sidebar opened: `No Material widget found` followed by
`A RenderFlex overflowed by 99813 pixels on the right`.

The sidebar panel is drawn beside the chat `Scaffold`, not inside it, so it had
no `Material` ancestor. Bare ink widgets in the panel (the `Recent Chats` link,
header search/close buttons, and footer settings button) therefore failed to
build and were replaced by the debug `ErrorWidget`, which then overflowed the
panel. The panel now renders its content inside a transparent `Material`.

## What changed

- The docked Liquid Glass sidebar wraps its header, scrollable body, and footer
  in `Material(type: MaterialType.transparency)`, so every `InkWell`,
  `IconButton`, and `FilledButton` inside it has the ancestor Material Design
  requires.
- Frosted gradient, blurred scrim, parallax, drag-to-close physics, ink
  splashes, tooltips, chat history search, and the `All` / `Pinned` filters are
  unchanged.
- Added a widget regression test that opens the sidebar with a bare `InkWell`
  and `IconButton`, asserts a Material ancestor, taps through, and requires zero
  exceptions.
- CI and release workflows are pinned to Flutter `3.41.9`, the SDK this project
  is developed and verified against, so newer stable SDKs no longer turn
  `flutter analyze` red over the upstream `material_ui` deprecation.

## Verification

- App version: `1.0.57+57`
- `flutter analyze`: passed with no issues
- `flutter test`: 582 tests passed
- Per-ABI Android release APKs: built
- SHA-256 checksums: included in `SHA256SUMS.txt`

## Signing notice

These APKs are signed with the Android debug certificate, consistent with the
v1.0.52 - v1.0.56 engineering builds, because no production signing key is
available in this checkout. They install as upgrades over those releases (same
certificate). They are not Play Store production artifacts.

Choose the APK matching your device architecture - most modern Android phones
use `arm64-v8a`. Checksums are provided in `SHA256SUMS.txt`.

See `RELEASE_NOTES.md`, `CHANGELOG.md`, and `docs/RELEASE_SIGNING.md` for the
complete record.
