# Blorple v1.0.66: Code Mode on your phone

## Highlights

- **Code mode:** open **Code** from the sidebar and let a model write files and run commands in Termux, Android's Linux Terminal or your own bridge, over `127.0.0.1` only. One setup command pairs them.
- **You approve each step:** Manual asks before every write and command. Accept edits, Plan, Build and Bypass all are one tap away, and destructive commands still ask.
- **Terminals and background tasks:** open your own shells beside the agent's, share output back into the chat, and watch or stop running jobs from the sidebar.
- **Tool calls reach their tools:** when a small model such as Gemma 4 writes the call inside its reasoning, the approval card now appears.
- **Fixes:** the terminal is readable in dark theme, Back from Code mode returns to the chat, tool cards show full titles, the tokens-per-second figure is left out on tool turns, and the Translator box has one outline.
- **Harder to tamper with:** official builds refuse to run once re-signed, plain `http://` is limited to your own device and network, and Google ML Kit asks before its first use.

## Install notes

- **New package name `app.blorple.android`.** This build installs as a new app and does not update v1.0.64 or earlier. Export a backup in the old app, import it in the new one, then remove the old app.
- APKs are signed with the production certificate, SHA-256 `C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`. Verify downloads with `SHA256SUMS.txt`.
- Most phones need `arm64-v8a`.
- Code mode needs Termux from F-Droid or GitHub. Setup guide: https://www.blorple.app/code

## Media

Recorded on a Pixel 10 with Gemma 4 E2B: `docs/videos/v1-0-66-code-run.mp4`.

Screenshots: `docs/screenshots/android/v1-0-66-write-approval.png`, `v1-0-66-code-approval.png`, `v1-0-66-code-reply.png`, `v1-0-66-terminal-dark.png`, `v1-0-66-translator.png`.

---

# Blorple v1.0.65 — Code Mode, Multi-Terminal Bridge & Background Tasks

## Highlights

- **Dedicated Code Mode in the Sidebar:** open **Code** from the Liquid Glass sidebar to connect **Termux**, **Android Linux Terminal (AVF)**, or a custom local bridge over `127.0.0.1` without bundling any binaries inside the APK.
- **One-Line Setup & Automatic Pairing:** copy the setup script from the Connect Shell sheet (hosted at `https://www.blorple.app/setup.sh`); it verifies the bridge SHA-256 checksum, creates a 256-bit Bearer token, acquires `termux-wake-lock`, and hands focus straight back to Blorple via `blorple://pair`.
- **Multi-Terminal Switcher (`+ New terminal`):** every Code session gets its own isolated agent shell and workspace, while you can spawn independent user terminals anytime with full ANSI/VT100 color output, quick keys, and one-tap output sharing back to chat.
- **Sidebar Background Tasks Monitor:** inspect Running and Finished shell jobs across sessions with live timers, full stdout logs, jump-to-terminal, and direct Stop controls.
- **Five Permission Modes:** switch between **Manual**, **Accept edits**, **Plan**, **Build**, and red **Bypass all** (with warning confirmation and catastrophic command protection) directly in the composer toolbar or `+` menu, plus inline Approve / Edit / Deny shell cards and generated artifact previews.

- **Harder to tamper with:** official builds refuse to run once re-signed, plain `http://` is limited to your own device and network, and Google ML Kit asks before its first use.

### Media

Screenshots (emulator, Qwen3 0.6B): `docs/screenshots/android/v1-0-65-ready.png`, `v1-0-65-chat.png`, `v1-0-65-context.png`, `v1-0-65-model-store.png`, `v1-0-65-code.png`, `v1-0-65-translator.png`.

### Notes

- **New package name `app.blorple.android`:** this build installs as a new app and does not update v1.0.64 or earlier. In the old app export a backup, import it in the new one, then remove the old app. GitHub APKs are signed with the production certificate, SHA-256: `C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`. Verify downloads with `SHA256SUMS.txt`.

---

# Blorple v1.0.64 — Cleaner Screens

## Highlights

- **Titles only:** list rows, sheets, dialogs and empty states across the app lose their explanatory second lines. Short status and metadata stay, and so do safety warnings.
- **MCP in Connectors:** remote MCP tool servers and the fast tool router sit in Settings › Connectors › Tools, right after the web search providers.

### Media

`docs/screenshots/android/v1-0-64-settings.png`, `v1-0-64-connectors-mcp.png`, `v1-0-64-mcp-sheet.png`, `v1-0-64-translator.png`, `v1-0-64-system-updates.png`.

### Notes

- Same package name and signing key as v1.0.60 and later, so it installs over earlier builds. Production certificate SHA-256: `C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`. Verify downloads with `SHA256SUMS.txt`.

---

# Blorple v1.0.63 — LiteRT-LM, Image Studio, Offline Translator & Liquid Glass Everywhere

## Highlights

