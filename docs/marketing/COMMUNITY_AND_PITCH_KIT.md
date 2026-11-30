# Community, Review Pitch & Syndication Kit

Prepared 2026-11-30 for PocketLLM Lite v1.0.58 (`https://pocketllm-lite.vercel.app`).
Every draft below sticks strictly to verified facts in the repository. Paid
placements and exaggerated claims ("#1", "fastest", "100% offline" without
qualifiers, "audited", "Play Store available") are intentionally excluded.

---

## 1. Existing Listing Updates (Do Now)

### AltStack — Claim & Update Copy
- **Product Name:** PocketLLM Lite
- **Website:** `https://pocketllm-lite.vercel.app`
- **Repository:** `https://github.com/PocketLLM/pocketllm-lite`
- **Maintainer:** Prashant C (`https://github.com/Mr-Dark-debug`)
- **Latest Version:** `1.0.58` (Android 7.0+)
- **Update Summary:**
  > Updated to v1.0.58. Primary on-device inference now runs standard `.gguf`
  > models through `llama.cpp` (`llamadart`), with legacy Cactus bundles still
  > supported. Includes 10 SHA-256-pinned starter models, Hugging Face GGUF
  > search, Ollama/OpenAI endpoints, local PDF/TXT/MD/CSV RAG with citations,
  > confirmation-gated local tools, Strict Offline network controls, and zero
  > analytics SDKs. Documentation, Privacy Policy, Terms, and Pixel 10
  > benchmarks are live at `https://pocketllm-lite.vercel.app`.

### PromptQuorum — Reply & Re-Review Request
> Hi PromptQuorum team — thanks for reviewing PocketLLM Lite earlier. Since
> that review, we shipped v1.0.58 and rebuilt our project site at
> `https://pocketllm-lite.vercel.app` with full documentation, privacy/terms
> disclosures, and measured hardware benchmarks.
>
> Key changes since the older build:
> - Primary on-device runtime moved to `llama.cpp` (`llamadart`) for standard
>   `.gguf` models (with legacy Cactus support retained).
> - Added 10 SHA-256-pinned starter models + Hugging Face GGUF search + local
>   `.gguf` import.
> - Added real Pixel 10 (`Tensor G5`, CPU-only) benchmark results with outliers
>   disclosed: `https://pocketllm-lite.vercel.app/benchmarks`.
> - Added Privacy Policy, Terms, Security Model, and 5 honest app comparisons.
> - Transparent note: GitHub APKs are currently debug-signed engineering builds
>   while we prepare production signing.
>
> Would love a re-review when you have a slot. Happy to share any technical
> details.

---

## 2. Blog Syndication Template (DEV.to, Hashnode, Medium)

Publish on `https://pocketllm-lite.vercel.app/blog/...` first (already live),
then wait 2+ days before cross-posting with `canonical_url` set to the exact
Vercel blog URL.

```markdown
---
title: <Article Title>
published: true
canonical_url: https://pocketllm-lite.vercel.app/blog/<slug>
tags: android, ai, opensource, privacy
---

*Originally published on the [PocketLLM Lite engineering blog](https://pocketllm-lite.vercel.app/blog/<slug>).*
```

End every syndicated post naturally:
> If you try it on your phone, open a GitHub issue or discussion with the model
> and device you ran — real hardware reports help everyone.

All 12 canonical blog URLs:
1. `https://pocketllm-lite.vercel.app/blog/ollama-on-android-termux`
2. `https://pocketllm-lite.vercel.app/blog/airplane-mode-ai-android-2026`
3. `https://pocketllm-lite.vercel.app/blog/gguf-vs-cactus-bundles`
4. `https://pocketllm-lite.vercel.app/blog/local-rag-pdf-android`
5. `https://pocketllm-lite.vercel.app/blog/local-openai-api-android`
6. `https://pocketllm-lite.vercel.app/blog/building-flutter-on-device-llm-app`
7. `https://pocketllm-lite.vercel.app/blog/how-we-benchmark-on-real-phones`
8. `https://pocketllm-lite.vercel.app/blog/audit-network-traffic-netguard`
9. `https://pocketllm-lite.vercel.app/blog/no-analytics-policy`
10. `https://pocketllm-lite.vercel.app/blog/pixel-10-llama-cpp-benchmark`
11. `https://pocketllm-lite.vercel.app/blog/debug-signed-apks`
12. `https://pocketllm-lite.vercel.app/blog/strict-offline-is-not-airplane-mode`

---

## 3. Help-First Community & Q&A Templates (90/10 Rule)

Always answer the user's question directly first, list alternatives fairly
(PocketPal AI, MLC Chat, Termux Ollama), and disclose that you maintain
PocketLLM Lite when mentioning it.

