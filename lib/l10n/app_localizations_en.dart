// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PocketLLM Lite';

  @override
  String get chatSettings => 'Chat Settings';

  @override
  String get enableTools => 'Native Agentic Tools';

  @override
  String get enableRag => 'Knowledge Base (RAG)';

  @override
  String get temperature => 'Temperature';

  @override
  String get topP => 'Top P';

  @override
  String get systemPrompt => 'System Prompt';

  @override
  String get applyChanges => 'Apply Changes';

  @override
  String get cancel => 'Cancel';

  @override
  String get deleteMessage => 'Delete Message';

  @override
  String get clearChat => 'Clear Conversation';

  @override
  String get settings => 'Settings';

  @override
  String get benchmarks => 'Benchmarks';

  @override
  String get history => 'History';

  @override
  String get chat => 'Chat';

  @override
  String get language => 'Language';

  @override
  String get languageSystemDefault => 'Device language';

  @override
  String get languageUnreviewed => 'Translation not yet reviewed';

  @override
  String get languageCoverageNote =>
      'Only part of the app is translated so far. Anything without a translation is shown in English.';

  @override
  String get modelSetupTitle => 'Get your first model';

  @override
  String get chatInputAttachImageTitle => 'Attach Image';

  @override
  String get chatInputCamera => 'Camera';

  @override
  String get chatInputGallery => 'Gallery';

  @override
  String get chatInputFileTooLarge => 'File too large. Limit to 200KB.';

  @override
  String chatInputMessageTooLong(int maxLength) {
    return 'Message too long. Please limit to $maxLength characters.';
  }

  @override
  String get chatInputNoImageCapability =>
      'The selected model has no verified image-input capability.';

  @override
  String get chatInputOllamaNotConnectedTitle => 'Ollama Not Connected';

  @override
  String get chatInputOllamaNotConnectedBody =>
      'Please ensure Ollama is running and connected. Check your setup and try again.';

  @override
  String get chatInputSetupGuide => 'Setup Guide';

  @override
  String get chatInputCannotEnhance =>
      'Cannot enhance prompt: Ollama not connected';

  @override
  String get chatInputSelectEnhancer =>
      'Select a Prompt Enhancer model in Settings first.';

  @override
  String get chatInputPromptEnhanced => 'Prompt enhanced!';

  @override
  String get chatInputEnhancementFailed =>
      'Enhancement failed—check the selected model and runtime.';

  @override
  String get chatInputTavilyKeyTitle => 'Tavily API Key Required';

  @override
  String get chatInputTavilyKeyBody =>
      'Web Search requires a Tavily API Key. Please go to Settings to configure it.';

  @override
  String get chatInputWebSearchUnavailableTitle => 'No web search available';

  @override
  String get chatInputWebSearchUnavailableBody =>
      'Every web search provider is switched off. Open Settings › Connectors to turn on a free provider or add a key.';

  @override
  String get chatInputAddImage => 'Add image';

  @override
  String get chatInputChooseImageSource => 'Choose a camera or gallery image';

  @override
  String get chatInputNoVisionSupport =>
      'Unavailable: selected model has no verified vision support';

  @override
  String get chatInputAttachTextFile => 'Attach text file';

  @override
  String get chatInputUsePromptTemplate => 'Use prompt template';

  @override
  String get chatInputEnhancePrompt => 'Enhance prompt';

  @override
  String get chatInputSelectEnhancerHint =>
      'Select an enhancer model in Settings first';

  @override
  String get chatInputEditingMessage => 'Editing message';

  @override
  String chatInputAttachedFile(String name) {
    return 'Attached file $name';
  }

  @override
  String get chatInputHintEnhancing => 'Enhancing your prompt...';

  @override
  String get chatInputHintMessage => 'Message Pocket LLM...';

  @override
  String get chatInputSelectPersona => 'Select Persona';

  @override
  String chatInputActivePersona(String name) {
    return 'Active Persona: $name';
  }

  @override
  String get chatInputMoreActions => 'More message actions';

  @override
  String get chatInputAddImageTitle => 'Add Image';

  @override
  String get chatInputImageNotVerified =>
      'Image input is not verified for this model';

  @override
  String get chatInputAttachFile => 'Attach File';

  @override
  String get chatInputTemplates => 'Templates';

  @override
  String get chatInputListening => 'Listening...';

  @override
  String get chatInputVoiceInput => 'Voice Input';

  @override
  String get chatInputWebSearchEnabled => 'Web Search Enabled';

  @override
  String get chatInputWebSearchDisabled => 'Web Search Disabled';

  @override
  String get chatInputStopGenerating => 'Stop generating';

  @override
  String get chatInputSendShortcut => 'Send (Ctrl/⌘ + Enter)';

  @override
  String get chatInputAiLimitationsLabel => 'About AI limitations';

  @override
  String get chatInputAiLimitationsTitle => 'AI limitations';

  @override
  String get chatInputAiLimitationsBody =>
      'PocketLLM can run compatible models on your device or use endpoints you configure. Models can make mistakes or invent facts. Check anything important.';

  @override
  String get chatInputGotIt => 'Got it';

  @override
  String get chatInputAiDisclaimer =>
      'AI can make mistakes. Check important info.';

  @override
  String get chatInputSelectAiPersona => 'Select AI Persona';

  @override
  String get chatInputManage => 'Manage';

  @override
  String get chatMenuMoreOptions => 'More options';

  @override
  String get chatMenuVoice => 'Voice conversation';

  @override
  String get chatMenuChatSettings => 'Chat settings';

  @override
  String get chatMenuMedia => 'Media in this chat';

  @override
  String get chatMenuAppSettings => 'App settings';

  @override
  String get chatMenuUnload => 'Unload model from memory';

  @override
  String get chatBodyScrollToBottom => 'Scroll to bottom';

  @override
  String get chatBodyNoModelReady => 'No model ready';

  @override
  String get chatBodyDisconnectedBody =>
      'Download an on-device model, or connect an Ollama or OpenAI-compatible server.';

  @override
  String get chatBodyGetModel => 'Get a model';

  @override
  String get chatBodyConnectServer => 'Connect a server';

  @override
  String get chatBodySetupGuide => 'Setup guide';

  @override
  String get chatBodyRemoteModel => 'Remote model';

  @override
  String chatBodyGreetingNamed(String name) {
    return 'Hi $name, what\'s on your mind?';
  }

  @override
  String get chatBodyGreeting => 'Hi, what\'s on your mind?';

  @override
  String get chatBodyOnThisPhone => 'On this phone';

  @override
  String get chatBodyYourServer => 'Your server';

  @override
  String get chatBodyLoadingModel => '*Loading model, please wait...*';

  @override
  String get historySearchHint => 'Search chats...';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Selected',
      one: '$count Selected',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'Chat History';

  @override
  String get historyCancelSelection => 'Cancel selection';

  @override
  String get historyTagSelected => 'Tag selected chats';

  @override
  String get historyArchiveSelected => 'Archive selected chats';

  @override
  String get historyExportSelected => 'Export selected chats';

  @override
  String get historyDeleteSelected => 'Delete selected chats';

  @override
  String get historySearchChats => 'Search chats';

  @override
  String get historyFilterChats => 'Filter chats';

  @override
  String get historyArchivedChats => 'Archived Chats';

  @override
  String get historyManageChats => 'Manage Chats';

  @override
  String get historyDeselectAll => 'Deselect All';

  @override
  String get historySelectAll => 'Select All';

  @override
  String historyModelFilter(String model) {
    return 'Model: $model';
  }

  @override
  String historyTagFilter(String tag) {
    return 'Tag: $tag';
  }

  @override
  String historyAfterFilter(String date) {
    return 'After: $date';
  }

  @override
  String get historyNoResultsTitle => 'No results found';

  @override
  String get historyNoResultsSubtitle => 'Try adjusting your search or filters';

  @override
  String get historyNoChatTitle => 'No chat history';

  @override
  String get historyNoChatSubtitle => 'Start a new conversation to begin';

  @override
  String get historyStartNewChat => 'Start New Chat';

  @override
  String get historyNoActiveTitle => 'No active chats';

  @override
  String get historyNoActiveSubtitle => 'All your chats are archived';

  @override
  String get historyViewArchived => 'View Archived';

  @override
  String get historyPinned => 'Pinned';

  @override
  String get historyRecent => 'Recent';

  @override
  String get historyNewChat => 'New Chat';

  @override
  String get historyFilterTitle => 'Filter Chats';

  @override
  String get historyDateRange => 'Date Range';

  @override
  String get historyAnytime => 'Anytime';

  @override
  String get historyLast7Days => 'Last 7 Days';

  @override
  String get historyLast30Days => 'Last 30 Days';

  @override
  String get historyModelLabel => 'Model';

  @override
  String get historyAllModels => 'All Models';

  @override
  String get historyTagLabel => 'Tag';

  @override
  String get historyAllTags => 'All Tags';

  @override
  String get historyApply => 'Apply';

  @override
  String get historyChatOptions => 'Chat Options';

  @override
  String get historyUnpinChat => 'Unpin Chat';

  @override
  String get historyPinChat => 'Pin Chat';

  @override
  String get historyChatUnpinned => 'Chat unpinned';

  @override
  String get historyChatPinned => 'Chat pinned';

  @override
  String get historyArchiveChat => 'Archive Chat';

  @override
  String get historyChatArchived => 'Chat archived';

  @override
  String get historyManageTags => 'Manage Tags';

  @override
  String get historyRenameChat => 'Rename Chat';

  @override
  String get historyDeleteChat => 'Delete Chat';

  @override
  String get historyChatTitleLabel => 'Chat Title';

  @override
  String get historySave => 'Save';

  @override
  String get historyDeleteChatTitle => 'Delete Chat?';

  @override
  String get historyDeleteChatBody => 'This chat will be permanently deleted.';

  @override
  String get historyDelete => 'Delete';

  @override
  String get historyChatDeleted => 'Chat deleted!';

  @override
  String get historyDeleteSelectedTitle => 'Delete Selected?';

  @override
  String historyDeleteSelectedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count chats? This cannot be undone.',
      one: 'Delete $count chat? This cannot be undone.',
    );
    return '$_temp0';
  }

  @override
  String get historyDeleteAll => 'Delete All';

  @override
  String get historyChatsDeleted => 'Chats deleted successfully!';

  @override
  String get historySelectedChatsArchived => 'Selected chats archived';

  @override
  String get historyTagSelectedTitle => 'Tag Selected Chats';

  @override
  String get historyTagNameLabel => 'Tag name';

  @override
  String get historySuggestions => 'Suggestions';

  @override
  String get historyRemoveTag => 'Remove Tag';

  @override
  String get historyAddTag => 'Add Tag';

  @override
  String historyTagAdded(String tag) {
    return 'Tag \"$tag\" added to chats';
  }

  @override
  String historyTagRemoved(String tag) {
    return 'Tag \"$tag\" removed from chats';
  }

  @override
  String get historyOpenChat => 'Open chat';

  @override
  String get onboardingWelcomeTitle => 'Welcome to PocketLLM';

  @override
  String get onboardingWelcomeBody =>
      'A local-first assistant with clear network controls.\n\nRun models on this phone, or connect an Ollama or OpenAI-compatible server you choose. Optional online features stay under your control.';

  @override
  String get onboardingSetupTitle => 'Setup & Chat';

  @override
  String get onboardingSetupBody =>
      'Choose a verified on-device model, or connect to an Ollama server on a trusted computer. Android/Termux builds are experimental and not officially supported by Ollama.\n\nCustomize your experience with different models, system prompts, and themes.';

  @override
  String get onboardingPrivacyTitle => 'Privacy & Connection Controls';

  @override
  String get onboardingPrivacyBody =>
      'Configure network permissions according to your privacy standards. All settings can be adjusted later.';

  @override
  String get onboardingAutoUpdateTitle =>
      'Check GitHub for updates automatically?';

  @override
  String get onboardingAutoUpdateBody =>
      'Connects to api.github.com for new releases. (Default: Off)';

  @override
  String get onboardingOnlineModelsTitle =>
      'Allow optional online model browsing?';

  @override
  String get onboardingOnlineModelsBody =>
      'Enables searching Hugging Face for downloadable GGUF models.';

  @override
  String get onboardingStrictOfflineTitle => 'Enable Strict Offline Mode';

  @override
  String get onboardingStrictOfflineBody =>
      'Blocks all non-loopback network calls at application level.';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get onboardingNext => 'Next';

  @override
  String get setupTitle => 'Get your first model';

  @override
  String get setupIntro =>
      'A model is the AI itself. Run one on this phone, or connect a server you control. You can change this any time.';

  @override
  String get setupNoFitMessage =>
      'No catalog model fits the memory and storage measured on this device. You can still use your own server or import a GGUF file.';

  @override
  String setupCatalogError(String error) {
    return 'The model catalog could not be loaded: $error';
  }

  @override
  String setupDownloadTitle(String name) {
    return 'Download $name?';
  }

  @override
  String setupDownloadBody(int sizeMb, String license) {
    return '$sizeMb MB from Hugging Face, checked against its published size and SHA-256, then stored privately on this phone. Use Wi-Fi if you are on a metered connection.\n\nLicense: $license.';
  }

  @override
  String get setupLicenseNotSupplied => 'not supplied by catalog metadata';

  @override
  String get setupDiscoveryOffTitle => 'Model discovery is off';

  @override
  String get setupDiscoveryOffBody =>
      'Strict Offline Mode or the online model browsing switch is on, so the catalog will not be contacted. Go back one step to change that, or import a GGUF file or use your own server below.';

  @override
  String get setupFindTitle => 'Find a model for this phone';

  @override
  String get setupFindBody =>
      'PocketLLM checks your free memory and storage, then lists models that should fit. Choosing one downloads it from Hugging Face; no personal data is sent.';

  @override
  String get setupFindModels => 'Find models';

  @override
  String get setupCheckingDevice => 'Checking your device and catalog…';

  @override
  String get setupCouldNotLoad => 'Could not load models';

  @override
  String get setupUnknownError => 'Unknown error.';

  @override
  String get setupTryAgain => 'Try again';

  @override
  String get setupHeadsUp => 'Heads up';

  @override
  String setupDownloading(String name) {
    return 'Downloading $name';
  }

  @override
  String get setupModelGeneric => 'model';

  @override
  String get setupProgressStarting => 'Starting…';

  @override
  String setupProgress(
      String phase, String percent, String downloaded, String total) {
    return '$phase · $percent% · $downloaded of $total MB';
  }

  @override
  String get setupCancelDownload => 'Cancel download';

  @override
  String setupInstalled(String name) {
    return '$name is ready';
  }

  @override
  String get setupModelFallbackTitle => 'Model';

  @override
  String get setupInstalledBody =>
      'It is installed and set as your default. Tap Get Started to open chat. The first reply loads the model and can take a moment.';

  @override
  String get setupUnknown => 'unknown';

  @override
  String setupSizeMb(String sizeMb) {
    return '$sizeMb MB';
  }

  @override
  String setupSizeGb(String sizeGb) {
    return '$sizeGb GB';
  }

  @override
  String setupModelSubtitle(String size, String license, String badge) {
    return '$size · $license · $badge, not yet load-tested on this device';
  }

  @override
  String setupDownloadModelTooltip(String name) {
    return 'Download $name';
  }

  @override
  String get setupOtherWays => 'Other ways to start';

  @override
  String get setupOwnServerTitle => 'Use my own Ollama or compatible server';

  @override
  String get setupOwnServerSubtitle => 'Set the address in Privacy and network';

  @override
  String get setupImportGguf => 'Import a GGUF file I already have';

  @override
  String get setupDecideLater => 'Decide later';

  @override
  String get setupDecideLaterSubtitle =>
      'Chat will guide you when you need a model';

  @override
  String setupDownloadFailed(String error) {
    return 'The download did not finish: $error. Nothing was installed; you can retry or pick another model.';
  }

  @override
  String get setupDownload => 'Download';

  @override
  String setupDeviceSummary(
      String totalRam, String freeRam, String freeStorage) {
    return 'This device: $totalRam RAM ($freeRam free), $freeStorage storage free.';
  }

  @override
  String get setupPhaseDownloading => 'Downloading';

  @override
  String get skillDetailsTitle => 'Skill Details';

  @override
  String get skillNotFound => 'Skill not found';

  @override
  String get skillDescription => 'Description';

  @override
  String get skillSource => 'Source';

  @override
  String get skillActive => 'Active & Running';

  @override
  String get skillDisabled => 'Disabled / Paused';

  @override
  String get skillInstructions => 'Skill Instructions';
}