- **LiteRT-LM runtime & smarter Model Store:** run `.litertlm` models alongside `llama.cpp` GGUF weights, with mobile-safe Hugging Face filtering, HTTP 416 download recovery, and dynamic device-aware RAM recommendations. Incompatible bundles are blocked clearly; size warnings always let you choose *Download Anyway* or *Continue Anyway*.
- **Image Studio & Offline Translator:** generate images on device, remove image backgrounds, and translate 59 languages offline (including camera OCR translate) with on-demand packs gated by Strict Offline controls.
- **Neural TTS, LAN Web UI & crash-learned recovery:** optional neural voice output, a browser chat UI (`/ui`) on the local API server, a tiny function-calling sidecar option, and automatic context recovery after low-RAM crashes.
- **Liquid Glass everywhere & cleaner chat:** unified neutral Liquid Glass sheets, dialogs, and Settings pages with zero clutter or redundant subtitles; redesigned Liquid Glass Update bottom sheet with *Remind Me Later* / *Never Mind*; auto-update checks on by default with a confirmation guard when disabled.
- **Better chat ergonomics:** bubble-less AI replies, avatars off by default, inline message editing straight in the chat composer, no intrusive long-press overlay, active blue Web Search indicator on all phone widths, and smooth keyboard-lift auto-scroll during streaming.

- **Renamed to Blorple (formerly PocketLLM Lite, 2026-12-02):** same app, same MIT code, same package name and signing key, so it installs over earlier builds. About now shows the website and source links.

### Media

`docs/screenshots/android/v1-0-63-whats-new.png`, `v1-0-63-settings.png`, `v1-0-63-model-store.png`, `v1-0-63-model-store-litertlm.png`, `v1-0-63-sidebar-translator-studio.png`, `v1-0-63-translator.png`, `v1-0-63-about-formerly.png`, `v1-0-63-system-updates.png`, `v1-0-63-connectors-mcp.png`, `v1-0-63-mcp-sheet.png`.

### Notes

- Automatic update checks are now **on by default**. They ask `api.github.com` for the latest release and send only the app version and standard HTTP headers. Turn them off in Settings › System & Updates; Strict Offline also blocks them. Installing an update still needs your confirmation.
- Same package name and signing key as v1.0.60 and later, so it installs over earlier builds. Production certificate SHA-256: `C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`. Verify downloads with `SHA256SUMS.txt`.

---

# PocketLLM Lite v1.0.62 — Liquid Glass Settings

## Highlights

- **One look across Settings:** every Settings page, and every page Settings opens, now has the floating Liquid Glass top bar from Connectors. Lists scroll softly under the frosted bar, and all buttons stay where they were.
- **Status lines kept:** pages that showed a second line under the title, like Profile's "Unsaved changes", still do.
- **Media:** Pixel 10 screenshots of Settings to be added before the GitHub release.

---

# PocketLLM Lite v1.0.61 — Faster, More Focused Replies

## Highlights

- **No more tools on "hello":** each message is checked first. Small talk gets a direct answer; other messages are offered only the tools they ask for.
- **Right answers for sums, timers and alarms:** these requests now always go through their tool instead of the model guessing.
- **Thinking that ends:** reasoning models think only for harder questions, within a 512-token budget, and are made to answer if they run over.
- **Quicker turns:** greetings skip document search, memory lookup and device telemetry.
- **The chat follows the reply:** auto-scroll while you are near the bottom; the down-arrow button is gone.
- **Lighter on the CPU:** the background shark freezes during conversations and streaming redraws less often.

- **Media (emulator, Qwen3 0.6B):** `docs/screenshots/android/v1-0-61-hello-direct-reply.png`, `docs/screenshots/android/v1-0-61-thinking-then-answer.png`, `docs/screenshots/android/v1-0-61-calculator-forced-tool.png`.

---

# PocketLLM Lite v1.0.60 — Terms of Service & a Full Website

## Highlights

- **Terms of Service in the app:** Settings › Terms of Service now explains that PocketLLM Lite is free, open source and provided as is, and that you are responsible for the models, providers and keys you use and for checking AI output.
- **Up-to-date privacy policy:** the in-app and website privacy policies list every web search provider and page reader added in v1.0.59.
- **A real website:** pocketllm-lite.vercel.app now has download, features, privacy, terms, security, FAQ, docs, benchmarks, changelog, 12 articles and honest comparison pages, with search-engine and AI-search metadata.
- **Media:** none new for this version; the in-app change is a text screen in Settings. Website pages were checked with the site's Playwright suite, not on a phone.

### Install notes

- **Android 9 or newer:** install v1.0.60 over your current version as usual. The APK carries a signing-key rotation proof from the old certificate, so Android accepts it as an update and keeps your data.

- **Android 7 or 8:** these versions cannot read the rotation proof. Before updating, create a backup in **Settings › Chats & Local Data**, copy it off the app, uninstall, install v1.0.60, then restore the backup. Models must be downloaded again.

Verify the download with `SHA256SUMS.txt` and `apksigner verify --print-certs`. Beyond signing, this release adds the Terms of Service screen and updated privacy text; Google Play publishing is not set up yet.

---

# PocketLLM Lite v1.0.59 — Web Search Without Keys, Bring Your Own Providers & Connectors

