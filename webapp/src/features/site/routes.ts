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
    title: 'Blorple — Private, offline AI workspace for Android',
    description:
      'Blorple is a free, open-source offline AI app for Android. Run GGUF (llama.cpp) and LiteRT-LM models on-device, chat with local PDFs, translate 59 languages, generate images, run tools & MCP servers, or connect Ollama — with no account and no analytics of its own.',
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
    title: 'Blorple Code — Local Termux & Android Linux terminal agents',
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
      'Side-by-side guide to the best offline and local AI apps for Android in 2026: Blorple, PocketPal AI, Pocket LLM, MLC Chat and Ollama — runtimes, RAG, voice, tools, API servers and privacy controls.',
    kicker: 'Roundup',
    group: 'Compare',
    priority: 0.85,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    keywords: [
      'best offline AI app Android 2026',
      'best local LLM app Android',
      'private AI Android no account',
      'PocketPal alternative Android',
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
    title: 'Engineering notes on local-first AI',
    description:
      'Engineering notes, setup guides, architecture deep dives, and benchmarks for running GGUF, LiteRT-LM, local RAG, Ollama, and private AI tools on Android with Blorple.',
    kicker: 'Blog',
    group: 'Blog',
    priority: 0.75,
    changeFrequency: 'weekly',
    lastModified: '2026-12-02',
  },
  {
    path: '/blog/pocketllm-lite-is-now-blorple',
    title: 'PocketLLM Lite is now Blorple',
    description:
      'Same MIT codebase, same developer, upgraded name: Blorple. Why we renamed on 2026-12-02, how Android package compatibility stays seamless, and what shipped in v1.0.61–v1.0.64.',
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
    title: 'Local OpenAI API on your phone: Use Android as a loopback LLM server',
    description:
      'How Blorple’s embedded OpenAI-compatible server exposes /v1/models, /v1/chat/completions with SSE, /v1/embeddings and a built-in LAN web chat UI (/ui).',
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
    title: 'Building a Flutter app that runs LLMs on-device: llama.cpp and LiteRT-LM',
    description:
      'How Blorple combines llama.cpp (llamadart), LiteRT-LM and legacy Cactus behind runtime adapters, enforces SHA-256 verification and protects memory with dynamic fit guards.',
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
    title: 'How we benchmark local LLMs on real phones, not just emulators',
    description:
      'Inside Blorple’s on-device benchmark suite and integration_test/llama_bench_test.dart: multi-round thermal runs, TTFT, median/worst tok/s and hardware verification.',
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
    title: 'How to audit Blorple’s network traffic with NetGuard',
    description:
      'Verify zero background telemetry yourself: pair Android NetGuard or PCAPdroid with Blorple’s built-in session audit log and Strict Offline Mode.',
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
      'Step-by-step guide to connecting Blorple to Ollama in Termux on 127.0.0.1:11434, LAN setup vs loopback, and when in-app llama.cpp or LiteRT-LM is faster to start.',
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
    title: 'Airplane Mode AI: What actually works offline on Android in 2026',
    description:
      'What runs inside Blorple with every radio turned off—GGUF & LiteRT-LM chat, hybrid PDF RAG, 20+ local tools, Whisper dictation, Image Studio and 59-language translation.',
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
    title: 'GGUF vs Cactus and LiteRT-LM: On-device runtimes in Blorple',
    description:
      'Why Blorple runs standard GGUF models through llama.cpp alongside LiteRT-LM (.litertlm) bundles while keeping legacy Cactus compatibility intact.',
    kicker: 'Architecture',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-12-02',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-12-02',
    keywords: ['GGUF Android', 'LiteRT-LM Android', 'llama.cpp Android', 'llamadart'],
  },
  {
    path: '/blog/local-rag-pdf-android',
    title: 'Local RAG on Android: Ask your PDFs without uploading them',
    description:
      'How Blorple indexes PDF, TXT, Markdown, and CSV files inside your Android sandbox with BM25, semantic vectors, hybrid MMR re-ranking and tappable source citations.',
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
    title: 'Why this app has no analytics',
    description:
      'No ads, and no analytics or crash SDK of its own. What that costs the project, what still contacts the network, and how to verify the claim yourself.',
    kicker: 'Engineering',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
  },
  {
    path: '/blog/pixel-10-llama-cpp-benchmark',
    title: 'What 27.6 tokens per second feels like',
    description:
      'The method behind the only benchmark this project has, the two rounds that made no sense, and why a tokens-per-second number is not a buying guide.',
    kicker: 'Benchmark',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
  },
  {
    path: '/blog/debug-signed-apks',
    title: 'Release signing & APK verification: production keys since v1.0.60',
    description:
      'How Blorple signs Android releases with its RSA 4096 production key and v3 rotation lineage since v1.0.60, how SHA256SUMS verification works, and historical context from early debug-signed builds.',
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
    title: 'Strict Offline is not airplane mode',
    description:
      'An application-level boundary is smaller than an OS firewall and larger than a toggle. What it blocks, what it deliberately allows, and how to test it.',
    kicker: 'Security',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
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
    lastModified: '2026-11-30',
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