### Stack Overflow / Android Enthusiasts ("How to run Ollama on Android offline?")
> Official Ollama installers target macOS, Windows, and Linux—there isn't an
> official Android APK from Ollama. You have two practical paths on Android:
>
> 1. **Run an on-device GGUF app directly (simplest):** Apps built on
>    `llama.cpp`—such as PocketPal AI or PocketLLM Lite (disclosure: I maintain
>    PocketLLM Lite)—load `.gguf` weights inside the app without maintaining a
>    separate Termux daemon.
> 2. **Run Ollama in Termux + connect a mobile client:** Install a community
>    Ollama build inside Termux bound to `http://127.0.0.1:11434`, pull a small
>    quantized model (0.6B–1.7B Q4), and point an Android client at loopback.
>    Keep Termux exempted from aggressive OEM battery optimization so Android
>    doesn't kill the background daemon.
>
> Step-by-step loopback setup & trade-offs:
> `https://pocketllm-lite.vercel.app/blog/ollama-on-android-termux`

### Quora / Reddit ("Best offline ChatGPT alternative for Android?")
> What works best depends on what you care about most:
>
> - **PocketPal AI:** Strong Google Play / iOS store polish and smooth GGUF
>   loading.
> - **MLC Chat:** Great if you want compiled NPU/GPU acceleration on supported
>   Snapdragon chips.
> - **PocketLLM Lite (MIT, disclosure: I'm the maintainer):** Focused on Android
>   with `llama.cpp` GGUF inference, Ollama/OpenAI client support, local
>   PDF/Markdown RAG with source chips, zero analytics SDKs (enforced by CI
>   tests), and a Strict Offline gateway. Caveat: currently distributed as
>   debug-signed GitHub APKs while production signing & Play prep are underway.
>
> Side-by-side comparison with honest trade-offs:
> `https://pocketllm-lite.vercel.app/compare/best-offline-ai-apps-android-2026`

---

## 4. Review Site Pitch (XDA / Android Police / PrivacyGuides Forum)

**Hold until R1 production signing lands** for consumer press pitches.

> **Subject:** PocketLLM Lite (MIT): Open-source Android offline AI with a testable network audit log
>
> Hi [Name],
>
> I'm Prashant, maintainer of PocketLLM Lite—an MIT-licensed Flutter app for
> Android that runs GGUF models on-device via `llama.cpp` (and connects to
> local Ollama/OpenAI servers) with local PDF/Markdown RAG and zero analytics
> SDKs.
>
> Two things that may interest your readers:
> 1. Every app-managed request passes through a single policy gateway with a
>    live session audit log and an app-level Strict Offline mode (loopback stays
>    open for local Ollama).
> 2. We publish real physical-phone CPU benchmarks (`Pixel 10`, Tensor G5)
>    including unexplained slow rounds rather than cherry-picking peak speeds.
>
> Repo: `https://github.com/PocketLLM/pocketllm-lite`
> Benchmarks & docs: `https://pocketllm-lite.vercel.app/benchmarks`
>
> Happy to share an APK or answer questions about the architecture.

---

## 5. Short YouTube Demo Scripts (Under 60s Each)

1. **Airplane Mode Chat (45s):** Show Model Setup Sheet -> Qwen3 0.6B loaded -> turn on Airplane Mode + Strict Offline -> send prompt -> show `tok/s` badge and Network Audit log (`0` external requests).
2. **Local PDF RAG (55s):** Import a public-domain PDF via Document Manager -> ask a question -> tap the source-passage chip to inspect the cited page -> mention source chips show retrieved context.
3. **Termux Ollama Loopback (60s):** Show Termux running Ollama on `127.0.0.1:11434` -> connect in PocketLLM Lite -> toggle Strict Offline ON and verify loopback still answers.
4. **Local OpenAI API Server (45s):** Start loopback server on `127.0.0.1:8080` -> copy bearer key -> run `curl /v1/models` and `/v1/chat/completions` from Termux.
5. **Voice Dictation Dune & Tools (45s):** Tap microphone -> show Dictation Dune -> trigger calculator/notes tool with `Ask first` confirmation card.

---

## 6. Post-R1 Launch Drafts (Hold Until Production Keystore Exists)

- **Indie Hackers Story Outline:** "Why I removed every analytics SDK, switched from an archived mobile inference SDK to `llama.cpp`, and published my unexplained slow benchmark rounds openly." Link `https://pocketllm-lite.vercel.app` and `https://github.com/PocketLLM/pocketllm-lite`.
- **Show HN & Product Hunt:** Use the verified drafts in `docs/marketing/LAUNCH_ASSETS.md`, updated to link `https://pocketllm-lite.vercel.app` and v1.0.58+.