## Highlights

- **Web search works out of the box:** Turn on web search from the + button and choose the search the model uses. DuckDuckGo, Wikipedia and arXiv need no key; Jina Reader reads pages without one.
- **Bring your own keys or servers:** Tavily, Brave Search, Exa, Firecrawl, Jina, TinyFish, Serper, SerpApi, Perplexity, You.com, Parallel, Bright Data, Browserbase, your own SearXNG or Crawl4AI server, and MCP search servers. Keys stay in the phone's secure storage.
- **Automatic fallback:** If a provider rejects the key, hits its limit or is down, the next one answers; the chat shows where the results came from.
- **Connectors:** Tools & Permissions is renamed Connectors, with a detached Liquid Glass top bar, Tools and App permissions tabs, provider logos, a Test button for every provider, and a test search that shows each fallback step.
- **Media (emulator, v1.0.59 profile build):** `docs/screenshots/android/v1-0-59-web-search-picker.png`, `docs/screenshots/android/v1-0-59-plus-sheet-web-search.png`, `docs/screenshots/android/v1-0-59-connectors-tools.png`, `docs/screenshots/android/v1-0-59-search-behaviour-test.png`. Not yet captured on a real phone (the Pixel was not connected); no demo video yet.

---

# PocketLLM Lite v1.0.58 — Cinematic 5-Act 3D Morphing Onboarding, Shark Dive & Interactive Chat Shark

## Highlights

- **Cinematic 5-Act 3D ASCII/Bitmap Onboarding:** Both existing users upgrading to v1.0.58 and new installs experience this flow once (and can revisit anytime via `Replay Onboarding` from Sidebar -> More or Settings) across **Bitmap Light** (4x4 Bayer ordered-dithered ink + ASCII edges) and **Ocean Dark** (4-tier phosphor ASCII + additive bloom):
  1. *AI that lives on your phone.* — Rotating 3D Globe Core with pulsing silicon nucleus and orbiting satellite.
  2. *Private by architecture.* — Offline Padlock Vault with hollow keyhole and rotating sealed scanner ring.
  3. *Acts on your apps, with your say.* — Live-hand Alarm Clock, pulsing Calendar sheet, and Checkmark ring linked by animated data bridges.
  4. *Speak naturally. Shape personas.* — 19-column + 3-ribbon Voice Wave driven by a 3D Perlin rainbow spectrum (tap silently shifts the spectrum).
  5. *Your pocket engine is ready.* — Swimming ASCII Shark with inline `Light | Dark` frosted glass theme toggle and progressive expanding pill CTA.
- **Seamless Hydrodynamic 3D Shark Dive -> Live Interactive Chat Shark:** Tapping `Get Started` or `Skip` plunges the 3D shark along an S-arc with trailing wake droplets and a 32-column pixel spread while handing live swimming momentum directly into Chat with zero pause, where the autonomous underwater shark responds to open-water taps (ASCII ripples + attraction) and direct taps (burst-dart + bubble spray), dimming cleanly to `13%` once messages begin.
- **4-Option Liquid Glass `"Set up a model"` Sheet & Non-Blocking What's New Notification:** Tapping `Set up a model` opens a frosted 4-path setup sheet (1-tap On-Device `llama.cpp` starter weights with a live progress strip over the shark, Local Ollama endpoint setup, OpenAI-Compatible `/v1` server linking, and `.gguf` file import), while `"What's New · v1.0.58"` appears once as a sleek non-blocking notification banner rather than a full-screen guided tour.
- **Cleaner Startup, Installs & Translations:** Android version codes now carry a fixed `4000` offset so v1.0.58 (`4058`) and every later build install over older `4xxx` APKs instead of failing with a downgrade error and wiping local data; the Material theme is now built once instead of on every rebuild; the splash grain and flower matrix are precomputed instead of recalculated every frame; the native splash stays up until Flutter's first frame; text-to-speech only starts when first used; and the five missing language-picker strings are translated in Spanish, Hindi, Japanese, Korean, and Chinese.
- **Media (emulator, v1.0.58 build):** `docs/screenshots/android/v1-0-58-onboarding-globe-light.png`, `docs/screenshots/android/v1-0-58-onboarding-voice-dark.png`, `docs/screenshots/android/v1-0-58-onboarding-shark-ready.png`, `docs/screenshots/android/v1-0-58-chat-shark-empty.png`, `docs/screenshots/android/v1-0-58-model-setup-sheet.png`, `docs/videos/v1-0-58-onboarding-shark-dive.mp4`.

---

# PocketLLM Lite v1.0.57 — Rock-Solid Sidebar Rendering

## Highlights

