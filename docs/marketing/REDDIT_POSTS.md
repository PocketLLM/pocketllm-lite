# Reddit posts — ready to paste

Reddit is blocked inside the Claude in Chrome extension (Anthropic's safety
list), so these are posted by the owner. Written 2026-12-01 for v1.0.61.

## Before each post

1. Open the subreddit's sidebar and rules. If self-promotion is limited to a
   weekly thread or a flair, use that.
2. Post **one subreddit per day** (Reddit's spam filter flags the same link
   across many subreddits in a short time). Suggested order: r/LocalLLaMA →
   r/Ollama → r/selfhosted → r/androidapps → r/opensource → r/FlutterDev.
3. Stay for the first hour and answer comments. Don't ask for upvotes.
4. Log the link in `SUBMISSIONS_LOG.md`.

Links used below:
- Source: https://github.com/PocketLLM/pocketllm-lite
- Download: https://github.com/PocketLLM/pocketllm-lite/releases/latest
- Website: https://pocketllm-lite.vercel.app

---

## 1. r/LocalLLaMA

**Flair:** Resources (or Other)

**Title:** I built an open-source Android app that runs GGUF models on the phone with llama.cpp — some notes on taming Qwen3's thinking on a phone

**Body:**

I've been building PocketLLM Lite, a free MIT-licensed Android app that runs GGUF models on-device through llama.cpp (via llamadart), and can also talk to your own Ollama or any OpenAI-compatible server.

A few things I learned getting small models to behave on a phone, in case they help anyone:

- **Qwen3 would spend the whole reply budget thinking.** Now thinking is only enabled when the message looks like it needs reasoning (maths, code, "explain why…"), with a 512-token budget via llama.cpp's reasoning budget, plus a client-side guard that stops the reasoning and asks for the answer if the model runs over.
- **1–2B models call tools for "hello".** Instead of hoping the prompt holds them back, the app checks each message first and only offers the tools it actually asks for. Small talk gets no tools at all.
- **Sums from memory are often wrong.** For an obvious arithmetic expression the first step is forced to call the calculator (`tool_choice: required`). Qwen3 0.6B went from 67,080 to the correct 69,104 for 1234 × 56.

Measured on one phone so far (Pixel 10, CPU only, 2,048 context): 14.9–27.6 tok/s median across five small models. Other phones aren't measured yet — numbers from your device are very welcome.

Also has local document RAG, web search that works without an API key (DuckDuckGo/Wikipedia/arXiv) or with your own providers, and a Strict Offline mode. No account, no analytics.

Source: https://github.com/PocketLLM/pocketllm-lite

If you try it, tell me what model you ran – I read every comment.

---

## 2. r/Ollama

**Flair:** (if required) Project / Tools

**Title:** Open-source Android client for Ollama that also runs small GGUF models on the phone when your server isn't reachable

**Body:**

PocketLLM Lite is a free, MIT-licensed Android app that connects to your Ollama server — on the same phone in Termux (`127.0.0.1:11434`) or on your LAN — and to any OpenAI-compatible endpoint like LM Studio or vLLM.

When you're away from your server it can run a small GGUF model on the phone itself with llama.cpp, so the same chat keeps working offline.

What it does:
- Streams from Ollama with model switching per chat
- Local document Q&A (PDF/TXT/MD/CSV) without uploading anything
- Tools that always ask before they run (calendar, reminders, notes, timers)
- Web search with no key, or with your own Tavily/Brave/Exa/SearXNG
- Strict Offline: blocks every non-loopback request, so Termux Ollama still works

Termux setup guide: https://pocketllm-lite.vercel.app/blog/ollama-on-android-termux

Source: https://github.com/PocketLLM/pocketllm-lite

If you try it, tell me what model you ran – I read every comment.

---

## 3. r/selfhosted

**Flair:** (check sidebar — often "Product Announcement" or "Release")

**Title:** PocketLLM Lite — open-source Android client for your self-hosted Ollama and SearXNG, with an offline fallback

**Body:**

For anyone running Ollama or SearXNG at home: I made a free, MIT-licensed Android app that uses them as backends.

