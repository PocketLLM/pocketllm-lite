# Research Prompt: "What does PocketLLM Lite need to become a complete, polished app?"

Copy everything below the line into Qwen Max (or any agent with live web search/browsing). It is self-contained: the agent does not need repository access.

Tip: if the agent has a hard output limit, run it once per Part (A to H) and ask it to continue. Keep the "Rules of evidence" section in every run.

---

## ROLE

You are a senior mobile product researcher and on-device-AI engineer. Today is late November 2026. You have live web access. Your job is to produce an evidence-backed, prioritized plan for what a small open-source Android app called **PocketLLM Lite** must add, fix, and improve to become a complete, polished, trustworthy, "works super nicely" local-AI app.

Do real research. Open and read primary sources (official docs, GitHub repos, release notes, changelogs, app store listings, issue trackers, Reddit/HN threads, benchmark posts). Do not answer from memory when a fact can be looked up, and treat anything you cannot find a source for as unknown.

## 1. THE PRODUCT (what exists today, v1.0.40)

PocketLLM Lite is a **local-first AI chat app, Flutter (Dart), Android first** (iOS, web, desktop folders exist but Android is the real target). MIT licensed, open source, no ads, no analytics, no tracking SDKs, with a regression test that fails the build if any appear.

**Core promise:** your models, your documents, your device. Network use is explicit and auditable.

**What it already has:**
- **Chat:** streaming chat, persistent history, branches, tags, personas (emoji avatar cards with temperature tags), saved prompts, "skills", per-chat system prompts, Markdown rendering with syntax highlighting, PDF export of chats.
- **Inference backends:** (1) **on-device** through the **Cactus** runtime (`cactus` Flutter package 1.3, which is archived upstream as of July 2026, a known risk); only Cactus-format bundles load on-device, not GGUF. (2) **Ollama** on the user's own machine. (3) **Any OpenAI-compatible endpoint**. It also ships an embedded OpenAI-compatible API server.
- **Model Store:** in-app Cactus catalog, Hugging Face GGUF search (for server use, with a copyable `ollama run` command), gated-repo token support, resumable verified downloads (size/SHA/header checks, ZIP traversal protection), local folder import, device-aware model recommendations (RAM, storage, ABI, CPU cores, battery, thermal).
- **Knowledge base / RAG:** import PDF, TXT, Markdown, CSV. Keyword (BM25), semantic (local embeddings), and hybrid retrieval with MMR, plus filename/page citations. Embedding models offered: Qwen3 0.6B Embed, Nomic2 Embed 300M.
- **Voice:** on-device Whisper transcription (Whisper Tiny via Cactus), audio recording (16 kHz mono WAV), playback, text-to-speech, speech-to-text. No verified timestamps, speaker diarization, or summaries yet.
- **Vision/OCR:** Android on-device OCR (ML Kit Latin). Image input only if the selected model confirms vision support.
- **Tools / agentic:** validated tool calls: safe math, system info, clipboard, notes, reminders, email draft, browser open, web search (Wikipedia/Tavily). Tool-call loop capped at 5 recursions. Tool cards show call/response in monospace blocks.
- **Privacy/security:** one network policy gateway with visible audit log, a *Strict Offline Mode*, secure storage, encrypted backups, hardened embedded API server, per-hop redirect policy.
- **Share to PocketLLM:** receive text, links, PDF, TXT, MD, CSV from other apps; then Summarize / Ask / Save to knowledge base.
- **Other:** Material 3 UI (seed `#6750A4`), dynamic color, onboarding with first-model step, error log screen, notes screen, localization infrastructure for 6 languages (en, es, zh, ja, ko, hi), a web edition that talks only to the user's own Ollama/OpenAI-compatible server, and an in-app update service.