- **Sidebar Opens Without Errors:** The docked Liquid Glass sidebar now renders inside its own transparent `Material` surface. Opening it no longer throws `No Material widget found` from the `Recent Chats` link, header search/close buttons, or footer settings button, and the follow-on `RenderFlex overflowed by 99813 pixels` crash is gone.
- **Intact Glass Styling & Interaction:** The frosted gradient, blurred scrim, parallax, drag-to-close, ink splashes, tooltips, and chat-history filters behave exactly as before — only the missing Material layer was added.
- **Regression Guard:** A new widget test opens the sidebar with bare ink widgets and fails if the Material ancestor is ever removed again.
- **Screenshots (emulator, v1.0.57 build):** `docs/screenshots/android/v1-0-57-sidebar.png`, `docs/screenshots/android/v1-0-57-whats-new-tour.png`.

---

# PocketLLM Lite v1.0.56 — Tools Ready Out of the Box, Multi-Format Tool Calling & Unique Release Tours

## Highlights

- **Tools Enabled by Default & Smoother Local Execution:** On-device tools (Calculator, Calendar, Contacts, Notes, Reminders, Device Telemetry, Local RAG, SMS & Email drafts) are now enabled automatically in every new chat while preserving Strict Offline and confirmation guardrails.
- **Universal Local Model Tool Parsing & Argument Normalization:** Local GGUF models (Qwen, Llama 3.2, Gemma, Phi, Hermes) can now call tools using `arguments`, `parameters`, JSON-stringified arguments, OpenAI `function` wrappers, or zero-argument shorthand, with automatic integer/number coercion and friendly aliases (`minutes` on timers, `start` on calendar cards).
- **Fresh Per-Release `"What's New"` Tours:** Every app version now ships its own unique spotlight walkthrough (with an automated test ensuring tours are never recycled across updates).

---

# PocketLLM Lite v1.0.55 — Reliable GGUF & Hugging Face Model Loading, Chat Polish & Unified Pocket Design System

## Highlights

- **Reliable On-Device & Hugging Face GGUF Discovery + Loading:** Fixes the bug where installed starter or Hugging Face GGUF models were invisible in the Chat top bar (`+ Set up a model`) or failed to load. Every downloaded model now appears immediately in `Model Store -> Installed` and the Chat picker, excludes standalone `mmproj` projectors from default HF downloads, offers `"Use in Chat"` directly on HF variants, and automatically retries with a 2048-token context if a large GGUF hits device memory limits.
- **Cleaner Chat Bar, Post-Response Token Speed & Polished Sidebar:**
  - Token speed (`tok/s`) now appears after an assistant reply finishes right next to Copy, Speaker, and Save instead of cluttering the top AppBar.
  - Removed the redundant `Enhance` pill from the composer bar (Prompt Improve remains in the `+` menu).
  - Updated the docked sidebar with the real PocketLLM app logo, a direct `Check for Updates` workspace button, tappable `Recent Chats` opening full Chat History, and a minimal footer showing only your username and Settings.
- **Unified Pocket Design System (`lib/core/design_system/`):** Introduces frosted pill `PocketGlassSegmentedControl`, numeric `PocketPrecisionBarSlider`, `PocketOdometerScrubber`, `PocketDotStepSelector`, `PocketGlassPickerSheet`, and color-jacketed in-chat tool confirmation cards (`PocketToolJacketCard`, `PocketClockScrubberCard`, `PocketCalendarPickerCard`) across Appearance, Tools & Permissions, Prompt Lab, Chat Settings, Model Settings, Knowledge Base, and Tool Timelines.

---

# PocketLLM Lite v1.0.54 — Polished Liquid Glass Composer, Docked Sidebar & Animated Spotlight Tour

## Highlights

- **Crisp Liquid Glass Chat Composer:** Completely eliminates idle white edge haze with a 1px specular lip, gentle focus spring lift, and 3-layer prismatic optics that illuminate strictly while refining a prompt locally (`Accept` / `Reject`). Existing Send/Stop and Voice Conversation controls remain untouched.
- **Anchored Tap-to-Focus User Bubble Actions:** Tap any sent message to blur the backdrop cleanly, view exact sent/edited time, and tap `Star`, `Copy`, or inline `Edit` (`Cancel` / `Save`).
- **Docked Left Frosted Workspace Drawer:** Features smooth chat parallax scaling, swipe-left drag-to-close physics, header search toggle, pinned/recent chats, real workspace routes, and live model/Strict Offline status.
- **Animated `"What's New"` Spotlight Tour:** Smooth spotlight transitions with tip callouts on first launch after updating (replayable anytime via Sidebar -> More).

---

# PocketLLM Lite v1.0.53 — Reliable In-App APK Installer & Auto-Resume Permissions

## Highlights

- **Working In-App Android Updates:** Fixes the post-download install failure so downloaded APK updates verify their SHA-256 checksum cleanly and immediately open Android's system Package Installer to replace the previous app version.
- **Seamless `"Install unknown apps"` Permission Flow:** Automatically opens PocketLLM Lite's Android install-permission settings toggle if needed, then resumes downloading or installing the moment you return to the app.
- **Fast Retry & Inline Cancel:** Shows MB download progress inside the button with working cancel (`X`), and caches verified APKs across permission grants or installer cancellations so you never have to re-download ~150 MB.

---

# PocketLLM Lite v1.0.52 — Liquid Glass Experience, Inline Downloads & Reliable Updates

## Highlights