- **Ollama / OpenAI-compatible servers** on your LAN or VPN (LM Studio, vLLM, llama-server)
- **Your own SearXNG** as the web search backend (JSON output needs to be on), with DuckDuckGo/Wikipedia as a fallback if your instance is down
- **MCP search servers** over Streamable HTTP
- Runs a small GGUF model on the phone with llama.cpp when you're off your network
- Network audit log of every request the app makes, and a Strict Offline switch

No account, no telemetry, no cloud service of my own in the middle. Releases are signed with a published certificate and come with SHA-256 checksums.

Source: https://github.com/PocketLLM/pocketllm-lite

If you try it, tell me what model you ran – I read every comment.

---

## 4. r/androidapps

**Title (they usually require the [Dev] tag):** [Dev] PocketLLM Lite — free, open-source AI chat that runs on your phone, no account

**Body:**

Hi all, I'm the developer. PocketLLM Lite is a free AI chat app for Android that can run small AI models directly on your phone, so it works in airplane mode.

- Download a model inside the app (Qwen3, Gemma 3 and others, a few hundred MB)
- Chat offline; your chats stay on the phone
- Ask questions about your own PDFs without uploading them
- Optional: connect to your own Ollama or OpenAI-compatible server for bigger models
- Web search, timers, reminders and calendar tools — each one asks before it runs
- No account, no ads, no analytics; open source (MIT)

It's on GitHub Releases for now (no Play Store yet). Download: https://github.com/PocketLLM/pocketllm-lite/releases/latest — use the arm64-v8a APK on most phones.

Honest limits: speed depends a lot on the phone; I've only benchmarked a Pixel 10 so far.

If you try it, tell me what model you ran – I read every comment.

---

## 5. r/opensource

**Flair:** Promotional

**Title:** PocketLLM Lite: an MIT-licensed Android app for private, on-device AI chat

**Body:**

I've been working on PocketLLM Lite, a Flutter app (MIT) that runs language models on Android phones with llama.cpp, and can also connect to self-hosted Ollama or OpenAI-compatible servers.

Things that might interest open-source folks:
- No analytics, ad or crash-reporting SDKs; a CI test fails the build if one is added
- Every network request goes through one policy gateway with an on-device audit log
- Release APKs are signed with a published certificate, with SHA-256 checksums
- Web search adapters for 16 providers plus MCP servers, with automatic fallback

Contributions welcome — especially device benchmarks and translations (English, Spanish, Hindi, Japanese, Korean and Chinese so far).

Source: https://github.com/PocketLLM/pocketllm-lite

If you try it, tell me what model you ran – I read every comment.

---

## 6. r/FlutterDev

**Flair:** Article (or Discussion)

**Title:** Running LLMs on-device in a Flutter app: what worked (llamadart, thinking budgets, tool gating, streaming without jank)

**Body:**

I've been building PocketLLM Lite, an open-source Flutter app that runs GGUF models on Android through llama.cpp (the `llamadart` package). Some Flutter-specific lessons:

- **Streaming UI:** re-rendering Markdown on every token at 50 fps starved the model of CPU on a phone. Throttling UI updates to ~15/s looked just as smooth and freed CPU for inference.
- **Auto-scroll:** a "stick to bottom" flag driven by `ScrollNotification`s (only user drags turn it off) is much better than "scroll if within N px", which breaks as soon as one chunk adds a big code block.
- **Background animations:** a decorative `Ticker` kept running behind chats. Freezing it during conversations and capping it at 30 fps made a measurable difference.
- **llamadart:** `enableThinking`, `GenerationParams.thinkingBudget` and `toolChoice: ToolChoice.required` are worth knowing about for reasoning and tool-calling models.

Source (MIT): https://github.com/PocketLLM/pocketllm-lite

If you try it, tell me what model you ran – I read every comment.

---

## Not recommended

- **r/privacy:** bans self-promotion; answer relevant questions in comments instead.
- **r/fossdroid / r/degoogle:** expect F-Droid availability; wait until the app is on F-Droid or IzzyOnDroid.
