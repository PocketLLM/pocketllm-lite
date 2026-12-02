<div align="center">

<img src="assets/branding/blorple-logo.png" width="112" alt="Blorple logo" />

# Blorple

**Private AI that lives on your phone. A local-first AI chat workspace for Android.**

_Formerly PocketLLM Lite (renamed 2026-12-02). Same app, same MIT code, same developer._

[![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter)](https://flutter.dev)
[![Version](https://img.shields.io/badge/version-1.0.63-6750A4)](CHANGELOG.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-2E7D32.svg)](LICENSE)

[Download APK](https://github.com/blorpleapp/blorple/releases/latest) ·
[Website](https://www.blorple.app/) ·
[Quick start](#try-it-in-five-minutes) ·
[Benchmarks](https://www.blorple.app/benchmarks) ·
[Privacy Policy](https://www.blorple.app/privacy) ·
[Known limitations](docs/KNOWN_LIMITATIONS.md) ·
[Authors](AUTHORS.md) ·
[Contribute](CONTRIBUTING.md)

</div>

---

## Why Blorple

- **Runs GGUF models directly on your phone.** On-device inference runs through
  [llama.cpp](https://github.com/ggml-org/llama.cpp) (via
  [llamadart](https://pub.dev/packages/llamadart)). Download curated starter
  weights with pinned sizes, SHA-256 digests, and licenses in one tap, browse
  and pull GGUF quantizations from Hugging Face Hub, or import any `.gguf` file
  from device storage. Legacy Cactus bundles still load for older installs. No
  account and no hosted inference.
- **Bring your own server whenever you want.** Connect a local or LAN
  [Ollama](https://ollama.com) host, LM Studio, vLLM, or any OpenAI-compatible
  `/v1` endpoint from the same model switcher. Blorple makes it clear when
  requests stay on-device versus when they use a server you configured.
- **Acts on your apps, with your say.** Built-in local tools and Android app
  connectors let models calculate, read live device context, search your
  documents and notes, look up contacts, draft SMS or email, and prepare
  calendar events, alarms, or timers using interactive confirmation cards. Every
  tool can be set to *Auto-run*, *Ask first*, or *Disabled* globally or per
  persona.
- **You decide when the network is used.** Every app-managed connection goes
  through a single policy gateway ([`assets/network_policy.json`](assets/network_policy.json))
  with a live session audit log. *Strict Offline Mode* blocks all non-loopback
  traffic from the app with one switch.
- **Your documents and memories stay in your sandbox.** Import PDF, TXT,
  Markdown, or CSV files for keyword, semantic, or hybrid RAG with source
  passage chips, inspect or edit extracted local memories, and export
  password-derived AES-256-GCM `.pllm` encrypted backups.
- **No ads, no analytics, no tracking SDKs.** Regression suites in
  [`test/regressions`](test/regressions) fail the build if ad, telemetry, or
  unapproved network paths appear.

---

## What it looks like (v1.0.58)

Real captures from the **v1.0.58** Android build (see
[`docs/videos/v1-0-58-onboarding-shark-dive.mp4`](docs/videos/v1-0-58-onboarding-shark-dive.mp4)
for the live 5-act 3D morphing onboarding and shark dive transition).

| 5-Act 3D Onboarding (Bitmap Light) | Slide 5 Ready & Theme Switcher (Ocean Dark) | Empty Chat & Interactive ASCII Shark |
| :---: | :---: | :---: |
| <img src="docs/screenshots/android/v1-0-58-onboarding-globe-light.png" width="240" alt="Slide 1 of the 5-act 3D onboarding in Bitmap Light mode showing a Bayer-dithered rotating 3D globe and progressive Next pill" /> | <img src="docs/screenshots/android/v1-0-58-onboarding-shark-ready.png" width="240" alt="Slide 5 of onboarding in Ocean Dark mode showing the phosphor ASCII shark, Light/Dark pill toggle, and Get Started button" /> | <img src="docs/screenshots/android/v1-0-58-chat-shark-empty.png" width="240" alt="Empty chat screen in Ocean Dark mode with the PixelOrb persona avatar, Set up a model status pill, swimming ASCII shark, and floating Liquid Glass composer" /> |

| 4-Path `"Set up a model"` Sheet | Docked Liquid Glass Sidebar | Tools & App Permissions |
| :---: | :---: | :---: |
| <img src="docs/screenshots/android/v1-0-58-model-setup-sheet.png" width="240" alt="Frosted Liquid Glass Set up a model bottom sheet offering 1-tap On-Device llama.cpp models, Local Ollama, OpenAI-Compatible Server, and Import Local .gguf File" /> | <img src="docs/screenshots/android/v1-0-57-sidebar.png" width="240" alt="Docked frosted workspace sidebar with search, workspace shortcuts, All and Pinned recent chats, and profile footer" /> | <img src="docs/screenshots/android/v1-0-50-tools-tab.png" width="240" alt="Tools and App Permissions screen showing active tool counts, per-tool execution policies, and native Android app connectors" /> |

---

## What works in v1.0.58

| Area | What you get |
| --- | --- |
| **Onboarding & Motion** | 5-act 1,280-point 3D ASCII & 4×4 Bayer-halftone morphing onboarding (Globe Core, Offline Vault, Connected Apps, Rainbow Voice Wave, Swimming Shark) across **Bitmap Light** and **Ocean Dark**, handing off seamlessly via a 3D shark dive into an autonomous, touch-reactive underwater chat shark (dims to `13%` once messages begin; replayable anytime) |
| **Chat & Liquid Glass UI** | Streaming local & remote chat, floating zero-haze Liquid Glass composer with local prompt refinement (`+ -> Improve` with `Accept` / `Reject` review), docked parallax sidebar with search & `All` / `Pinned` filters, tap-to-focus bubble actions (`Star`, `Copy`, inline `Edit`), conversation branching, live `<think>` reasoning trace sheets, and post-reply `tok/s` speed badges |
| **Personas & Skills** | Custom personas with deterministic `8×8` living pixel-mosaic avatars (`PixelOrbAvatar`), system prompts, temperature overrides, and per-persona tool scoping; Markdown `SKILL.md` skills with `/` input autocomplete and GitHub raw URL import |
| **Models & Downloads** | 4-option `"Set up a model"` sheet, device-RAM-ranked verified GGUF starter catalog (`llama.cpp`), 2-column Model Store with live Hugging Face GGUF search, gated-repo token support, resumable size & SHA-256 verified downloads with live progress strips, local `.gguf` import, automatic 2048-token context fallback on tight RAM, and system memory-pressure auto-unload |
| **Tools & App Connectors** | Multi-format local tool calling (JSON, Llama, Qwen, Hermes) enabled out of the box with `Auto-run` / `Ask first` / `Disabled` controls: safe calculator, live device/time context, local notes, reminders, clipboard, local RAG lookup, Android Contacts/Calendar/Clock/SMS/Email connectors with interactive confirmation cards, collapsible `"Used N tools"` timelines, and policy-gated Tavily web search |
| **Documents (RAG)** | PDF, TXT, Markdown, and CSV ingestion; keyword, semantic, or hybrid (BM25 + vector + MMR) retrieval with tappable source-passage chips |
| **Vision & OCR** | Android on-device text recognition (ML Kit Latin); image attachments enabled when the selected model or provider confirms vision support |
| **Voice** | Hands-free Voice Mode screen with reactive audio HUD, guided SHA-256-verified Whisper bundle install for on-device transcription, dictation, and text-to-speech |
| **Memory & Privacy** | Local memories linked to source turns with a dedicated Memory Inspector, rolling conversation summaries, Strict Offline Mode, live outbound network audit log, secure-storage API keys, and AES-256-GCM `.pllm` encrypted backups with rollback |
| **Updates & What's New** | GitHub release updater (check on by default, can be turned off; installs only after you confirm) matching device ABI with SHA-256 verification and Android Package Installer permission resume, plus non-blocking `"What's New"` release banners |
| **Developer & Lab** | Authenticated local OpenAI-compatible HTTP server (`/v1/models`, `/v1/chat/completions` with SSE, `/v1/embeddings` bound to loopback by default), Prompt Lab, side-by-side A/B model comparison, and on-device `tok/s` / TTFT benchmarker |
| **Localization** | In-app language picker wired for System default, English, Spanish, Hindi, Japanese, Korean, and Chinese across core chat, history, model setup, and onboarding (`212` keys per locale; remaining settings screens stay in English and non-English strings are marked unreviewed) |

Anything not listed here is not claimed. See
[`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md) for current platform
and verification boundaries, and
[`docs/DEVICE_COMPATIBILITY.md`](docs/DEVICE_COMPATIBILITY.md) for measured
physical-phone speeds.

---

## Try it in five minutes

1. **Install.** Download the APK matching your device from the
   [v1.0.58 release](https://github.com/blorpleapp/blorple/releases/tag/v1.0.58)
   and verify it against `SHA256SUMS.txt`:
   - **`arm64-v8a`** *(recommended — most Android phones from 2017 onward)*:
     includes the full on-device `llama.cpp` GGUF runtime (and legacy Cactus
     runtime).
   - **`x86_64`**: includes `llama.cpp` for desktop Android emulators.
   - **`armeabi-v7a`**: 32-bit build without native on-device inference; works
     with Ollama or OpenAI-compatible servers, OCR, and documents.
   - Requires Android 7.0 (API 24) or newer. Release APKs in this repository are
     currently debug-signed engineering builds (see
     [Release signing](docs/RELEASE_SIGNING.md) and
     [Known limitations](docs/KNOWN_LIMITATIONS.md)).
2. **Complete the 5-act onboarding.** Swipe or tap through the 3D overview,
   pick **Light** or **Dark** on the final slide, and tap **Get Started** to
   dive into Chat.
3. **Set up a model.** Tap **Set up a model** in the top bar and pick one of
   four paths:
   - *Download On-Device Model*: grab a device-matched verified GGUF starter
     model (such as Qwen3 0.6B, Gemma 3 1B, Llama 3.2 1B, or Qwen3 1.7B — a
     0.6B–1.7B Q4 model is roughly 0.4 to 1.2 GB over Wi-Fi).
   - *Connect Local Ollama*: point to `http://127.0.0.1:11434` or your LAN
     desktop host.
   - *OpenAI-Compatible Server*: link LM Studio, vLLM, or any `/v1` endpoint.
   - *Import Local `.gguf` File*: load weights directly from phone storage.
4. **Chat, attach docs, or run tools.** Every reply comes from your selected
   model — if a model or prerequisite is missing, the app tells you directly
   instead of faking output.

### Hardware guidance

RAM is the primary constraint: the quantized GGUF file plus its KV context cache
must fit in free memory alongside Android. Blorple profiles device RAM, CPU
cores, ABI, and free storage to rank starter models conservatively and displays
`unknown` whenever Android does not expose a metric. Measured speeds on a
physical Pixel 10 (Tensor G5, 12 GB) across five GGUF models are recorded in
[`docs/DEVICE_COMPATIBILITY.md`](docs/DEVICE_COMPATIBILITY.md). Community
reports from additional devices and quantizations are welcome (see
[Contributing](#contributing)).

---

## Privacy model in one paragraph

Chats, documents, vector indexes, notes, and memories live inside the app
sandbox. On-device `llama.cpp` inference never transmits prompts or completions.
Outbound network traffic occurs only for explicit, user-visible features (model
catalog search/downloads from Hugging Face, GitHub update checks (on by default, can be turned off), opt-in
Tavily web search, or remote Ollama/OpenAI servers you configure). Turning on
*Strict Offline Mode* blocks all non-loopback app traffic at the transport
gateway. It is an application-level boundary rather than an OS firewall:
handing data to an external Android app via an intent (such as opening your mail
or SMS app with a confirmed draft) leaves Blorple's sandbox. Full policy:
[`SECURITY.md`](SECURITY.md) and
[`assets/network_policy.json`](assets/network_policy.json).

---

## Build from source

```bash
git clone https://github.com/blorpleapp/blorple.git
cd blorple
flutter pub get
flutter analyze
flutter test
flutter run                      # requires an Android device or emulator
flutter build apk --split-per-abi --release
```

Pinned and CI-verified against **Flutter 3.41.9** (Dart 3.11) and Java 17 with
the Android SDK. See [`CONTRIBUTING.md`](CONTRIBUTING.md) for coding guidelines
and verification checks.

---

## Repository layout

```text
lib/
├─ core/
│  ├─ avatar/          deterministic 8×8 PixelOrbAvatar engine
│  ├─ design_system/   Pocket Design System tokens, glass controls & tool jackets
│  ├─ onboarding/      versioned What's New notification & spotlight tour engine
│  ├─ theme/           cached Material 3 theme & appearance providers
│  └─ widgets/         3D ASCII/Bitmap & shark engine, Liquid Glass composer/sidebar/toggles
├─ design_system/      shared surfaces, primitives, typography & component gallery
├─ features/           chat, onboarding, model_browser, rag, voice, settings, profile, sharing, ...
├─ l10n/               ARB localization catalogs (en, es, hi, ja, ko, zh)
├─ models/             Hive persistence models, tool call records & manifests
└─ services/           llama.cpp & remote inference, tool calling, Android connectors,
                       network policy gateway, resumable downloads, hybrid RAG & encrypted backup
webapp/                Next.js Web Edition and marketing site (auto-synced with GitHub releases)
docs/                  device benchmarks, architecture/design docs, screenshots, demo videos & audits
release/               per-version GitHub release notes
scripts/release/       APK signature verification & SHA-256 checksum scripts
test/                  unit, widget, accessibility & privacy/truth regression suites
```

---

## Web Edition

[`webapp/`](webapp/) contains the Next.js browser workspace and project website.
It connects to Ollama or OpenAI-compatible endpoints you control and stores
conversations locally in IndexedDB. It does not bundle the Android `llama.cpp`
native runtime.

---

## Contributing

Blorple is MIT licensed. Bug reports, physical-device compatibility
measurements, translation reviews, accessibility testing, documentation, and
focused pull requests are welcome. Start with
[`CONTRIBUTING.md`](CONTRIBUTING.md), follow the
[Code of Conduct](CODE_OF_CONDUCT.md), and check open
[`good first issue`](https://github.com/blorpleapp/blorple/labels/good%20first%20issue)
items. Report security issues privately via [`SECURITY.md`](SECURITY.md).

## Further reading

[Website](https://www.blorple.app/) ·
[Privacy Policy](https://www.blorple.app/privacy) ·
[Terms of Service](https://www.blorple.app/terms) ·
[Obtainium config](obtainium.json) ·
[Authors](AUTHORS.md) ·
[Changelog](CHANGELOG.md) ·
[Release notes](RELEASE_NOTES.md) ·
[Device compatibility](docs/DEVICE_COMPATIBILITY.md) ·
[Known limitations](docs/KNOWN_LIMITATIONS.md) ·
[Design system](docs/DESIGN_SYSTEM.md) ·
[Release signing](docs/RELEASE_SIGNING.md)