- **Liquid Glass UI & Tactile Physics Toggles:** Every switch in PocketLLM Lite now uses a custom 4-oscillator Liquid Glass toggle engine with automatic sleep at rest, crisp light/dark optics, and smooth rubber-band drag.
- **Inline Download Progress Inside Buttons:** Tapping Download in the Model Store, Model Catalog, or Update dialog morphs the button itself into a smooth animated progress fill bar with live `%` and cancel controls.
- **Floating Glass Composer, Focus Overlay & Docked Workspace Sidebar:** Scroll messages cleanly beneath a translucent composer with zero idle rim glare, refine prompts 100% locally with one-tap Keep/Revert, tap your own messages for instant frosted Edit/Star/Copy focus actions, and swipe open a docked left glass drawer for chats, Personas, Model Store, Knowledge Base, and Tools.
- **GitHub Update Notifications & Split-ABI Matching:** Fixes background/resume update checks to target `rootNavigatorKey`, automatically match your device's ABI APK, and raise an OS update notification when Auto-Update is enabled.
- **Interactive "What's New" Tour:** Highlights each major new control once per update (replayable anytime from the sidebar).

---

# PocketLLM Lite v1.0.51 — Reliable On-Device Chat & Tool Calling Fix

## Highlights

- **Fixes first-turn context overflow on local GGUF models (`Qwen3-1.7B-Q4_K_M`, etc.):** Aligns pipeline context budgeting with llama.cpp (`4096` tokens), accounts for ephemeral `[RUNTIME_CONTEXT]` and structured tool schemas cleanly, eliminates duplicate tool prompt dumps, and adapts reply headroom smoothly on tighter contexts.
- **Fixes `llamadart` GGUF tool-schema errors:** Safely maps tool schemas (Calendar, SMS, Clock, Contacts, Search, Math, Telemetry) so `pattern`, `minimum`, and `maximum` constraints no longer trip `llamadart`'s grammar converter while preserving strict validation before any tool executes.
- **Live streaming & multi-round `<think>` support with tools:** Reasoning and prose now stream live during tool-enabled turns, and multi-round `<think>` blocks stay cleanly folded in the Thinking UI.

---

# PocketLLM Lite v1.0.50 — Local App Connectors, Live Telemetry & Tool Timeline

## Highlights

- **Swipeable Tools & Permissions centre.** Switch between **Tools** and **App Permissions** with a tap or a swipe. Scope tools per persona, set execution policies (`Auto-run`, `Ask first`, `Disabled`), and see active tools alongside Strict Offline status at a glance.
- **Real on-device app connectors.** PocketLLM detects your phone's actual Calendar, Messages, Clock, Contacts, Email, Maps, and Phone apps with their real icons and labels. Supports Calendar read/create, top-5 Contacts lookup, safe zero-permission SMS drafts, opt-in direct SMS (with a guided Android 13–16 Restricted Settings unlock flow), and foreground clipboard reads.
- **Always-on date, time & live device telemetry.** Local models now know the current date, time, timezone, RAM, storage, battery, thermal status, and network mode via an ephemeral `[RUNTIME_CONTEXT]` turn header that preserves KV prefix caching, plus an on-demand `device_telemetry` tool.
- **Integrated Tool Calls Timeline.** Thinking and tool calls live together in a collapsible summary header with overlapping app icons, a clean vertical timeline with real app logos, inline Confirm / Edit / Cancel cards, expandable parameter/result drawers, and persistent history across chats.

### Media
- Screenshots: `docs/screenshots/android/v1-0-50-tools-tab.png`, `docs/screenshots/android/v1-0-50-tool-detail-sheet.png`, `docs/screenshots/android/v1-0-50-app-permissions-tab.png`, `docs/screenshots/android/v1-0-50-app-connector-sheet.png`
- Demo video: `docs/videos/v1-0-50-tools-permissions-demo.mp4`

---

# PocketLLM Lite v1.0.49 — Pixel Orb Avatars

## Highlights

- **A living avatar for every persona.** A small mosaic of drifting colour, unique to each persona and always the same for it. It lives in the persona picker, the persona list, the chat header and, if you turn on "Show avatars", above each reply.
- **It shows what the AI is doing.** Calm at rest, quicker while the model thinks, flowing while a reply streams, breathing while you dictate.
- **Make it yours.** In the persona editor, tap Reroll until you like the orb. Renaming a persona never changes it.
- **Safe for your data.** Existing personas keep working and get a stable orb on first start. Backups store only a short seed, never an image, and older backups restore fine.
- **Ready for agents.** Subagents and swarms mint their own orbs from one shared service, so future multi-agent features look consistent.

Screenshots and demo videos for this version are not included yet: this build has not been captured on a device.

---

# PocketLLM Lite v1.0.48 — Agent Orbs, Activity View, Liquid Glass Everywhere

## Highlights

