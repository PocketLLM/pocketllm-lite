/**
 * The single route registry.
 *
 * Page metadata, the sitemap and llms.txt all read from here so a new page
 * cannot be added to the site but forgotten by crawlers. Only real, shipped
 * pages belong in this list: no placeholder routes, no "coming soon".
 */

export type SitePage = {
  path: string;
  title: string;
  description: string;
  /** Short label above the headline and on the social card. */
  kicker: string;
  group:
    | 'Product'
    | 'Documentation'
    | 'Evidence'
    | 'Compare'
    | 'Use cases'
    | 'Blog'
    | 'Legal';
  priority: number;
  changeFrequency: 'daily' | 'weekly' | 'monthly' | 'yearly';
  /** Content edit date, not the build date. */
  lastModified: string;
  type?: 'website' | 'article';
  publishedTime?: string;
  modifiedTime?: string;
  keywords?: string[];
};

export const SITE_PAGES: SitePage[] = [
  {
    path: '/',
    title: 'Blorple: Private, offline AI workspace for Android',
    description:
      'Blorple is a free, open-source offline AI app for Android. Run GGUF (llama.cpp) and LiteRT-LM models on-device, chat with local PDFs, translate 59 languages, generate images, run tools & MCP servers, or connect Ollama, with no account and no analytics of its own.',
    kicker: 'Blorple',
    group: 'Product',
    priority: 1,
    changeFrequency: 'weekly',
    lastModified: '2026-12-02',
    keywords: [
      'Blorple',
      'offline AI Android',
      'local LLM Android',
      'private AI app Android',
      'PocketPal alternative',
      'GGUF Android',
      'LiteRT-LM Android',
      'llama.cpp Android',
      'local RAG PDF Android',
    ],
  },
  {
    path: '/features',
    title: 'Features for a private AI workspace',
    description:
      'Dual GGUF and LiteRT-LM runtimes, hybrid PDF RAG with citations, 59-language offline translator, Stable Diffusion Image Studio, Whisper voice & neural TTS, 20+ tools, MCP servers, local OpenAI API with /ui web chat, and Strict Offline control.',
    kicker: 'Features',
    group: 'Product',
    priority: 0.9,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
  },
  {
    path: '/code',
    title: 'Blorple Code: Local Termux & Android Linux terminal agents',
    description:
      'Connect Termux or Android’s built-in Linux Terminal (AVF) over a 127.0.0.1 loopback bridge. Run multi-terminal workflows, five-mode permissions, live background tasks and local coding agents with zero bundled binaries.',
    kicker: 'Code Mode',
    group: 'Product',
    priority: 0.92,
    changeFrequency: 'weekly',
    lastModified: '2026-12-02',
    keywords: [
      'Termux AI agent Android',
      'Android Linux Terminal AI',
      'Blorple Code',
      'local AI coding Android',
      'AVF Debian VM AI',
    ],
  },
  {
    path: '/download',
    title: 'Download for Android',
    description:
      'Download production-signed Blorple APKs for arm64-v8a, x86_64 and armeabi-v7a. Free, MIT licensed, SHA-256 verified, and ready to run offline with no account.',
    kicker: 'Download',
    group: 'Product',
    priority: 0.95,
    changeFrequency: 'weekly',
    lastModified: '2026-12-02',
    keywords: ['Blorple APK', 'offline AI APK', 'local LLM APK', 'GGUF Android APK'],
  },
  {
    path: '/beta',
    title: 'Join the Blorple beta',
    description:
      'Test new Blorple builds on Google Play before they ship. Leave your Google account email and get the tester invite.',
    kicker: 'Beta',
    group: 'Product',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    keywords: ['Blorple beta', 'Blorple Google Play', 'Android AI app beta tester'],
  },
  {
    path: '/changelog',
    title: 'Changelog',
    description:
      'Every published Blorple release with its own notes, assets, sizes and checksums, straight from the GitHub releases.',
    kicker: 'Changelog',
    group: 'Product',
    priority: 0.6,
    changeFrequency: 'weekly',
    lastModified: '2026-11-30',
  },
  {
    path: '/docs',
    title: 'Documentation',
    description:
      'How Blorple works: install builds, choose a model, connect Ollama, search documents, use voice, set the network boundary and restore a backup.',
    kicker: 'Documentation',
    group: 'Documentation',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/docs/quickstart',
    title: 'Quickstart: install and run your first model',
    description:
      'A complete first install: pick the right ABI, verify the APK, choose a model that fits your RAM, load it and prove the chat works in airplane mode.',
    kicker: 'Quickstart',
    group: 'Documentation',
    priority: 0.75,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/benchmarks',
    title: 'Benchmarks: llama.cpp on a Pixel 10',
    description:
      'Measured generation speed for five GGUF models on a Pixel 10, with the method, the two unexplained slow rounds and everything the benchmark does not cover.',
    kicker: 'Benchmarks',
    group: 'Evidence',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    keywords: [
      'Android LLM benchmark',
      'llama.cpp tokens per second',
      'Pixel 10 local AI',
    ],
  },
  {
    path: '/faq',
    title: 'Frequently asked questions',
    description:
      'Straight answers about offline operation, supported phones, models, release signing, updates, privacy, voice, documents and the local API server.',
    kicker: 'FAQ',
    group: 'Evidence',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/security',
    title: 'Security and privacy model',
    description:
      'What Blorple stores, what Strict Offline blocks, how downloads and backups are verified, and which security claims the project does not make.',
    kicker: 'Security',
    group: 'Evidence',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    keywords: ['private AI security', 'offline AI privacy', 'Strict Offline'],
  },
  {
    path: '/compare',
    title: 'Compare local AI apps for Android',
    description:
      'Compare Blorple against PocketPal AI, Pocket LLM, MLC LLM and Ollama across runtimes, hybrid PDF RAG, tools & MCP, Image Studio, offline translation, local API servers and privacy controls.',
    kicker: 'Compare',
    group: 'Compare',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
  },
  {
    path: '/compare/blorple-vs-pocketpal-ai',
    title: 'Blorple vs PocketPal AI',
    description:
      'Compare Blorple and PocketPal AI: dual GGUF + LiteRT-LM runtimes, hybrid PDF RAG with citations, 20+ Android tools & MCP servers, Image Studio, 59-language translator, free local OpenAI API + /ui chat, Strict Offline boundary and zero paid tier.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.75,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    keywords: ['PocketPal AI alternative', 'Blorple vs PocketPal', 'offline AI Android'],
  },
  {
    path: '/compare/blorple-vs-mlc-llm',
    title: 'Blorple vs MLC LLM',
    description:
      'MLC LLM is a compiler and runtime SDK for target-compiled models. Blorple is an install-and-run Android AI workspace with GGUF, LiteRT-LM, hybrid RAG, voice, Image Studio, tools and MCP servers.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
  },
  {
    path: '/compare/blorple-vs-pocket-llm',
    title: 'Blorple vs Pocket LLM',
    description:
      'Compare Blorple and Pocket LLM: both are MIT Android apps, but Blorple includes GGUF + LiteRT-LM, hybrid RAG citations, Image Studio, 59-language offline translator, MCP tool servers, /ui browser chat, Strict Offline and AES-256-GCM backups free with no €2.99 Pro tier.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.75,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    keywords: ['Pocket LLM alternative', 'Blorple vs Pocket LLM', 'free LiteRT GGUF Android'],
  },
  {
    path: '/compare/blorple-vs-ollama',
    title: 'Blorple vs Ollama',
    description:
      'Ollama runs models on desktops and servers. Blorple runs GGUF and LiteRT-LM models natively on Android, connects directly to Ollama over loopback or LAN, and serves its own OpenAI API + /ui chat.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.75,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    keywords: ['Ollama Android client', 'Blorple vs Ollama', 'local AI Android'],
  },
  {
    path: '/compare/best-offline-ai-apps-android-2026',
    title: 'Best offline AI apps for Android in 2026',
    description:
      'Side-by-side guide to the best offline and local AI apps for Android in 2026: Blorple, PocketPal AI, Pocket LLM, MLC Chat and Ollama across runtimes, RAG, voice, tools, API servers and privacy controls.',
    kicker: 'Roundup',
    group: 'Compare',
    priority: 0.85,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    keywords: [
      'best offline AI app Android 2026',
      'best local LLM app Android',
      'private AI Android no account',
      'PocketPal alternative Android',
    ],
  },
  {
    path: '/compare/pocketpal-ai-alternatives',
    title: 'PocketPal AI alternatives for Android in 2026',
    description:
      'Compare seven PocketPal AI alternatives for Android: Blorple, Google AI Edge Gallery, AnythingLLM Mobile, ChatterUI, SmolChat, Layla and MLC Chat by runtime, features, license and price.',
    kicker: 'Roundup',
    group: 'Compare',
    priority: 0.85,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    keywords: [
      'pocketpal ai alternative',
      'pocketpal ai alternatives android',
      'apps like pocketpal ai',
      'offline llm app android',
    ],
  },
  {
    path: '/compare/blorple-vs-google-ai-edge-gallery',
    title: 'Blorple vs Google AI Edge Gallery',
    description:
      'Compare Blorple and Google AI Edge Gallery on Android: LiteRT-LM plus GGUF support, offline PDF RAG, 59-language translator, Ollama and OpenAI-compatible APIs, and Termux Code mode vs Google’s official LiteRT showcase.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    keywords: [
      'google ai edge gallery alternative',
      'blorple vs google ai edge gallery',
      'litert-lm android app',
      'google ai edge gallery gguf',
    ],
  },
  {
    path: '/compare/termux-ai-coding-agents-android',
    title: 'AI coding agents in Termux on Android',
    description:
      'Compare Blorple Code mode against Claude Code, Codex CLI, Gemini CLI, Aider and OpenCode in Termux on Android across setup friction, model choice, price, approvals and offline use.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.85,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    keywords: [
      'termux ai coding agent',
      'claude code termux',
      'codex cli termux android',
      'gemini cli termux android',
      'aider termux android',
      'opencode termux android',
    ],
  },
  {
    path: '/compare/blorple-vs-layla-ai',
    title: 'Blorple vs Layla',
    description:
      'Compare Blorple and Layla on Android: a free MIT open-source workspace with GGUF, LiteRT-LM, PDF RAG, voice, translator and Termux Code mode vs a paid closed-source companion app.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    keywords: [
      'layla ai free alternative',
      'layla ai alternative free',
      'blorple vs layla',
      'free alternative to layla ai',
    ],
  },
  {
    path: '/use-cases',
    title: 'Use cases: travel, journalists, and Ollama on Android',
    description:
      'Practical guides for running Blorple offline while travelling, handling sensitive notes, or connecting an Android phone to Ollama.',
    kicker: 'Use cases',
    group: 'Use cases',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/use-cases/offline-ai-for-travel',
    title: 'Offline AI for travel',
    description:
      'A phone that still answers on a plane, a train or a foreign SIM: what Blorple can do offline, what needs a connection, and how to prepare before you leave.',
    kicker: 'Use case',
    group: 'Use cases',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/use-cases/private-ai-for-journalists',
    title: 'Private AI for journalists',
    description:
      'What stays on the device, what leaves it, and where the boundary ends. A practical, non-heroic look at using Blorple for sensitive work.',
    kicker: 'Use case',
    group: 'Use cases',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/use-cases/ollama-android-client',
    title: 'Ollama on Android: a practical client guide',
    description:
      'Use Blorple as the Android client for Ollama on a laptop, server or the same phone. Three setups, exact endpoints and the security trade-offs.',
    kicker: 'Use case',
    group: 'Use cases',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    keywords: ['Ollama Android', 'Ollama client Android', 'Ollama phone'],
  },
  {
    path: '/blog',
    title: 'Blorple blog: guides and engineering notes',
    description:
      'Practical guides, benchmarks, and engineering notes on running GGUF, LiteRT-LM, local PDF RAG, Whisper, LM Studio, and Ollama on Android.',
    kicker: 'Blog',
    group: 'Blog',
    priority: 0.75,
    changeFrequency: 'weekly',
    lastModified: '2026-12-02',
  },
  {
    path: '/blog/run-gguf-models-on-android',
    title: 'How to run GGUF models on Android',
    description:
      'Download a Q4_K_M GGUF model from Hugging Face or import a .gguf file from phone storage and run it offline in Blorple.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.82,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: [
      'run GGUF on Android',
      'how to run GGUF models Android',
      'open gguf file Android',
      'Q4_K_M Android',
    ],
  },
  {
    path: '/blog/best-local-llm-8gb-android',
    title: 'Best local LLMs for an 8 GB Android phone',
    description:
      'See how much RAM an 8 GB Android phone leaves for weights and KV cache, and which 1.7B to 4B models fit without crashing.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.82,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: [
      'best local LLM 8GB RAM Android',
      'local LLM 8GB phone',
      'Qwen3 4B Android',
      'Phi-4 mini Android',
    ],
  },
  {
    path: '/blog/use-pc-ollama-lm-studio-from-android',
    title: 'Use your PC’s LM Studio or Ollama from an Android phone',
    description:
      'Connect Blorple on Android to LM Studio (port 1234) or Ollama (port 11434) running on your PC over home Wi-Fi or Tailscale.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: [
      'LM Studio Android client',
      'use LM Studio on phone',
      'connect Android to Ollama PC',
      'Tailscale Ollama Android',
    ],
  },
  {
    path: '/blog/millie-2-177b-iphone-local-llm',
    title: 'Run a 177B model on iPhone: how Millie 2 hits 10 tok/s',
    description:
      'Millie 2 runs a 177B model on an iPhone 18 Pro at 10 tok/s with 1M context. Real storage, battery and prefill limits, plus the phone vs home server debate.',
    kicker: 'Community',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-03',
    type: 'article',
    publishedTime: '2026-12-03',
    modifiedTime: '2026-12-03',
    keywords: [
      'run 177B model on iPhone',
      'run large LLM on phone',
      'local LLM on phone',
      'MoE expert streaming',
      '1M context on device',
      'Millie 2 177B',
      'phone vs home server LLM',
      'local LLM Android',
    ],
  },
  {
    path: '/blog/whisper-offline-voice-android',
    title: 'Offline Whisper transcription and voice dictation on Android',
    description:
      'Transcribe recordings and audio files offline with Whisper Tiny in Blorple, and configure Android speech services for offline live dictation.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: [
      'Whisper Android offline',
      'offline voice transcription Android',
      'offline dictation Android AI',
      'Whisper Tiny Android',
    ],
  },
  {
    path: '/blog/run-gemma-4-on-android-offline',
    title: 'How to run Gemma 4 offline on Android',
    description:
      'Download Gemma 4 E2B in LiteRT-LM format and run it on your Android phone with no internet connection.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: ['Gemma 4 Android', 'run Gemma 4 offline', 'LiteRT-LM Android'],
  },
  {
    path: '/blog/ai-coding-agent-on-android-termux',
    title: 'Run an AI coding agent on Android with Termux',
    description:
      'Connect a model in Blorple to a real Termux shell on your phone so it can read, write, and run code with your approval.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: ['AI coding agent Android', 'Termux AI agent', 'code on Android phone'],
  },
  {
    path: '/blog/offline-translator-android',
    title: 'How to translate text and photos offline on Android',
    description:
      'Download 30 MB language packs on Wi-Fi to translate 59 languages and camera text directly on your phone.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: ['offline translator Android', 'translate without internet', 'private translator'],
  },
  {
    path: '/blog/pocketllm-lite-is-now-blorple',
    title: 'PocketLLM Lite is now Blorple',
    description:
      'PocketLLM Lite has a new name, domain, and Android package ID while keeping the same MIT code, developer, and local data.',
    kicker: 'Announcement',
    group: 'Blog',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-12-02',
    modifiedTime: '2026-12-02',
    keywords: ['Blorple', 'PocketLLM Lite', 'PocketLLM Lite renamed', 'Blorple Android'],
  },
  {
    path: '/blog/local-openai-api-android',
    title: 'Run a local OpenAI-compatible API server on Android',
    description:
      'Expose your loaded phone model over an authenticated loopback or LAN OpenAI API with streaming chat, embeddings, and a browser UI.',
    kicker: 'Developer',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['local OpenAI API Android', 'Android LLM server', 'SSE embeddings', 'LAN web chat Android'],
  },
  {
    path: '/blog/building-flutter-on-device-llm-app',
    title: 'How we built an on-device LLM app in Flutter',
    description:
      'See how Blorple wraps llama.cpp and LiteRT-LM in Flutter, splits native ABIs, verifies SHA-256 hashes, and guards phone RAM.',
    kicker: 'Engineering',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['Flutter local LLM', 'llamadart', 'llama.cpp Flutter', 'LiteRT-LM Android'],
  },
  {
    path: '/blog/how-we-benchmark-on-real-phones',
    title: 'How we benchmark local LLMs on Android phones',
    description:
      'Run our open-source Flutter benchmark test on your own Android phone to measure load time, first-token latency, and thermal slowdown.',
    kicker: 'Benchmarks',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['Android LLM benchmark', 'llama_bench_test', 'mobile LLM tok/s'],
  },
  {
    path: '/blog/audit-network-traffic-netguard',
    title: 'Audit Blorple network traffic on Android with NetGuard',
    description:
      'Use NetGuard or PCAPdroid alongside Blorple’s session audit log to verify that zero packets leave your phone in Strict Offline Mode.',
    kicker: 'Verification',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['NetGuard audit AI app', 'offline AI network verification', 'Strict Offline', 'Blorple'],
  },
  {
    path: '/blog/ollama-on-android-termux',
    title: 'How to run Ollama on Android without a PC (Termux + Blorple)',
    description:
      'Connect Blorple to an Ollama server running inside Termux on 127.0.0.1, or see when built-in GGUF models are simpler.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['Ollama on Android', 'Termux Ollama', 'Ollama Android client', 'Blorple Ollama'],
  },
  {
    path: '/blog/airplane-mode-ai-android-2026',
    title: 'Offline AI on Android: what works in airplane mode',
    description:
      'See every Blorple feature that runs with Wi-Fi and mobile data off, and what you must download before leaving.',
    kicker: 'Offline test',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['airplane mode AI', 'offline AI Android 2026', 'local LLM offline'],
  },
  {
    path: '/blog/gguf-vs-cactus-bundles',
    title: 'Why Blorple runs llama.cpp and LiteRT-LM instead of Cactus alone',
    description:
      'Learn why Blorple moved from Cactus bundles to llama.cpp and LiteRT-LM, and how each APK split packages native runtimes.',
    kicker: 'Architecture',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['LiteRT-LM vs llama.cpp', 'Cactus Flutter LLM', 'Android LLM runtimes', 'llamadart'],
  },
  {
    path: '/blog/local-rag-pdf-android',
    title: 'Chat with a PDF offline on Android using local RAG',
    description:
      'Import PDF, Markdown, TXT, and CSV files into your phone’s app sandbox and search them offline with source citations.',
    kicker: 'Documents',
    group: 'Blog',
    priority: 0.75,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['local RAG Android', 'chat with PDF offline Android', 'on-device RAG'],
  },
  {
    path: '/blog/no-analytics-policy',
    title: 'Why Blorple ships with zero analytics SDKs',
    description:
      'See which tracking SDKs Blorple leaves out, which optional features still contact the network, and how our CI test enforces the rule.',
    kicker: 'Engineering',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
  },
  {
    path: '/blog/pixel-10-llama-cpp-benchmark',
    title: 'Pixel 10 local LLM benchmark: five GGUF models on CPU',
    description:
      'Measured load times, first-token latency, and generation speeds for five GGUF models running on a Pixel 10 CPU.',
    kicker: 'Benchmark',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
  },
  {
    path: '/blog/debug-signed-apks',
    title: 'How Blorple signs releases and how to verify the APK',
    description:
      'Check the SHA-256 hash and RSA 4096 signing certificate on any Blorple APK before you install it.',
    kicker: 'Release engineering',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
  },
  {
    path: '/blog/strict-offline-is-not-airplane-mode',
    title: 'Strict Offline vs airplane mode on Android',
    description:
      'Compare Blorple’s app-level network block with Android’s airplane mode, see what each allows, and test both in five steps.',
    kicker: 'Security',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
  },
  {
    path: '/privacy',
    title: 'Privacy policy',
    description:
      'How Blorple handles your data: local storage, optional network features, on-device voice, the local API server and Google ML Kit.',
    kicker: 'Legal',
    group: 'Legal',
    priority: 0.4,
    changeFrequency: 'yearly',
    lastModified: '2026-12-03',
  },
  {
    path: '/terms',
    title: 'Terms of service',
    description:
      'The terms that apply to Blorple: MIT-licensed source, no warranty, your responsibility for models and connected services.',
    kicker: 'Legal',
    group: 'Legal',
    priority: 0.3,
    changeFrequency: 'yearly',
    lastModified: '2026-11-30',
  },
];

export const SITE_PAGE_MAP = new Map(
  SITE_PAGES.map((page) => [page.path, page] as const)
);

export function getSitePage(path: string): SitePage {
  const page = SITE_PAGE_MAP.get(path);
  if (!page) throw new Error(`Unknown site route: ${path}`);
  return page;
}

export const BLOG_PATHS = SITE_PAGES.filter(
  (page) => page.type === 'article'
).map((page) => page.path);
