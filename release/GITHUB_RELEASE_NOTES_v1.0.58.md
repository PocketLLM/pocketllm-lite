# PocketLLM Lite v1.0.58 - Cinematic 5-Act 3D Onboarding, Shark Dive & Interactive Chat Shark

PocketLLM Lite v1.0.58 replaces the legacy onboarding flow with a 1,280-point 3D
ASCII & Bayer-halftone Bitmap morphing experience and brings an autonomous,
touch-reactive underwater ASCII shark and a 4-path Liquid Glass `"Set up a model"`
sheet directly into Chat.

## What changed

- **Cinematic 5-Act 3D Morphing Onboarding:** Both existing users upgrading to
  v1.0.58 and new installs experience the 5-act flow once (with completion saved
  to local settings via `cinematic_onboarding_v1_completed`, and replayable any
  time from Sidebar -> More -> `Replay Onboarding` or Settings):
  1. *AI that lives on your phone.* — Rotating 3D Globe Core with pulsing silicon
     nucleus and orbiting satellite.
  2. *Private by architecture.* — Offline Padlock Vault with hollow keyhole and
     rotating sealed scanner ring.
  3. *Acts on your apps, with your say.* — Live-hand Alarm Clock, pulsing
     Calendar sheet, and Checkmark ring linked by animated data bridges.
  4. *Speak naturally. Shape personas.* — 19-column + 3-ribbon Voice Wave driven
     by a 3D Perlin rainbow spectrum (tap silently shifts the spectrum).
  5. *Your pocket engine is ready.* — Swimming ASCII Shark with inline
     `Light | Dark` frosted glass theme toggle and progressive expanding pill CTA.
- **Seamless Hydrodynamic 3D Shark Dive -> Interactive Chat Shark:** Tapping
  `Get Started` or `Skip` plunges the 3D shark along an S-arc with wake droplets
  and a 32-column pixel spread, handing off live swimming position, heading,
  velocity, and tail phase directly into Chat with zero pause. Tap open water
  for expanding ASCII ripples + shark attraction, or tap the shark directly for
  a burst-dart and bubble spray. Smoothly dims to `13%` opacity once messages
  start.
- **4-Option Liquid Glass `"Set up a model"` Sheet & Live Download Strip:** Tap
  the top-bar model pill for 1-tap verified `llama.cpp` starter GGUF downloads
  (with a frosted live progress strip over the shark), Local Ollama endpoint
  setup, OpenAI-Compatible `/v1` server linking, or local `.gguf` file import.
- **Non-Blocking `"What's New"` Notification:** v1.0.58 announces release
  highlights once via a sleek dismissible frosted notification banner beneath
  the top bar instead of a full-screen blocking guided tour.
- **Startup, Android Install & Localization Polish:** Fixed `+4000` Android
  versionCode offset (`4058` for v1.0.58) to prevent downgrade install failures,
  cached `AppTheme` and splash geometry for smoother startup, and completed
  missing localization strings across Spanish, Hindi, Japanese, Korean, and
  Chinese.

## Verification

- App version: `1.0.58+58` (Android `versionCode`: `4058`)
- `flutter analyze`: passed with no issues
- `flutter test`: passed across onboarding, chat, release tour, release truth,
  and accessibility suites
- Per-ABI Android release APKs: built (`arm64-v8a`, `armeabi-v7a`, `x86_64`)
- SHA-256 checksums: included in `SHA256SUMS.txt`

## Signing notice

These APKs are signed with the Android debug certificate, consistent with the
v1.0.52 - v1.0.57 engineering builds, because no production signing key is
available in this checkout. They install as upgrades over those releases (same
certificate). They are not Play Store production artifacts.

Choose the APK matching your device architecture - most modern Android phones
use `arm64-v8a`. Checksums are provided in `SHA256SUMS.txt`.

See `RELEASE_NOTES.md`, `CHANGELOG.md`, and `docs/RELEASE_SIGNING.md` for the
complete record.