- **Answers from reasoning models arrive.** Qwen3 and other thinking models now have room to think and then answer.
- **Orbs that say what the AI is doing.** Waiting, thinking, searching, working and loading each have their own animated orb.
- **Two ways to watch the work.** A calm headline for everyday chat, or a detailed activity view with every thought and tool call. Pick one in Settings › Thinking & tools display, or let the app choose.
- **Liquid glass everywhere.** Every sheet and menu shares one frosted-glass look.
- **Everything behind the plus.** Photos, files, templates, web search and personas live in one sheet.
- **Dictation you can see.** Your voice raises a dune of grains that carries each word into place.

Screenshots, demo videos and explanations for 1.0.44 to 1.0.48: [docs/WHATS_NEW_1_0_48.md](docs/WHATS_NEW_1_0_48.md).

---

# PocketLLM Lite v1.0.47 — Meta-style Thinking, Glass Model Picker

## Highlights

- **Thinking you can follow.** Reasoning models show a live headline for each step with the newest thoughts streaming beside a slim rail. When the answer arrives it folds into "Show thinking ›", which opens a clean Steps sheet.
- **Liquid-glass model picker.** A floating blurred card with company logos and one-tap switching.
- **Softer new-chat bloom.** The flower behind the greeting is now a gentle blurred glow.
- **Icons fixed.** Menu, new chat and suggestion icons render properly again.

---

# PocketLLM Lite v1.0.46 — Refined Chat, Settings, Profile & Unified Model Store

## Highlights

- **Open-canvas AI Chat & Silky Streaming.** Removed AI chat bubbles in favor of clean open-canvas responses, fixed live `<think>` token streaming, boosted token streaming smoothness (~50 FPS decoupled from disk saves), removed `BloomBurst`, and added a subtle frosted-blur botanical backdrop.
- **Cleaner Settings & Instant Profile Sync.** Frameless left-avatar + right-name/version header, soft grouped cards with circular arrow pills, Save disabled until edited, and instant avatar refresh on return.
- **Unified Model Store with Official Brand Logos.** Verified models and live Hugging Face Hub GGUF repositories load together in one staggered 2-column marketplace with `simple_icons` brand marks and smooth `OpenContainer` product pages.

---

# PocketLLM Lite v1.0.45 — Full UI/UX Overhaul

## Highlights

- **Voice Conversation & All Recordings.** Live gradient panel with listening/speaking color shifts, morphing orb, elapsed call timer, caption toggle, and an upcoming "All Recordings" voice-cloning home marked Coming Soon.
- **Profile Avatar Studio & Redesigned Settings.** Modular `avatar_maker` avatar customizer with backdrop palette picker and a clean grouped Settings screen with a centered profile hero.
- **Model Store Marketplace.** 2-column catalog cards with official-style company SVG logos, detail sheets, and a floating bottom library dock.
- **Refined Chat Experience.** Sleek task progress card during loading/analysis, minimal collapsible thought process header, inline Copy/Speak/Report actions, and quick Voice Mode launch from the composer.

---

# PocketLLM Lite v1.0.44 — Light & Dark Botanical Splash, Bold Display Wordmark

## Highlights

- **Refined splash screen in Light & Dark modes.** Removed the top arch and bottom box/lines, added a large bold geometric `POCKETLLM` display wordmark, slowed the stem-to-blossom bloom and wind-sway animation so every stage is clearly visible, and paired the midnight phosphor dark palette with a porcelain cyanotype/Klein-cobalt light palette that follows the active theme.

---

# PocketLLM Lite v1.0.43 — Animated Botanical Dot-Matrix Splash

## Highlights

- **Redesigned splash screen.** Full-bleed midnight cobalt and lavender aurora beams, an animated dot-matrix wildflower cluster with an opening bloom and gentle continuous sway and ASCII grid shimmer, floating pixel sparkles, an arched lens-flare star, and a centered ASCII-framed `POCKETLLM` plaque.

---

# PocketLLM Lite v1.0.42 — Sources You Can Open, Safer Tools, Vision

## Highlights

- **Source chips.** When a reply used your documents, tap a chip to read the exact passage (file, page or section). The chips show what the model was *given*; the sheet reminds you it may not have used it.
- **Downloads that survive.** Model downloads run in an Android background worker, are verified (size, SHA-256, GGUF header), and pick up again on the next launch if the app was killed.
- **Replies that survive.** A reply being written is saved as it goes and offered back if the app dies. Long chats no longer overflow the model: the oldest turns are left out of the prompt, never your latest message.
- **Safer tools.** Every tool call is checked against its schema. Optional tools (timer, alarm, maps, dialer) are off until you switch each on in Settings, Tool permissions, and each call asks first.
- **Look at a picture.** Vision models such as SmolVLM can read an image you attach.
- **Quick ask widget** for your home screen, using your phone's colours.
- **Skill packs.** Share your skills; imported ones arrive switched off.
- **Prompt-injection hardening.** Text from documents, memories and search results is fenced as data.
- **Cleaner licensing.** A GPL-3.0 dependency was removed, and a software bill of materials ships in `docs/`.

---

# PocketLLM Lite v1.0.41 — llama.cpp On-Device Engine, Verified Model Library

## Highlights

