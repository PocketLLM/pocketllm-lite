/**
 * Content for the PocketLLM Lite website. Every number here is a fact about
 * the shipped app; nothing is a placeholder or an invented metric.
 */

export const GITHUB_REPO = 'https://github.com/PocketLLM/pocketllm-lite';

export type SitePage =
  | 'home'
  | 'features'
  | 'docs'
  | 'releases'
  | 'changelog'
  | 'privacy'
  | 'terms'
  | 'web-app';

export const PAGE_TITLES: Record<SitePage, string> = {
  home: 'PocketLLM Lite — Private AI that lives in your pocket',
  features: 'Features — PocketLLM Lite',
  docs: 'Docs — PocketLLM Lite',
  releases: 'Downloads — PocketLLM Lite',
  changelog: 'Changelog — PocketLLM Lite',
  privacy: 'Privacy Policy — PocketLLM Lite',
  terms: 'Terms of Service — PocketLLM Lite',
  'web-app': 'Web app (coming soon) — PocketLLM Lite',
};

/** Maps a location hash to a page. In-page anchors (#screens) mean home. */
export function hashToPage(hash: string): SitePage {
  const path = hash.replace(/^#/, '');
  if (!path.startsWith('/')) return 'home';
  const first = path.slice(1).split(/[/?]/)[0];
  switch (first) {
    case 'features':
      return 'features';
    case 'docs':
      return 'docs';
    case 'releases':
    case 'downloads':
      return 'releases';
    case 'changelog':
      return 'changelog';
    case 'privacy':
      return 'privacy';
    case 'terms':
      return 'terms';
    case 'app':
      return 'web-app';
    default:
      return 'home';
  }
}

export const NAV_LINKS: { label: string; href: string; soon?: boolean }[] = [
  { label: 'Features', href: '#/features' },
  { label: 'Docs', href: '#/docs' },
  { label: 'Downloads', href: '#/releases' },
  { label: 'Changelog', href: '#/changelog' },
  { label: 'Web app', href: '#/app', soon: true },
];

/** The bottom strip of the hero: runtimes and guarantees, all real. */
export const STRIP: { label: string; mono?: boolean }[] = [
  { label: 'llama.cpp (GGUF)' },
  { label: 'Ollama' },
  { label: 'OpenAI-compatible' },
  { label: 'Local RAG' },
  { label: 'Strict Offline' },
  { label: 'AES-256-GCM', mono: true },
  { label: 'Whisper voice' },
  { label: 'MIT licensed' },
];

export type FluidTone = 'blue' | 'pink' | 'green';

export const STATS: { value: string; unit?: string; body: string; tone: FluidTone }[] = [
  {
    value: '100',
    unit: '%',
    body: 'of local-model inference runs on your phone through llama.cpp. Your prompts never need a server.',
    tone: 'blue',
  },
  {
    value: '9',
    body: 'hand-checked starter models, each with its size, SHA-256 and licence pinned. A download that differs is rejected.',
    tone: 'pink',
  },
  {
    value: '0',
    body: 'accounts, sign-ups or analytics SDKs. Chats, documents and memories are stored on your phone.',
    tone: 'green',
  },
];

export const SCREENS: { src: string; title: string; body: string }[] = [
  { src: 'new-chat-bloom', title: 'A calm new chat', body: 'A serif greeting, three starters and a soft botanical bloom.' },
  { src: 'live-thinking', title: 'Watch it think', body: 'A headline for each reasoning step, with the newest thoughts streaming beside a rail.' },
  { src: 'answer-after-thinking', title: 'Then the answer', body: 'Reasoning folds into “Show thinking” and the answer takes over.' },
  { src: 'steps-sheet', title: 'Every step, in order', body: 'Headlines written from the model’s own reasoning.' },
  { src: 'detailed-live', title: 'Detailed activity', body: 'Each thought and tool call on a rail, with live seconds.' },
  { src: 'agent-orbs', title: 'Orbs that say what it’s doing', body: 'Waiting, reasoning, searching, working, loading.' },
  { src: 'plus-sheet-personas', title: 'Everything behind the plus', body: 'Photos, files, templates, web search and personas.' },
  { src: 'dictation-dune', title: 'Dictation you can see', body: 'Your voice raises a dune that carries each word into place.' },
  { src: 'model-sheet-glass', title: 'Liquid glass', body: 'Every sheet and menu shares one frosted material.' },
  { src: 'model-store', title: 'Model Store', body: 'Verified and Hugging Face models with official logos.' },
  { src: 'customize-profile', title: 'Your avatar', body: 'An illustrated avatar, or a photo. It never leaves the phone.' },
  { src: 'voice-conversation', title: 'Voice conversation', body: 'A hands-free listen, think, speak loop.' },
];

export const VIDEOS: { src: string; title: string }[] = [
  { src: 'live-thinking', title: 'Thinking, then answering' },
  { src: 'detailed-activity', title: 'Detailed activity view' },
  { src: 'dictation-dune', title: 'Dictation Dune' },
  { src: 'agent-orbs', title: 'All 15 agent orbs' },
];

export const FEATURE_GRID: { title: string; body: string }[] = [
  { title: 'Runs on the phone', body: 'GGUF models through llama.cpp, with a verified starter list and import for any GGUF you already have.' },
  { title: 'Reasoning you can read', body: 'Live step headlines, a Steps sheet, and a detailed activity view for tool and agent work.' },
  { title: 'Your documents', body: 'PDF, TXT, Markdown and CSV with keyword, semantic or hybrid retrieval and source citations.' },
  { title: 'Personas and skills', body: 'Reusable assistants and slash-command skills, one tap away behind the plus.' },
  { title: 'Confirmed tools', body: 'Calculator, notes, reminders, clipboard, links and web search, each shown before it runs.' },
  { title: 'A boundary you set', body: 'Strict Offline blocks app traffic beyond your own device. Ollama on your network stays optional.' },
];

export type FeatureSection = {
  id: string;
  kicker: string;
  title: string;
  body: string[];
  image?: string;
  video?: string;
};

export const FEATURE_SECTIONS: FeatureSection[] = [
  {
    id: 'thinking',
    kicker: 'Thinking',
    title: 'Watch the model think, then read the answer.',
    body: [
      'While a reasoning model works, a short headline names the step it is on. New headlines slide up over the old one, and the newest thoughts stream beside a slim rail.',
      'When the answer starts, the reasoning folds into “Show thinking”. One tap opens the Steps sheet with every step in order.',
    ],
    image: 'live-thinking',
    video: 'live-thinking',
  },
  {
    id: 'activity',
    kicker: 'Agent work',
    title: 'A detailed view for tools and agents.',
    body: [
      'Every thought and tool call becomes a row on a rail, with an icon at the tip and a header that summarises the work: “Searched 2 times · ran 1 calculation”.',
      'Rows open to show what was asked and what came back. Choose Automatic, Simple or Detailed in Settings.',
    ],
    image: 'detailed-live',
    video: 'detailed-activity',
  },
  {
    id: 'orbs',
    kicker: 'Status',
    title: 'Orbs that tell you what is happening.',
    body: [
      'Eight states and fifteen looks: a comet while waiting, a walking spark while reasoning, a lens while searching, a ring of light while a tool runs, a spiral while a model loads.',
    ],
    image: 'agent-orbs',
    video: 'agent-orbs',
  },
  {
    id: 'composer',
    kicker: 'Composer',
    title: 'Everything you need, behind the plus.',
    body: [
      'Photos, files, templates, prompt improvement, web search and personas live in one sheet, so the composer stays quiet.',
      'Each persona shows its avatar and temperature, and the active one is outlined.',
    ],
    image: 'plus-sheet-personas',
  },
  {
    id: 'dictation',
    kicker: 'Voice',
    title: 'Dictation you can watch.',
    body: [
      'Tap the microphone and a dune of glyphs rises with your voice. Each recognised word is carried up by grains that land on its letters.',
      'Voice conversation runs a hands-free listen, think, speak loop with live captions.',
    ],
    image: 'dictation-dune',
    video: 'dictation-dune',
  },
  {
    id: 'models',
    kicker: 'Models',
    title: 'A store you can trust.',
    body: [
      'Verified starter models and Hugging Face GGUF models sit in one grid with official logos. Each page shows size, quantisation, runtime and licence.',
      'Downloads are checked against a pinned SHA-256 and byte length before they install.',
    ],
    image: 'model-store',
  },
  {
    id: 'glass',
    kicker: 'Design',
    title: 'One calm material.',
    body: [
      'Every sheet and menu shares the same frosted glass, so the app reads as one piece. The new chat greets you over a soft botanical bloom.',
    ],
    image: 'model-sheet-glass',
  },
];

export const DOCS_SECTIONS: { id: string; label: string }[] = [
  { id: 'install', label: 'Install' },
  { id: 'models', label: 'Models' },
  { id: 'thinking', label: 'Thinking views' },
  { id: 'ollama', label: 'Ollama' },
  { id: 'knowledge', label: 'Documents' },
  { id: 'voice', label: 'Voice' },
  { id: 'privacy', label: 'Network boundary' },
  { id: 'backup', label: 'Backups' },
  { id: 'evidence', label: 'Source of truth' },
];
