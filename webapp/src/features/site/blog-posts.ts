/** Blog taxonomy: one entry per post. Titles and dates live in routes.ts. */

export const BLOG_CATEGORIES = [
  { id: 'guides', label: 'Guides' },
  { id: 'privacy', label: 'Privacy & security' },
  { id: 'benchmarks', label: 'Benchmarks' },
  { id: 'engineering', label: 'Engineering' },
  { id: 'news', label: 'News' },
] as const;

export const BLOG_TOPICS = [
  { id: 'models', label: 'Models' },
  { id: 'offline', label: 'Offline' },
  { id: 'servers', label: 'PC & servers' },
  { id: 'voice', label: 'Voice & translation' },
  { id: 'code', label: 'Code & Termux' },
  { id: 'verification', label: 'Verification' },
] as const;

export type BlogCategory = (typeof BLOG_CATEGORIES)[number]['id'];
export type BlogTopic = (typeof BLOG_TOPICS)[number]['id'];

export type BlogPostMeta = {
  category: BlogCategory;
  topics: BlogTopic[];
  minutes: number;
};

const post = (
  category: BlogCategory,
  minutes: number,
  ...topics: BlogTopic[]
): BlogPostMeta => ({ category, minutes, topics });

export const BLOG_POSTS: Record<string, BlogPostMeta> = {
  '/blog/run-gguf-models-on-android': post('guides', 6, 'models'),
  '/blog/best-local-llm-8gb-android': post('guides', 6, 'models'),
  '/blog/use-pc-ollama-lm-studio-from-android': post('guides', 6, 'servers'),
  '/blog/whisper-offline-voice-android': post('guides', 5, 'voice', 'offline'),
  '/blog/run-gemma-4-on-android-offline': post('guides', 4, 'models', 'offline'),
  '/blog/ai-coding-agent-on-android-termux': post('guides', 5, 'code'),
  '/blog/offline-translator-android': post('guides', 4, 'voice', 'offline'),
  '/blog/pocketllm-lite-is-now-blorple': post('news', 4),
  '/blog/ollama-on-android-termux': post('guides', 5, 'servers', 'code'),
  '/blog/airplane-mode-ai-android-2026': post('privacy', 5, 'offline'),
  '/blog/gguf-vs-cactus-bundles': post('engineering', 5, 'models'),
  '/blog/local-rag-pdf-android': post('guides', 5, 'offline'),
  '/blog/local-openai-api-android': post('guides', 6, 'servers'),
  '/blog/building-flutter-on-device-llm-app': post('engineering', 6, 'models'),
  '/blog/how-we-benchmark-on-real-phones': post('benchmarks', 5, 'models', 'verification'),
  '/blog/audit-network-traffic-netguard': post('privacy', 5, 'verification', 'offline'),
  '/blog/no-analytics-policy': post('privacy', 6, 'verification'),
  '/blog/pixel-10-llama-cpp-benchmark': post('benchmarks', 6, 'models'),
  '/blog/debug-signed-apks': post('privacy', 5, 'verification'),
  '/blog/strict-offline-is-not-airplane-mode': post('privacy', 6, 'offline', 'verification'),
  '/blog/millie-2-177b-iphone-local-llm': post('news', 7, 'models', 'servers'),
};