- **GGUF models now run on your phone.** PocketLLM Lite uses llama.cpp (through the `llamadart` package) for on-device inference, replacing the archived Cactus runtime as the main engine. Import any GGUF file or pick from the built-in list. Older Cactus bundles keep working.
- **A model library that does not need a server.** Nine hand-checked starter models (Qwen3 0.6B / 1.7B / 4B, Gemma 3 1B / 4B, Llama 3.2 1B / 3B, Phi-4 mini, SmolLM2 360M) with the size, SHA-256 and license pinned from the Hugging Face Hub. Downloads are rejected if any of them differ.
- **First reply flow.** Fresh install, pick a model, download, chat. The setup popup is skipped once a model is installed.
- **Animated icons.** The chat composer uses the open PulsoIcon set (ISC license) with motion that respects the system reduced-motion setting.
- **Report a response.** Long-press an assistant message and choose Report. Nothing is sent automatically.
- **Voice conversation.** Chat menu, Voice conversation: talk, hear the reply, talk again, tap to interrupt.
- **Scanned PDFs.** PDFs without selectable text are read with on-device OCR (Android, Latin script, up to 60 pages).
- **Downloads and long replies survive app switching** through a foreground notification, and a thermal guard pauses replies when the phone gets hot.
- **Shortcuts.** Long-press the app icon for New chat and Models, or add the New chat Quick Settings tile.
- **Clearer errors.** Out of memory, damaged model, missing model and network problems now say what happened and what to try.

## Install notes

- This APK is debug-signed like v1.0.13 to v1.0.40, so it installs over them. See `docs/SIGNING_INCIDENT.md`.

## What the app can do

Chat with streaming, history, branches, tags, personas, prompts and skills. Run GGUF models on-device (llama.cpp) or Cactus bundles, or connect Ollama or any OpenAI-compatible server. Chat with PDF, TXT, Markdown and CSV documents using keyword, semantic or hybrid retrieval. On-device Whisper transcription and text-to-speech. Android OCR (ML Kit Latin). Validated tool calls. Share to PocketLLM. Strict Offline Mode with a visible network audit log. Export chats to PDF, Markdown and CSV. No ads, no analytics, no tracking.

---

# PocketLLM Lite v1.0.40 — Model Loading Fixed, Share to PocketLLM

## Highlights

- **Model download and load errors fixed.** Catalog models and the Whisper bundle were rejected after download because only GGUF layouts were accepted. On-device Cactus bundles are now recognised everywhere; GGUF files are explained, with a copyable `ollama run` command for server use.
- **Share to PocketLLM.** Send text, links, PDF, TXT, MD or CSV from any app, then Summarize, Ask a question, or Save to the knowledge base. Shared files stay in a private inbox, are size-capped, never fetched automatically, and are deleted when you leave the screen.
- **First-model onboarding step**, model chip and picker, Notes screen, language picker, opt-in compatibility report, hardened embedded API server, per-hop redirect policy, and a web edition that never fakes a reply.

## Install notes

- This APK is **debug-signed**, with the same signer as v1.0.13 to v1.0.38, so it installs over those versions. It is an engineering build, not a production-signed release. See `docs/SIGNING_INCIDENT.md`.

---

# PocketLLM Lite v1.0.39 — Web Edition Without a Hosted Model

## Highlights

The Web Edition no longer depends on any hosted AI service. Chat, titles,
follow-ups, prompt enhancement and memory extraction run on the Ollama or
OpenAI-compatible model you connect. Web search runs in the browser (Wikipedia,
or Tavily with your own key) and speech-to-text runs on-device with Whisper.
The Android app is unchanged in this release; this version bump tracks the web
work. Existing web data is migrated automatically.

---

# PocketLLM Lite v1.0.38 — Guided Model Setup (previous release)

## Highlights

v1.0.38 removes the “you needed a model” dead end from document and audio
workflows. PocketLLM now explains the exact required model before work starts,
downloads it through the audited Model Store, verifies the installation, and
continues the action the user originally requested.

## Knowledge Base

- First-run setup now comes before file import.
- Keyword mode uses real BM25 and needs no embedding model.
- Semantic mode uses real local embeddings and cosine similarity.
- Hybrid mode combines BM25 and cosine scores before MMR selection.
- The two embedding entries verified in the pinned Cactus catalog are offered:
  Qwen3 0.6B Embed and Nomic2 Embed 300M.
- Missing Semantic/Hybrid prerequisites show Download now, Choose another, and
  Not now instead of a raw red error. A successful download continues to the
  document picker automatically.
- PDF, TXT, Markdown, and CSV processing reports real page/chunk work through a
  persistent task and commits the index only after the entire job succeeds.
- Document details preserve source name, page count, chunk count, mode, model,
  size, and indexing time.
- Responses use stable filename/page citations; retrieval diagnostics retain the
  actual keyword, semantic, fused, and selected scores.

## Audio Workspace

- Record or Upload audio.
- Recording supports start, pause, resume, stop, cancel, elapsed time, measured
  amplitude, 16 kHz mono WAV save, playback, rename, and replace.