**Known gaps and honest limitations (from the project's own docs):**
- On-device token generation has **not been verified on a physical phone** (only up to model load on an emulator).
- Release APK is **debug-signed** (signing incident); no production-signed release or store listing yet.
- GGUF cannot run on-device (only Cactus bundles). Model quality/speed/memory vary heavily by device; no measured device compatibility matrix yet.
- No automatic model routing. Model switching is manual.
- Scanned (image-only) PDFs are not OCR'd; OCR is Latin only; no iOS OCR; no table reconstruction.
- Whisper path returns plain text only (no timestamps, no diarization, no SRT).
- Downloads resume only when the user retries; no background download worker that survives process death.
- Localization: ARB files exist for 6 languages but cover few strings; most UI is not yet wired to them.
- Cactus 1.3 is archived, so backend maintenance and future Android compatibility is the biggest technical risk.
- Hive-based storage; web edition has limited features.

**Direct competitors / peers to benchmark against (verify each is still current, add any I missed):** PocketPal AI, MLC Chat (MLC LLM), Layla, ChatterUI, SmolChat (Android), Google AI Edge Gallery, Ollama-based clients (Enchanted, Open WebUI, Chatbox, Reins), LM Studio and Jan (desktop references), llama.cpp-based Android apps, ExecuTorch / LiteRT-LM based apps, Apple on-device apps (for iOS reference), and any new 2026 entrants.

## 2. WHAT I WANT YOU TO RESEARCH

Work through Parts A to H. For every part, return findings in the output format in section 4.

### Part A: On-device inference engine landscape (highest priority)
1. What are the best options in late 2026 to run LLMs on Android: **llama.cpp (and its Android/JNI/Flutter bindings), MLC LLM, MediaPipe LLM Inference / Google AI Edge / LiteRT-LM, ExecuTorch, ONNX Runtime GenAI, MNN-LLM, Cactus, Qualcomm AI Engine/Genie/QNN, MediaTek NeuroPilot, Samsung/Exynos**, and anything new? Compare: supported model formats, GPU/NPU acceleration, tokens/sec on mid-range and flagship phones, RAM use, multimodal support, license, maintenance activity (last release, open issues, bus factor), and Flutter integration (plugins, FFI, platform channels).
2. Given that **Cactus Flutter is archived**, what is the best migration or dual-backend strategy? Is there a maintained fork or successor? Is a llama.cpp (GGUF) backend via FFI the pragmatic path, and which Flutter packages or reference apps already do this well (e.g. `llama_cpp_dart`, `fllama`, `flutter_llama`, `llamadart`, or newer)? Give a recommendation with risks.
3. Which small models are actually best on phones right now (≤4B params, including Qwen3, Gemma 3/3n and newer Gemma, Llama 3.2/newer, Phi-4 mini/newer, SmolLM3, LFM2, Granite, DeepSeek distills, and any 2026 releases)? Provide a tiered shortlist by device RAM class (4 GB, 6 GB, 8 GB, 12 GB+), quantization recommendation, expected speed, license, and multilingual quality (Hindi, Spanish, Chinese, Japanese, Korean matter to us).
4. Best practices for mobile inference UX: KV-cache reuse, prompt caching, speculative decoding, context-length vs RAM tradeoffs, thermal throttling mitigation, background/foreground service handling, battery impact, and how top apps surface speed/thermal info to users.
5. Vision/multimodal on-device: which VLMs (SmolVLM, Gemma 3n/Gemma vision, Qwen-VL small variants, Moondream, etc.) run acceptably on phones, and how do competitors expose image chat?

### Part B: Competitive feature gap analysis
For each competitor, build a feature matrix against PocketLLM Lite. Cover at minimum: model sources, on-device engines, GPU/NPU use, model management, chat UX (branching, editing, regenerate, folders/search), RAG/knowledge base, voice (STT/TTS, hands-free/voice mode), vision, tools/agents/MCP, web search, memory/personalization, prompt/persona libraries, import/export/backup, widgets/shortcuts/quick-settings tile/assistant integration, share-sheet, on-screen/overlay assistant, offline guarantees, privacy claims, pricing/monetization, app-store rating and review themes, release cadence, and community size.
Then produce: **(a) features that most competitors have and we lack (table stakes), (b) features only the best have (differentiators), (c) things we already do better, (d) things nobody does well that we could own.**

### Part C: What users actually complain about and ask for
Mine real user voice: Google Play and App Store reviews, GitHub issues/discussions of the competitors above, r/LocalLLaMA, r/LocalLLM, r/androidapps, r/selfhosted, Hacker News, X/Twitter, Product Hunt, and YouTube comments. Extract the **top 25 recurring pain points and wishes** in on-device chat apps (crashes/OOM, slow first token, model compatibility confusion, battery drain, heat, storage use, can't import models, poor RAG quality, no background generation, UI clutter, missing voice mode, etc.). Give counts or rough frequency and link at least 2 sources per pain point. Distinguish "users of local LLM apps" from "casual users".

### Part D: Product capabilities that make a local AI app feel "complete" in 2026
Research what a best-in-class app of this type now ships, and rate how essential each is (must / should / nice) with evidence:
- **Voice mode** (hands-free conversation, VAD, barge-in/interrupt, streaming TTS, on-device neural TTS like Kokoro/Piper/Sherpa-ONNX, offline STT options beyond Whisper-tiny such as Moonshine, Parakeet, Vosk, sherpa-onnx).
- **Agentic tools and MCP:** local/remote MCP client support on mobile, Android intents/app functions, Android "AppFunctions"/Gemini-style app actions, safe tool permissioning, structured output/JSON-schema constrained decoding, function-calling reliability on small models.
- **Memory and personalization:** long-term memory design that works on small models, on-device summarization, user profile, privacy controls.
- **RAG quality:** chunking strategies, reranking, small embedding models (EmbeddingGemma, Qwen3-Embedding, bge/e5/gte small, Nomic), on-device vector index options (sqlite-vec, ObjectBox, FAISS-lite, HNSW), OCR for scanned PDFs (ML Kit, PaddleOCR, Tesseract, on-device VLM OCR), table extraction, more file types (DOCX, PPTX, EPUB, HTML, images), folder watching, citations UX, eval methods.
- **Android system integration:** home-screen widget, Quick Settings tile, share target (done), text-selection "Process text" action, default assistant/voice-assistant role, notification-bar quick reply, App Shortcuts, floating bubble, Wear OS, Android Auto, Tasker/automation intents.
- **Background work and reliability:** WorkManager/foreground-service downloads that survive process death, resumable downloads, generation continuing when the app is backgrounded, crash/OOM recovery.
- **Sync/backup/export:** encrypted backup, import/export formats, optional peer-to-peer or LAN sync between phone and desktop, Markdown/JSON/PDF export, compatibility with ChatGPT/Claude/Ollama export formats.
- **Reasoning/"thinking" models:** how to render reasoning traces, collapse/expand, token budgets, toggles.
- **Prompt/skills ecosystem:** shareable persona/skill packs, community catalog, import from URL/QR, safety review for shared packs.
- **Accessibility:** TalkBack, font scaling, contrast, reduced motion, switch access, RTL, screen-reader labels for tool cards and streaming text.
- **Onboarding that gets a non-technical user to a first working reply in under 2 minutes** (what do the best apps do; what are the drop-off points).
- **Offline-first guarantees and trust UX:** verifiable offline mode, network audit log (we have it), model provenance/license display, safety/jailbreak/NSFW policy basics, content-safety filters for on-device models.

### Part E: Quality, performance and engineering practices for a Flutter + native-inference app
- Flutter performance for long streaming chats (list virtualization, markdown rendering cost, isolate usage, frame-time budgets).
- Storage layer: is **Hive CE** the right long-term choice for chats/embeddings at scale vs **Drift/SQLite, Isar fork, ObjectBox**, `sqlite-vec`? Migration strategy and data-loss safety.
- Testing: golden tests, integration tests on real devices, device farms (Firebase Test Lab, BrowserStack, Samsung Remote Test Lab) for inference benchmarking, crash reporting that respects a no-telemetry stance (local crash log + opt-in share).
- Benchmarking: how top projects publish reproducible device compatibility matrices (tokens/sec, TTFT, peak RAM, thermal) and let users contribute results opt-in without a server.
- Security: threat model for local LLM apps (prompt injection via documents/web search/shared files, malicious model files, exported API server exposure, supply-chain of model downloads, secret storage), plus OWASP MASVS / OWASP LLM Top 10 mapping.
- CI/CD for Android: reproducible builds, production signing and Play App Signing, F-Droid reproducibility requirements, SBOM, dependency license audit (note syncfusion_flutter_pdf licensing: check whether its community license is compatible with an MIT open-source project and what the alternatives are).

### Part F: Distribution, store readiness and compliance
- **Google Play policy for on-device/generative AI apps in 2026:** AI-generated content policy, user reporting requirement, Data Safety form, target SDK requirements, permissions justification (microphone, notifications, exact alarms, storage, foreground services), large model download rules, "Play Asset Delivery" vs in-app download.
- **F-Droid, IzzyOnDroid, GitHub Releases, Obtainium, Amazon Appstore, Samsung Galaxy Store:** requirements for each, what is blocked by our current dependencies (e.g. non-free libs, Google ML Kit, analytics), and the realistic fastest path to a **production-signed, store-listed v1.1**.
- **EU/UK/US regulatory notes** that matter for a small open-source AI chat app (EU AI Act transparency obligations, GDPR for local-only data, children's safety, age rating, model license obligations such as Llama/Gemma/Qwen licenses and attribution requirements).
- ASO and listing assets: what screenshots, short description, keywords, and demo videos top apps in "offline AI / local LLM" use. Keywords with search volume.
- iOS: is an iOS release realistic (Core ML, MLX Swift, llama.cpp Metal, Apple Foundation Models framework), and what would it require.

### Part G: UI/UX and design
- Teardown of the UI of the top 6 competitor apps and of best-in-class general AI chat apps (ChatGPT, Claude, Gemini, Perplexity, Le Chat). Identify patterns worth adopting for a **Material 3 Expressive** Android app: composer design, model switcher, attachments menu, message actions, empty states, streaming indicators, scroll behavior, search across chats, folders/projects, canvas/artifacts, code blocks with copy/run, citations chips, tool-call cards, settings structure.
- Latest **Material 3 Expressive** guidance for Android/Flutter (what is stable in Flutter now, motion specs, shape morphing, new components) and how to adopt it without breaking our rule of "no hardcoded colors, theme tokens only".
- Tablet/foldable/large-screen layouts, landscape, keyboard/mouse support, Chromebook/Windows (Windows Subsystem for Android is gone; consider native Flutter desktop).
- Microcopy and error messaging for "model too big", "out of memory", "download failed", "unsupported format"; how competitors turn failures into guided recovery.

### Part H: Growth and sustainability (short, practical)
- What channels actually produced installs and stars for comparable open-source local-AI apps (Show HN, r/LocalLLaMA posts, YouTube reviews, awesome-lists, Product Hunt, Hugging Face spaces/blogs). Cite examples with numbers.
- Community and contribution levers: good-first-issues, translation platform (Weblate/Crowdin for open-source), device-test volunteers, model-compatibility reports.
- Sustainable funding options that do not compromise the "no ads/no tracking" promise (GitHub Sponsors, Open Collective, one-time "supporter" unlock, grants such as NLnet, Mozilla, Sovereign Tech, Google/Meta/Qualcomm ecosystem programs).

## 3. RULES OF EVIDENCE (very important)

1. **Cite everything.** Each factual claim gets a source URL and the date you accessed it or the date of the source. Prefer primary sources (repo README/releases, official docs, store listings) over blog summaries.
2. **Label confidence:** `Verified` (primary source read), `Reported` (secondary source), `Inferred` (your reasoning), `Unknown`.
3. **Never invent** model names, version numbers, benchmark figures, package names, API names, store policies, or statistics. If you cannot find it, write "not found". An invented fact is worse than a gap.
4. **Check freshness.** Anything older than ~9 months must be re-checked for staleness (apps change fast). Say when a competitor is abandoned or archived.
5. **Benchmarks:** report device, SoC, RAM, model, quantization, backend, context size, and date. Do not average across different setups. Flag marketing numbers vs independent measurements.
6. **Licenses matter.** For every library or model you recommend, state the license and whether it is compatible with a permissively licensed (MIT) open-source app distributed on Google Play/F-Droid.
7. **Separate facts from opinion.** Put your recommendations in clearly marked sections.
8. **Respect the product's non-negotiables:** local-first, no ads, no analytics, no tracking SDKs, user-controlled network use, honest capability claims (the app deliberately never fakes AI output or timestamps). Reject or flag any recommendation that violates these, and say so.
9. If sources conflict, show both and say which you trust and why.
10. Do not copy long passages from sources. Summarize and link.

## 4. OUTPUT FORMAT

Return a single structured report in Markdown with these sections, in this order:

1. **Executive summary** (max 15 lines): the 10 most important things PocketLLM Lite should do, in priority order, each with one-line justification.
2. **Key risks** (max 8): what could sink the project (e.g. archived backend, store rejection, trust, device fragmentation) with mitigation.
3. **Findings per Part A to H**, each containing: a short narrative, a comparison table where useful, and a list of sourced facts with confidence labels.
4. **Competitor feature matrix** (table): rows = features, columns = PocketLLM Lite + top competitors, cells = yes / partial / no / unknown, with a source column or footnotes.
5. **Top 25 user pain points** (table): pain point, frequency estimate, example quotes (short, under 15 words each, attributed), source links, and whether PocketLLM Lite already addresses it.
6. **Prioritized roadmap**: a table of **at least 40 items**, each with: ID, title, description, user value (1-5), effort (S/M/L/XL with rough engineer-days), risk (privacy/maintenance/technical), dependencies, whether it fits the "local-first, no tracking" rule, and a recommended release (v1.1, v1.2, v1.3, later). Group into **Now (next 30 days)**, **Next (30-90 days)**, **Later (90+ days)**, and **Won't do (and why)**.
7. **Recommended v1.1 release scope:** the smallest set of changes that would make the app genuinely "complete and polished" for a first public store release, with an acceptance checklist.
8. **Backend decision memo** (1 page): recommended inference strategy after Cactus, with a decision matrix and a spike plan (what to prototype first, how to measure, pass/fail thresholds).
9. **Recommended small-model shortlist** (table by RAM tier) with sources and licenses.
10. **Store-readiness checklist** for Google Play and F-Droid with the exact blockers for this app.
11. **Open questions** that need a human or a physical device to answer, and a proposed test plan for real hardware (suggested device list covering low, mid, and flagship Snapdragon, Tensor, Dimensity, Exynos).
12. **Source list:** every URL used, grouped by Part, with access dates.

## 5. WORKING METHOD

1. Start with a plan: list the searches you will run per Part. Then execute them. Do at least 8 distinct searches or page reads per Part, and read primary pages, not just snippets.
2. After each Part, write a 3-line self-check: what is well supported, what is thin, what you could not verify.
3. At the end, run a **consistency pass**: look for contradictions between Parts and remove any claim that lacks a source.
4. If you run out of space, stop at a clean boundary, say which Parts remain, and wait for "continue".
5. Keep the tone practical and direct. This is for a solo/small-team maintainer who will turn your roadmap into tickets, so make every item actionable and specific, not generic advice like "improve performance".

Begin now with your plan, then Part A.
