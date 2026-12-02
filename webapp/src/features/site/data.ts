/**
 * Content for the Blorple website. Every number here is a fact about
 * the shipped app; nothing is a placeholder or an invented metric.
 */

export { GITHUB_REPO } from './config';

export type FluidTone = 'blue' | 'pink' | 'green';

export const STATS: { value: string; unit?: string; body: string; tone: FluidTone }[] = [
  {
    value: '100',
    unit: '%',
    body: 'of local-model inference runs on your phone through llama.cpp. Your prompts never need a server.',
    tone: 'blue',
  },
  {
    value: '10',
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
  { src: 'onboarding-globe-light', title: '3D Bayer-dithered onboarding', body: 'Five-act 3D ASCII and halftone morphing overview in Bitmap Light mode.' },
  { src: 'onboarding-shark-ready', title: 'Ocean Dark theme toggle', body: 'Final onboarding act with the phosphor shark and Light or Dark theme switcher.' },
  { src: 'chat-shark-empty', title: 'Calm underwater chat', body: 'Empty chat with the active PixelOrb persona, setup pill, and Liquid Glass composer.' },
  { src: 'model-setup-sheet', title: 'Four-path model setup', body: 'Pick on-device llama.cpp models, local Ollama, an OpenAI endpoint, or import a .gguf file.' },
  { src: 'sidebar-glass', title: 'Docked frosted sidebar', body: 'Searchable chat history, All and Pinned filters, and workspace shortcuts in one sheet.' },
  { src: 'tools-permissions', title: 'Tools & app permissions', body: 'Per-tool Auto-run, Ask first, and Disabled policies with Android app connectors.' },
  { src: 'live-thinking', title: 'Watch it think', body: 'A headline for each reasoning step, with the newest thoughts streaming beside a rail.' },
  { src: 'answer-after-thinking', title: 'Then the answer', body: 'Reasoning folds into “Show thinking” and the answer takes over.' },
  { src: 'detailed-live', title: 'Detailed activity', body: 'Each thought and tool call on a rail, with live seconds.' },
  { src: 'dictation-dune', title: 'Dictation you can see', body: 'Your voice raises a dune that carries each word into place.' },
  { src: 'model-store', title: 'Model Store', body: 'Verified starter models and Hugging Face GGUF weights with official logos.' },
  { src: 'voice-conversation', title: 'Voice conversation', body: 'A hands-free listen, think, speak loop.' },
  { src: 'v63-whats-new', title: 'What’s New in v1.0.63', body: 'The first-launch card for LiteRT-LM, Image Studio, the translator and Liquid Glass polish.' },
  { src: 'v63-model-store-litertlm', title: 'LiteRT-LM in the Model Store', body: 'A LiteRT-LM tab next to GGUF, filled from Hugging Face and filtered for phones.' },
  { src: 'v63-mcp', title: 'MCP tool servers', body: 'Connect a remote MCP server from Connectors. Its tools join the same confirmed-tool list.' },
  { src: 'v63-translator', title: 'Offline translator', body: 'On-device ML Kit text and camera translation. 59 languages, about 30 MB per pack, downloaded on demand.' },
  { src: 'v63-about', title: 'About Blorple', body: 'Formerly PocketLLM Lite, with the website and source links.' },
  { src: 'v63-system-updates', title: 'Update checks you control', body: 'Auto-check for updates is on by default and one switch turns it off.' },
];

export const VIDEOS: { src: string; title: string }[] = [
  { src: 'live-thinking', title: 'Thinking, then answering' },
  { src: 'detailed-activity', title: 'Detailed activity view' },
  { src: 'dictation-dune', title: 'Dictation Dune' },
];

export const FEATURE_GRID: { title: string; body: string }[] = [
  { title: 'Runs on the phone', body: 'GGUF models through llama.cpp, with a verified starter list and import for any GGUF you already have.' },
  { title: 'Reasoning you can read', body: 'Live step headlines, a Steps sheet, and a detailed activity view for tool and agent work.' },
  { title: 'Your documents', body: 'PDF, TXT, Markdown and CSV with keyword, semantic or hybrid retrieval and source citations.' },
  { title: 'Personas and skills', body: 'Reusable assistants and slash-command skills, one tap away behind the plus.' },
  { title: 'Confirmed tools', body: 'Calculator, notes, reminders, clipboard, links and web search, each shown before it runs.' },
  { title: 'A boundary you set', body: 'Strict Offline blocks app traffic beyond your own device. Ollama on your network stays optional.' },
  { title: 'Checks before you download', body: 'Reads a model’s size and architecture from its GGUF header, compares it with your phone’s RAM and chip, and suggests one that fits. You can still override the warning.' },
  { title: 'LiteRT-LM and GGUF', body: 'Run .litertlm bundles next to llama.cpp GGUF models. Hugging Face search hides bundles that cannot run on a phone.' },
  { title: 'Offline translator', body: 'On-device ML Kit text and camera translation in 59 languages. Language packs of about 30 MB download on demand and are blocked in Strict Offline mode.' },
  { title: 'Image Studio', body: 'Create images on the phone with Stable Diffusion models you install, and remove backgrounds with ML Kit subject segmentation.' },
  { title: 'MCP tool servers', body: 'Add remote MCP servers (Streamable HTTP or SSE); their tools join the same confirmed-tool list. An optional tiny model can route tool calls.' },
  { title: 'Longer chats, kept in check', body: 'A context sheet shows the model’s limit and free RAM, and long conversations are summarised above 75% of the window instead of being cut off.' },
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
    id: 'composer',
    kicker: 'Setup & Composer',
    title: 'Four model paths and one quiet composer.',
    body: [
      'The Set up a model sheet puts on-device llama.cpp starter weights, local Ollama, OpenAI-compatible servers, and local .gguf imports in one place.',
      'Behind the composer plus sit photos, files, templates, local prompt improvement, web search, and personas with live temperature tags.',
    ],
    image: 'model-setup-sheet',
  },
  {
    id: 'tools',
    kicker: 'Tools & Connectors',
    title: 'Every local tool is under your policy.',
    body: [
      'Calculator, notes, reminders, clipboard, document search, and Android app connectors can each be set to Auto-run, Ask first, or Disabled globally or per persona.',
      'Confirmation cards preview drafts and actions before handing anything off to another app.',
    ],
    image: 'tools-permissions',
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
    title: 'Liquid Glass across Bitmap Light and Ocean Dark.',
    body: [
      'The 5-act 3D onboarding hands off through a shark dive into an interactive underwater chat canvas, pairing high-contrast Bitmap Light and Ocean Dark palettes with one frosted sheet material.',
    ],
    image: 'sidebar-glass',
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
