# Known Limitations

Applies to PocketLLM Lite v1.0.41.

## Additions and corrections on the unreleased v1.1 branch

These supersede the matching lines below for builds from this branch.

- **Speed on a real phone is now measured for one phone**: Pixel 10 (Tensor G5, 12 GB), five models, see `docs/DEVICE_COMPATIBILITY.md`. No other phone has been measured. Llama 3.2 3B, Qwen3 4B, Phi-4 mini and Gemma 3 4B have no numbers. Two single replies ran far slower than the rest and were not explained.
- **Downloads** use an Android background worker. In an emulator test one kept going while the app was in the background, and after the app was killed the partial file survived and resumed on the next launch. That the resumed download then finished and installed was **not** confirmed, and none of this has been run on the Pixel.
- **The following are implemented and unit tested but have not been run on a physical phone**: the thermal guard, reply keep-alive service, scanned-PDF OCR, voice mode with barge-in, launcher shortcuts, Quick Settings tile, home-screen widget, Android intent tools, vision input with SmolVLM, skill packs, and the Play build without the self-updater.
- **Long chats**: when a chat is longer than the model's 2048-token window, the oldest turns are left out of what the model sees (the newest message and the system prompt are always kept). The chat still shows every message and there is no on-screen marker yet for what the model no longer sees. The window is fixed at 2048; a per-device context planner is not built.
- **Source chips** show the passages given to the model, not proof that the model used them.
- **Accessibility**: automated checks exist for shared components only; no TalkBack session has been run (`docs/ACCESSIBILITY.md`).
- **Localization**: only the chat composer and menu, chat empty state, chat history and onboarding are on the translation files; settings and all other screens are English. Non-English text is machine-drafted and unreviewed, and has not been looked at on a phone (long words may not fit some buttons).
- **Not feasible or not built**: Android Auto, Wear OS, speaker diarization, neural offline TTS, LAN sync, F-Droid (see `docs/V1_1_PLAN.md`).
- **Licences**: `syncfusion_flutter_pdf` is under the Syncfusion community licence, which has eligibility conditions that the maintainer must confirm. Google ML Kit (OCR) is proprietary.

- Local model compatibility, quality, speed, and memory use depend on the exact file, quantization, context, backend, device, and thermal state. On-device inference runs GGUF models through llama.cpp (the `llamadart` package) and older Cactus-format bundles (`config.txt` plus `.weights`) through the Cactus runtime. **Token generation has been verified on an x86_64 Android 14 emulator only** (Qwen3 0.6B Q4_K_M, about 12 tokens/s there). It has not been verified on a physical phone, so speed, heat and battery on real hardware are unmeasured. Only Qwen3 0.6B has been run; the other starter models use the same runtime and quantization but are labelled "not yet run on a test device".
- GPU acceleration is off by default. llamadart's Android Vulkan backend is experimental, and the app uses the CPU, which is also the thermally safer choice.
- Model downloads need a connection to huggingface.co (or the Cactus catalog for Cactus bundles). Downloads are verified against a pinned size and SHA-256 for the starter models, but they still stop when the app process is killed; they resume when you retry.
- The build downloads llama.cpp native archives from the llamadart release assets, so builds need network access and are not yet reproducible. This blocks F-Droid until the runtime is vendored or built from source.
- Automatic task-based model routing and hardcoded model-family profiles were removed. Model switching is manual until verified manifests and measured load results can support reliable routing.
- Image attachment is available only when the selected local manifest or configured remote provider explicitly confirms vision input. Ollama's tags response does not establish this capability, so PocketLLM fails closed there.
- Android device telemetry measures RAM, storage, ABI, CPU cores, battery, and thermal status where APIs expose them. Cross-vendor GPU/NPU evidence and several iOS measurements remain unavailable and display as unknown.
- Android OCR uses the bundled ML Kit Latin recognizer. iOS OCR, additional scripts, table reconstruction, and OCR of scanned PDF pages are not enabled.
- Text PDFs, TXT, Markdown, and CSV are supported. Encrypted, malformed, or image-only PDFs return errors; layout/table preservation is best effort.
- Keyword retrieval works without an embedding model. Semantic and hybrid retrieval require one of the verified Cactus embedding catalog entries to be installed; model compatibility and download availability still depend on the upstream catalog and device.
- Model and embedding downloads retain validated partial files and durable task records across restart, but an interrupted transfer resumes when the user retries it; the app does not keep a background network worker alive after the process is terminated. Catalog size values are approximate, and a catalog route or model can still be removed upstream.
- Audio transcription requires an installed compatible Cactus Whisper bundle. The current SDK path returns transcript text and runtime metrics but not verified segments, timestamps, diarization, summaries, or task extraction.
- Cactus Flutter 1.3 is archived upstream as of July 2026. Telemetry is disabled and the dependency is isolated behind adapters, but maintenance and future Android/iOS compatibility are risks.
- Tool reminders compile and schedule through the OS with permission and reboot receivers, but delivery varies with OEM background restrictions and was not verified on a physical device. Inexact scheduling may not fire at the exact second.
- Tool-created notes are persistent and backed up but do not yet have a dedicated note-management screen.
- The canonical tool representation is model-independent JSON with a legacy XML adapter. Dedicated Qwen/LFM prompt-template adapters are not shipped because the installed backend does not yet expose verified per-model template metadata.
- Qwen3.5, LFM2.5, Gemma 3n, SmolLM3, BGE small, and EmbeddingGemma were researched but are not bundled or compatibility-certified. Official upstream format/benchmark claims do not prove Cactus loading, phone memory fit, templates, projections, or license acceptance in PocketLLM.
- Ollama officially documents macOS, Windows, and Linux. PocketLLM accepts a user-configured HTTP endpoint, but Android/Termux Ollama builds are community/experimental and are not certified by this project.
- Strict Offline is an application-level boundary, not a device firewall. Loopback is intentionally allowed. OS components invoked after an allowed action, such as the package installer, browser, or email composer, are outside PocketLLM's transport.
- The embedded OpenAI-compatible server supports authenticated models, chat, SSE, and embeddings with in-app host/port/start controls. It does not yet implement trusted-host or configurable CORS allowlists; LAN mode therefore shows a warning.
- Legacy plaintext JSON import remains for compatibility. New `.pllm` backups use authenticated encryption and application-level rollback, but an OS/process kill during low-level file replacement cannot provide a database-wide ACID guarantee.
- No production Android signing key is configured in this checkout. A release-mode debug-signed artifact may be used for engineering verification and an explicitly labeled GitHub pre-release only; it is not a production-signed upgrade.
- Physical-phone local inference, Whisper quality, reminder delivery, Bluetooth/audio behavior, low-memory pressure, and upgrade preservation were not available for final verification.
- The Cactus native runtime (`libcactus.so`) is packaged for `arm64-v8a` only. Verified in the built release APK on 2026-10-15: the `armeabi-v7a` and `x86_64` APKs contain no Cactus library, so they cannot run on-device models (remote servers, OCR and document features are unaffected). This also means on-device inference cannot be exercised on the x86_64 Android emulator.
- Localization: translation resource files exist for six languages but cover only a few core strings; everything else is English. Non-English entries are marked as not yet reviewed in the language picker.