- Missing Whisper Tiny opens the same guided setup with source, size, license,
  progress, retry, and cancel controls. A successful install resumes the
  selected audio transcription automatically.
- Auto Detect plus English, Spanish, Chinese, Japanese, Korean, Hindi, German,
  and French selections persist and are passed to the local Whisper prompt.
- Transcription jobs and successful whole-text results persist as durable tasks.
- Cactus 1.3 does not return verified segment timing, so PocketLLM does not
  invent timestamps, speakers, summaries, or SRT cues.

## Model Store

- One Model Store presents the live policy-gated Cactus on-device and Whisper
  catalogs, live Hugging Face GGUF search, installed models, and Browse Files.
- Search and runtime filters distinguish chat/embedding models from speech
  models. Managed models always mean files in private on-device app storage;
  Ollama host models remain separate.
- Model details show exact catalog ID, source, catalog size, quantization,
  declared capabilities, and known upstream weight licenses. Unknown license
  metadata remains explicitly unknown.
- Download tasks survive navigation and app restart. Exact byte progress is
  persisted. Cancellation retains partial data only when the server proves
  byte-range support and provides an ETag or Last-Modified validator.
- If a resumed Range request receives a full HTTP 200 response, the partial is
  discarded and restarted once rather than corrupting the archive by appending.
- ZIP extraction rejects traversal paths and symbolic links, validates every
  GGUF header, quarantines a conflicting broken folder, and atomically publishes
  a fully extracted model folder.
- Hugging Face downloads continue to validate published LFS size/SHA metadata
  and the GGUF header when those values are available.

## Open-source contributors

- PocketLLM Lite is now explicitly licensed under MIT.
- The repository includes focused bug and feature issue forms, a pull-request
  checklist, a community code of conduct, and CI for formatting, analysis, and
  tests.
- The contribution guide calls out useful first contributions in localization,
  accessibility, device evidence, documentation, tests, and model compatibility.

## Chat, providers, and privacy

- Each chat now stores both system prompt ID and content. Existing chats are
  migrated by exact content match, and reopening/restarting/switching chats
  restores the correct prompt selection used by the central generation path.
- Ollama shows checking, connected, or disconnected behavior. Reachability is
  checked before its model list is requested, with endpoint-aware retry copy.
- Settings now exposes clear Model Store, Providers & Ollama, Knowledge Base,
  Audio Workspace, Privacy & Network, and System destinations.
- Privacy & Network uses responsive endpoint labels and explicitly identifies
  its Network Audit as connection attempts, separate from Activity History.
- Strict Offline still blocks catalogs, remote providers, downloads, search,
  updates, skills, fonts, and external browser links before transport. Local
  files, recording, keyword retrieval, installed inference, and loopback remain
  available.

## Complete capability summary

- Local chat with Cactus-format model bundles through the pinned Cactus runtime, user-configured Ollama, and
  generic OpenAI-compatible providers.
- Streaming chat, persisted history, per-chat sampling/system prompts, personas,
  templates, prompt enhancement, Prompt Lab, comparison, cancellation, and
  measured runtime metrics.
- Persistent structured memory with sensitivity filtering and contradiction
  handling.
- Real local document retrieval and citations.
- Typed schema-validated calculator, system, clipboard, note, reminder, email,
  URL, and optional Tavily web-search tools with risk-based confirmation.
- Android ML Kit image OCR without fabricated confidence or fields.
- Authenticated PBKDF2/AES-256-GCM portable backups with rollback.
- Authenticated embedded OpenAI-compatible models/chat/SSE/embeddings server.
- Material 3 light/dark UI, localization resources, responsive compact layouts,
  network controls, activity/error logs, statistics, benchmarks, and verified
  checksum-gated OTA handoff.

## Upgrade notes

- Version: `1.0.38+38`.
- Existing Hive data is preserved. Chat prompt identity is an additive field;
  old prompt content remains authoritative if no exact template match exists.
- New durable task records normalize unfinished processes to Interrupted after
  restart and provide an honest retry action.
- Android now requests microphone permission only when recording is started.
- `record` 6.2 is used because Cactus Flutter 1.3 constrains the compatible
  package major version.

## Known limitations

- Production Android signing material is not stored in the repository. A build
  made without it is debug-certificate signed and cannot replace an installed
  production-signed app.
- Physical-device microphone quality, large-model performance, reminder wake
  delivery, and production-certificate upgrade preservation require hardware
  and signing evidence outside this repository.
- Android OCR is Latin-script only; iOS OCR and scanned-PDF OCR are not enabled.
- Cactus Flutter 1.3 was archived upstream and remains a maintenance risk.
- The embedded server has no trusted-host or configurable CORS allowlist.
- Cactus catalog responses do not provide complete upstream license metadata;
  shown Qwen, Nomic, and Whisper licenses come from their upstream projects.

## Release build

```bash
flutter build apk --split-per-abi --release
```

Exact artifact, checksum, signer, test, and publication truth is recorded in
`docs/V1_0_38_VERIFICATION.md`.
