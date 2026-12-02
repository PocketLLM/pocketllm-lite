/// Every screen in the app, in one list. The design-system gallery uses it to
/// open any page for review, and docs/DESIGN_SYSTEM.md mirrors it. When a
/// screen is added or removed, update this list.
class AppPageInfo {
  const AppPageInfo({
    required this.title,
    required this.route,
    required this.group,
    required this.summary,
    this.needsArguments = false,
  });

  final String title;
  final String route;
  final String group;
  final String summary;

  /// True for screens that cannot open without data (a model or chat ID).
  final bool needsArguments;
}

const appPages = <AppPageInfo>[
  AppPageInfo(
    title: 'Splash',
    route: '/splash',
    group: 'Start',
    summary: 'Logo while storage opens, then routes to onboarding or chat.',
  ),
  AppPageInfo(
    title: 'Onboarding',
    route: '/onboarding',
    group: 'Start',
    summary: 'Four steps ending in first-model setup.',
  ),
  AppPageInfo(
    title: 'Chat',
    route: '/chat',
    group: 'Chat',
    summary: 'Messages, composer, model chip, overflow menu.',
  ),
  AppPageInfo(
    title: 'Code',
    route: '/code',
    group: 'Chat',
    summary: 'Code sessions and connected shell devices.',
  ),
  AppPageInfo(
    title: 'Code Mode Guide',
    route: '/code/docs',
    group: 'Chat',
    summary: 'Setting up the local shell bridge.',
  ),
  AppPageInfo(
    title: 'Voice conversation',
    route: '/voice',
    group: 'Chat',
    summary: 'Hands-free listen, think, speak loop.',
  ),
  AppPageInfo(
    title: 'Offline Translator',
    route: '/translator',
    group: 'Chat',
    summary: 'On-device ML Kit text & camera translation with offline packs.',
  ),
  AppPageInfo(
    title: 'Image Studio',
    route: '/image-studio',
    group: 'Chat',
    summary:
        'On-device Stable Diffusion image generation and background removal.',
  ),
  AppPageInfo(
    title: 'Share to Blorple',
    route: '/share',
    group: 'Chat',
    summary: 'Review shared text or files, then summarize, ask or save.',
  ),
  AppPageInfo(
    title: 'Model browser',
    route: '/model-browser',
    group: 'Models',
    summary: 'Hugging Face GGUF search.',
  ),
  AppPageInfo(
    title: 'Model detail',
    route: '/model-detail',
    group: 'Models',
    summary: 'One model: files, license, download.',
    needsArguments: true,
  ),
  AppPageInfo(
    title: 'Model Store',
    route: '/settings/model-catalog',
    group: 'Models',
    summary: 'Starter library, Cactus catalog, installed models.',
  ),
  AppPageInfo(
    title: 'Local models',
    route: '/settings/local-models',
    group: 'Models',
    summary: 'Installed files, import, load and unload.',
  ),
  AppPageInfo(
    title: 'Model help',
    route: '/settings/model-help',
    group: 'Models',
    summary: 'Which runtime to use for which model.',
  ),
  AppPageInfo(
    title: 'Model comparison',
    route: '/settings/model-comparison',
    group: 'Models',
    summary: 'Same prompt to two models side by side.',
  ),
  AppPageInfo(
    title: 'Benchmark',
    route: '/settings/benchmark',
    group: 'Models',
    summary: 'Measure speed on this phone; copy a compatibility report.',
  ),
  AppPageInfo(
    title: 'Document manager',
    route: '/document-manager',
    group: 'Knowledge',
    summary: 'Knowledge base documents, import, retrieval mode.',
  ),
  AppPageInfo(
    title: 'Memory inspector',
    route: '/settings/memory-inspector',
    group: 'Knowledge',
    summary: 'See and delete what the app remembers.',
  ),
  AppPageInfo(
    title: 'Audio transcription',
    route: '/settings/audio-transcription',
    group: 'Knowledge',
    summary: 'Record or upload audio, transcribe on-device.',
  ),
  AppPageInfo(
    title: 'All Recordings',
    route: '/settings/voice-cloning',
    group: 'Knowledge',
    summary: 'Voice cloning recordings workspace (coming soon).',
  ),
  AppPageInfo(
    title: 'Settings',
    route: '/settings',
    group: 'Settings',
    summary: 'Top-level settings list.',
  ),
  AppPageInfo(
    title: 'Customization',
    route: '/settings/customization',
    group: 'Settings',
    summary: 'Bubble colours, text size, icons, background.',
  ),
  AppPageInfo(
    title: 'Privacy and network',
    route: '/settings/privacy-network',
    group: 'Settings',
    summary: 'Strict Offline Mode, audit log, providers, server.',
  ),
  AppPageInfo(
    title: 'Profile',
    route: '/settings/profile',
    group: 'Settings',
    summary: 'Name, bio and avatar.',
  ),
  AppPageInfo(
    title: 'Personas',
    route: '/settings/personas',
    group: 'Settings',
    summary: 'Manage personas.',
  ),
  AppPageInfo(
    title: 'Prompts',
    route: '/settings/prompts',
    group: 'Settings',
    summary: 'Saved prompts.',
  ),
  AppPageInfo(
    title: 'Templates',
    route: '/settings/templates',
    group: 'Settings',
    summary: 'Message templates.',
  ),
  AppPageInfo(
    title: 'Prompt lab',
    route: '/settings/prompt-lab',
    group: 'Settings',
    summary: 'Try and improve prompts.',
  ),
  AppPageInfo(
    title: 'Skills',
    route: '/settings/skills',
    group: 'Settings',
    summary: 'Skill packs: browse, import, export.',
  ),
  AppPageInfo(
    title: 'Tool permissions',
    route: '/settings/tool-permissions',
    group: 'Settings',
    summary: 'Choose which optional tools a model may propose.',
  ),
  AppPageInfo(
    title: 'Notes',
    route: '/settings/notes',
    group: 'Settings',
    summary: 'Notes created by tools.',
  ),
  AppPageInfo(
    title: 'Tags',
    route: '/settings/tags',
    group: 'Settings',
    summary: 'Chat tags.',
  ),
  AppPageInfo(
    title: 'Starred messages',
    route: '/settings/starred-messages',
    group: 'Settings',
    summary: 'Messages you starred.',
  ),
  AppPageInfo(
    title: 'Media gallery',
    route: '/settings/media-gallery',
    group: 'Settings',
    summary: 'Images from chats.',
    needsArguments: true,
  ),
  AppPageInfo(
    title: 'Statistics',
    route: '/settings/statistics',
    group: 'Settings',
    summary: 'Usage numbers kept on the device.',
  ),
  AppPageInfo(
    title: 'Activity log',
    route: '/settings/activity-log',
    group: 'Settings',
    summary: 'Local record of exports and changes.',
  ),
  AppPageInfo(
    title: 'Error log',
    route: '/settings/error-log',
    group: 'Settings',
    summary: 'Local error records.',
  ),
  AppPageInfo(
    title: 'Documentation',
    route: '/settings/docs',
    group: 'Settings',
    summary: 'In-app setup guide.',
  ),
  AppPageInfo(
    title: 'Design system',
    route: '/settings/design-system',
    group: 'Settings',
    summary: 'This gallery: tokens, components, icons, every page.',
  ),
];
