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
    title: 'Blorple — Private, offline AI chat for Android',
    description:
      'Blorple (formerly PocketLLM Lite) is offline AI chat for Android: on-device GGUF models via llama.cpp, Ollama/OpenAI servers, local RAG, no account.',
    kicker: 'Blorple',
    group: 'Product',
    priority: 1,
    changeFrequency: 'weekly',
    lastModified: '2026-11-30',
    keywords: [
      'offline AI Android',
      'local LLM Android',
      'private AI app',
      'GGUF Android',
      'llama.cpp Android',
    ],
  },
  {
    path: '/features',
    title: 'Features for a private AI workspace',
    description:
      'On-device GGUF models, readable reasoning steps, document search with sources, personas, confirmed tools, voice dictation and an explicit network boundary.',
    kicker: 'Features',
    group: 'Product',
    priority: 0.9,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/download',
    title: 'Download for Android',
    description:
      'Download Blorple APKs for arm64, x86_64 and armeabi-v7a. Verify the checksum and signing certificate, then install without an account.',
    kicker: 'Download',
    group: 'Product',
    priority: 0.95,
    changeFrequency: 'weekly',
    lastModified: '2026-11-30',
    keywords: ['Blorple APK', 'offline AI APK', 'local LLM APK'],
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
      'Four honest comparisons: PocketPal AI, MLC LLM, Pocket LLM and Ollama. What each one does better, and where Blorple fits.',
    kicker: 'Compare',
    group: 'Compare',
    priority: 0.75,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/compare/pocketllm-vs-pocketpal-ai',
    title: 'Blorple (formerly PocketLLM) vs PocketPal AI',
    description:
      'PocketPal is the stronger store app with iOS and neural voices. Blorple is the auditable Android workspace with document RAG and a strict network boundary.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/compare/pocketllm-vs-mlc-llm',
    title: 'Blorple (formerly PocketLLM) vs MLC LLM',
    description:
      'MLC LLM is a compiler and runtime for pre-converted models. Blorple is an Android chat app for GGUF files. They solve different jobs.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/compare/pocketllm-vs-pocket-llm',
    title: 'Blorple (formerly PocketLLM) vs Pocket LLM',
    description:
      'Both are MIT-licensed Android apps that run models locally. Pocket LLM ships on Play with LiteRT tools; Blorple focuses on GGUF, document RAG and auditability.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/compare/pocketllm-vs-ollama',
    title: 'Blorple (formerly PocketLLM) vs Ollama',
    description:
      'Ollama is a desktop and server runtime. Blorple is an Android client that can use Ollama over your network or run GGUF models on the phone itself.',
    kicker: 'Comparison',
    group: 'Compare',
    priority: 0.7,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
  },
  {
    path: '/compare/best-offline-ai-apps-android-2026',
    title: 'Best offline AI apps for Android in 2026',
    description:
      'Four honest picks for local AI on Android: PocketPal AI, Pocket LLM, MLC Chat and Blorple. What each is actually good at, and who should use it.',
    kicker: 'Roundup',
    group: 'Compare',
    priority: 0.8,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    keywords: [
      'best offline AI app Android',
      'local LLM app Android',
      'private AI Android 2026',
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
      'Thirteen notes from building a local-first AI app: the Blorple rename, Termux Ollama, airplane mode, GGUF vs Cactus, local PDF RAG, local OpenAI server, Flutter runtime, benchmarks, and privacy.',
    kicker: 'Blog',
    group: 'Blog',
    priority: 0.7,
    changeFrequency: 'weekly',
    lastModified: '2026-12-02',
  },
  {
    path: '/blog/pocketllm-lite-is-now-blorple',
    title: 'PocketLLM Lite is now Blorple',
    description:
      'Same app, same MIT code, same developer, new name. Why the app was renamed on 2026-12-02, what changes, what stays identical, and what v1.0.61 does.',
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
      'How PocketLLM Lite’s embedded OpenAI-compatible server exposes /v1/models, /v1/chat/completions with SSE, and /v1/embeddings—with loopback defaults and LAN security caveats.',
    kicker: 'Developer',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['local OpenAI API Android', 'Android LLM server', 'SSE embeddings'],
  },
  {
    path: '/blog/building-flutter-on-device-llm-app',
    title: 'Building a Flutter app that runs LLMs on-device: llama.cpp and Cactus',
    description:
      'How PocketLLM Lite pairs llama.cpp (llamadart) with archived Cactus 1.3 behind adapters, enforces SHA-256 checks, and falls back to 2,048 context on tight RAM.',
    kicker: 'Engineering',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['Flutter local LLM', 'llamadart', 'llama.cpp Flutter'],
  },
  {
    path: '/blog/how-we-benchmark-on-real-phones',
    title: 'How we benchmark local LLMs on real phones, not just emulators',
    description:
      'Inside integration_test/llama_bench_test.dart and tool/bench_report.py: 4 rounds, 160 tokens, 2,048 context, CPU-only thermal logging, and why emulator numbers mislead.',
    kicker: 'Benchmarks',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['Android LLM benchmark', 'llama_bench_test', 'mobile LLM tok/s'],
  },
  {
    path: '/blog/audit-network-traffic-netguard',
    title: 'How to audit PocketLLM Lite’s network traffic with NetGuard',
    description:
      'Verify zero background telemetry yourself: combine Android NetGuard or PCAPdroid with PocketLLM Lite’s built-in session audit log and Strict Offline Mode.',
    kicker: 'Verification',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['NetGuard audit AI app', 'offline AI network verification', 'Strict Offline'],
  },
  {
    path: '/blog/ollama-on-android-termux',
    title: 'How to run Ollama on Android without a PC (Termux + PocketLLM Lite)',
    description:
      'Step-by-step guide to pointing PocketLLM Lite at Ollama in Termux on 127.0.0.1:11434, what Ollama officially supports, and when native llama.cpp is simpler.',
    kicker: 'Guide',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['Ollama on Android', 'Termux Ollama', 'Ollama Android client'],
  },
  {
    path: '/blog/airplane-mode-ai-android-2026',
    title: 'Airplane Mode AI: What actually works offline on Android in 2026',
    description:
      'An honest checklist of what runs with every radio turned off—llama.cpp chat, RAG, local tools, Whisper—and what still needs Wi-Fi or preparation.',
    kicker: 'Offline test',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['airplane mode AI', 'offline AI Android 2026', 'local LLM offline'],
  },
  {
    path: '/blog/gguf-vs-cactus-bundles',
    title: 'GGUF vs Cactus bundles: Why PocketLLM Lite moved to llama.cpp',
    description:
      'Why PocketLLM Lite switched primary on-device inference to llama.cpp and standard GGUF weights while keeping legacy Cactus bundles working.',
    kicker: 'Architecture',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['GGUF Android', 'Cactus LLM', 'llama.cpp Android', 'llamadart'],
  },
  {
    path: '/blog/local-rag-pdf-android',
    title: 'Local RAG on Android: Ask your PDFs without uploading them',
    description:
      'How PocketLLM Lite parses PDF, TXT, Markdown, and CSV files on-device with keyword, semantic, and hybrid search—and the limits on scanned PDFs.',
    kicker: 'Documents',
    group: 'Blog',
    priority: 0.65,
    changeFrequency: 'monthly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
    keywords: ['local RAG Android', 'chat with PDF offline Android', 'on-device RAG'],
  },
  {
    path: '/blog/no-analytics-policy',
    title: 'Why this app has no analytics',
    description:
      'No ads, no analytics, no crash SDKs. What that costs the project, what still contacts the network, and how to verify the claim yourself.',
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
    title: 'The APKs are debug-signed. Here is what that means.',
    description:
      'The GitHub builds are engineering artifacts, not Play Store releases. What the debug certificate changes about updates, backups and trust.',
    kicker: 'Release engineering',
    group: 'Blog',
    priority: 0.6,
    changeFrequency: 'yearly',
    lastModified: '2026-11-30',
    type: 'article',
    publishedTime: '2026-11-30',
    modifiedTime: '2026-11-30',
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
      'How Blorple handles your data: local storage, optional network features, on-device voice, the local API server and zero analytics SDKs.',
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
