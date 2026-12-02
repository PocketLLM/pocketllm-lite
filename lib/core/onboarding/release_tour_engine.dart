import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../services/storage_service.dart';

/// Storage abstraction so the app can plug in Hive, SharedPreferences, or SQLite
/// without introducing any new package dependencies.
abstract class ReleaseTourStorage {
  Future<String?> getLastSeenTourVersion();
  Future<void> setLastSeenTourVersion(String version);
}

/// Default Hive-backed storage implementation using [StorageService].
class StorageReleaseTourStorage implements ReleaseTourStorage {
  StorageReleaseTourStorage(this._storage);

  final StorageService _storage;

  @override
  Future<String?> getLastSeenTourVersion() async {
    final value = _storage.getSetting(
      AppConstants.lastSeenTourVersionKey,
      defaultValue: null,
    );
    return value?.toString();
  }

  @override
  Future<void> setLastSeenTourVersion(String version) async {
    await _storage.saveSetting(AppConstants.lastSeenTourVersionKey, version);
  }
}

/// One spotlight step inside a release's guided "What's New" walkthrough.
class ReleaseTourStep {
  const ReleaseTourStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.tip,
    this.spotlightPadding = 6.0,
    this.spotlightRadius = 16.0,
    this.onBeforeEnter,
    this.settleDelay = const Duration(milliseconds: 90),
  });

  /// `GlobalKey` attached to the widget to highlight.
  final GlobalKey targetKey;

  final String title;
  final String description;

  /// Optional concise "how to use it" tip card inside the coachmark.
  final String? tip;

  final double spotlightPadding;
  final double spotlightRadius;

  /// Optional hook run before measuring [targetKey] (e.g. open/close sidebar).
  final FutureOr<void> Function()? onBeforeEnter;

  /// Delay after [onBeforeEnter] so drawer/sheet animations finish before measuring.
  final Duration settleDelay;
}

/// Controls how a release's "What's New" announcement is presented.
///
/// - [notification]: A lightweight, non-blocking floating Liquid Glass banner
///   that informs the user what changed without dimming the screen or forcing
///   a multi-step guided walkthrough.
/// - [spotlightTour]: Multi-step spotlight cutout walkthrough for major UI
///   reorganizations where step-by-step callouts are explicitly needed.
enum ReleasePresentationMode { notification, spotlightTour }

/// Release-scoped collection of tour steps keyed by app semantic version.
class ReleaseTourDefinition {
  const ReleaseTourDefinition({
    required this.version,
    required this.badgeLabel,
    required this.steps,
    this.presentationMode = ReleasePresentationMode.spotlightTour,
    this.notificationTitle,
    this.notificationSummary,
  });

  /// Semantic version key (e.g. `'1.0.54'`). Bumping this triggers a fresh once-only announcement.
  final String version;
  final String badgeLabel;
  final List<ReleaseTourStep> steps;
  final ReleasePresentationMode presentationMode;
  final String? notificationTitle;
  final String? notificationSummary;
}

/// Central registry mapping release versions (`MAJOR.MINOR.PATCH`) to interactive
/// "What's New" spotlight tours.
///
/// STANDING RELEASE RULE (see `AGENTS.md` Section 3.6):
/// Whenever you ship a new release (e.g. `'1.0.55'`), register a new entry here
/// highlighting only the genuinely new or changed user-facing features for that
/// version — nothing else in the chat screen needs to change.
class ReleaseTourRegistry {
  ReleaseTourRegistry._();

  static Map<String, ReleaseTourDefinition> buildReleases({
    required GlobalKey composerKey,
    required GlobalKey enhanceButtonKey,
    required GlobalKey menuButtonKey,
    required GlobalKey sidebarToolsKey,
    GlobalKey? modelPickerKey,
    VoidCallback? onOpenSidebar,
    VoidCallback? onCloseSidebar,
  }) {
    return {
      '1.0.66': ReleaseTourDefinition(
        version: '1.0.66',
        badgeLabel: "What's New · v1.0.66",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'Code Mode Fixes',
        notificationSummary:
            'Tool calls written inside reasoning now run, the terminal is readable in dark theme, and Back after pairing returns to chat.',
        steps: [
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Code mode fixes',
            description:
                'Coding tasks reach their approval cards even when a small model writes the tool call inside its reasoning. The terminal stays dark in both themes.',
            tip: 'The speed figure under a reply now includes reasoning.',
            spotlightRadius: 16,
            onBeforeEnter: onOpenSidebar,
          ),
        ],
      ),
      '1.0.65': ReleaseTourDefinition(
        version: '1.0.65',
        badgeLabel: "What's New · v1.0.65",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'Blorple Code & Multi-Terminal Bridge',
        notificationSummary:
            'Dedicated Code mode in the sidebar, Termux & Android Linux (AVF) 127.0.0.1 bridge pairing, multi-shell terminals, live Background Tasks, and 5 permission modes.',
        steps: [
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Code Mode & Background Tasks',
            description:
                'Open Code from the sidebar to connect Termux or Android Linux (AVF), run local coding agents with five permission modes, manage independent terminals, and track background tasks.',
            tip:
                'Use + New terminal anytime to open your own shell beside an agent.',
            spotlightRadius: 16,
            onBeforeEnter: onOpenSidebar,
          ),
        ],
      ),
      '1.0.64': ReleaseTourDefinition(
        version: '1.0.64',
        badgeLabel: "What's New · v1.0.64",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'Cleaner Screens',
        notificationSummary:
            'Titles only across Settings, Connectors, Model Store and sheets. MCP tool servers live in Connectors › Tools.',
        steps: [
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Cleaner screens',
            description:
                'Rows, sheets and dialogs are title-only now. Settings › Connectors › Tools lists web search, MCP tool servers and the fast tool router in one place.',
            tip:
                'Connect an MCP server to add its tools to the same confirmed-tool list.',
            spotlightRadius: 16,
            onBeforeEnter: onOpenSidebar,
          ),
        ],
      ),
      '1.0.63': ReleaseTourDefinition(
        version: '1.0.63',
        badgeLabel: "What's New · v1.0.63",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'LiteRT-LM, Studio, Translator & Glass Polish',
        notificationSummary:
            'LiteRT-LM runtime, Image Studio, offline ML Kit Translator, inline message edit, dynamic model-fit warnings, and Liquid Glass sheets everywhere.',
        steps: [
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'LiteRT-LM, Image Studio & Offline Translator',
            description:
                'Open Model Store from the sidebar to pull GGUF, LiteRT-LM, Stable Diffusion, neural TTS, and background-removal models with device-aware RAM checks.',
            tip:
                'Tap any user message to edit it inline in the composer; the chat lifts automatically above the keyboard.',
            spotlightRadius: 16,
            onBeforeEnter: onOpenSidebar,
          ),
        ],
      ),
      '1.0.62': ReleaseTourDefinition(
        version: '1.0.62',
        badgeLabel: "What's New · v1.0.62",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'Liquid Glass Settings',
        notificationSummary:
            'Every Settings page now has the floating Liquid Glass top bar, with lists scrolling softly beneath it.',
        steps: [
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: 'Liquid Glass Across Settings',
            description:
                'Open Settings from this menu: every page there, from Prompts to Profile and Models, now has the same floating frosted top bar as Connectors, and lists scroll under it.',
            tip: 'All buttons are where they were; only the look changed.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
        ],
      ),
      '1.0.61': ReleaseTourDefinition(
        version: '1.0.61',
        badgeLabel: "What's New · v1.0.61",
        steps: [
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'Faster, More Focused Replies',
            description:
                'Simple messages like "hello" now get an instant answer: no tools, no document search and no long thinking. Reasoning models think only for harder questions, and never so long that the answer is lost.',
            tip:
                'Tools are offered only when your message asks for them, such as a timer, a calculation or a web search.',
            spotlightRadius: 24,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'The Chat Follows Along',
            description:
                'While a reply streams in, the chat keeps it in view as long as you are near the bottom. Scroll up to read and it stays put; scroll back down and it follows again. The down-arrow button is gone.',
            tip:
                'Sending a message always brings you back to the latest reply.',
            spotlightRadius: 24,
            onBeforeEnter: onCloseSidebar,
          ),
        ],
      ),
      '1.0.60': ReleaseTourDefinition(
        version: '1.0.60',
        badgeLabel: "What's New · v1.0.60",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'Terms of Service & a Full Website',
        notificationSummary:
            'Settings now has the Terms of Service, and the privacy policy lists every web search provider. Docs, FAQ and comparisons live at www.blorple.app.',
        steps: [
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: 'Terms of Service in Settings',
            description:
                'Settings › Terms of Service explains in plain words that Blorple is free, open source and provided as is, and who is responsible for models, providers and AI output. The privacy policy now names every web search provider.',
            tip:
                'The full privacy policy, terms, FAQ, docs and comparison guides are on www.blorple.app.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
        ],
      ),
      '1.0.59': ReleaseTourDefinition(
        version: '1.0.59',
        badgeLabel: "What's New · v1.0.59",
        steps: [
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'Web Search That Works Without a Key',
            description:
                'Turn on web search from the + button and pick the search the model uses. DuckDuckGo and Wikipedia work right away; add Tavily, Brave, Exa, TinyFish or your own SearXNG server for better results.',
            tip:
                'If one search fails or hits its limit, Blorple moves to the next one automatically.',
            spotlightRadius: 24,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Tools & Permissions Is Now Connectors',
            description:
                'Connectors keeps your tools and app permissions in two tabs, and lists every search provider with its logo, key, test button and MCP servers.',
            tip:
                'Open Connectors › Tools › Search behaviour to run a test search and see which provider answered.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
        ],
      ),
      '1.0.58': ReleaseTourDefinition(
        version: '1.0.58',
        badgeLabel: "What's New · v1.0.58",
        presentationMode: ReleasePresentationMode.notification,
        notificationTitle: 'Cinematic Onboarding, Live Shark & 4-Path Setup',
        notificationSummary:
            'Tap Set up a model above for 1-tap GGUF weights, Ollama, or OpenAI servers — and tap open water to play with the ASCII shark.',
        steps: [
          ReleaseTourStep(
            targetKey: modelPickerKey ?? menuButtonKey,
            title: '4-Path Liquid Glass Model Setup & Live Shark',
            description:
                'Tap the top model pill to download verified llama.cpp starter models inline, connect Local Ollama, link an OpenAI-compatible server, or import a .gguf file — while an interactive ASCII shark swims beneath empty chats.',
            tip:
                'Tap open water to attract the shark, or tap the shark directly for a burst-dart and bubble spray.',
            spotlightRadius: 20,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: '5-Act 3D Morphing Onboarding & Shark Dive',
            description:
                'First launch now plays a 1,280-point 3D ASCII/Bitmap morphing story (Globe Core, Offline Vault, Connected Apps, Rainbow Voice Wave, and Shark Dive) across Bitmap Light and Ocean Dark themes.',
            tip:
                'Open Sidebar -> More -> Replay Onboarding anytime to revisit the 5-act experience.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
        ],
      ),
      '1.0.57': ReleaseTourDefinition(
        version: '1.0.57',
        badgeLabel: "What's New · v1.0.57",
        steps: [
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: 'Sidebar Opens Without Errors',
            description:
                'The docked workspace sidebar now draws on its own Material surface, so opening it no longer throws missing-Material errors or the huge horizontal overflow that followed.',
            tip:
                'Tap the menu button any time — frosted glass, parallax, and swipe-to-close are unchanged.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'History, Filters & Pins Render Cleanly',
            description:
                'Recent Chats, the All/Pinned filters, header search, and the profile footer all render and respond normally inside the sidebar again.',
            tip:
                'Open Recent Chats to browse, pin, or search your saved conversations.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
        ],
      ),
      '1.0.56': ReleaseTourDefinition(
        version: '1.0.56',
        badgeLabel: "What's New · v1.0.56",
        steps: [
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'Tools Ready Out of the Box',
            description:
                'On-device tools (Calculator, Calendar, Contacts, Notes, Reminders, SMS & Email drafts) are now enabled automatically in every new chat.',
            tip:
                'Just ask naturally — e.g. "Calculate 18% of 2450" or "Create a calendar event tomorrow at 3 PM".',
            spotlightRadius: 26,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Smoother Multi-Format Tool Calling',
            description:
                'Local GGUF models now parse Llama, Qwen, Hermes, and JSON-string tool calls with automatic argument normalization and interactive confirmation cards.',
            tip:
                'Customize per-tool Auto-run, Ask first, or App Permissions here anytime.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
          ReleaseTourStep(
            targetKey: modelPickerKey ?? menuButtonKey,
            title: 'Switch Any Installed GGUF Instantly',
            description:
                'All downloaded starter and Hugging Face GGUF models appear right in the top picker and work seamlessly with on-device tools.',
            spotlightRadius: 18,
            onBeforeEnter: onCloseSidebar,
          ),
        ],
      ),
      '1.0.55': ReleaseTourDefinition(
        version: '1.0.55',
        badgeLabel: "What's New · v1.0.55",
        steps: [
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'Cleaner Liquid Glass Composer',
            description:
                'Prompt Improve moved cleanly into the + menu, keeping your message bar uncluttered while preserving prism review animations.',
            tip: 'Tap + -> Improve to refine any draft locally before sending.',
            spotlightRadius: 26,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: 'Upgraded Workspace Sidebar',
            description:
                'Branded with the Blorple logo, one-tap Check for Updates, tappable Recent Chats history, and a minimal profile footer.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Pocket Design System & Tool Cards',
            description:
                'Frosted pill switchers, precision sliders, and interactive color-jacketed tool cards across Settings and Chat.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
        ],
      ),
      '1.0.54': ReleaseTourDefinition(
        version: '1.0.54',
        badgeLabel: "What's New · v1.0.54",
        steps: [
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'Zero-Haze Liquid Glass Composer',
            description:
                'Translucent composer with a crisp 1px specular lip, gentle focus lift, and 3-layer prismatic optics during prompt refinement.',
            spotlightRadius: 26,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: enhanceButtonKey,
            title: 'Accept & Reject Prompt Review',
            description:
                'Compare local prompt refinements right inside the composer before sending.',
            spotlightRadius: 22,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: 'Docked Frosted Sidebar',
            description:
                'Swipe from the left edge for parallax frosted navigation, header search, and pinned chats.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Animated Spotlight Tour Engine',
            description:
                'Replay any release tour from the sidebar More menu whenever you want a quick refresher.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
        ],
      ),
      '1.0.53': ReleaseTourDefinition(
        version: '1.0.53',
        badgeLabel: "What's New · v1.0.53",
        steps: [
          ReleaseTourStep(
            targetKey: menuButtonKey,
            title: 'Native In-App APK Installer',
            description:
                'GitHub updates now verify SHA-256 checksums and launch Android Package Installer directly with automatic permission resume.',
            spotlightRadius: 14,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Cached Verified APK Retry',
            description:
                'If you grant install permissions or dismiss the installer, Blorple reuses the verified APK without re-downloading.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
        ],
      ),
      '1.0.52': ReleaseTourDefinition(
        version: '1.0.52',
        badgeLabel: "What's New · v1.0.52",
        steps: [
          ReleaseTourStep(
            targetKey: composerKey,
            title: 'Floating Glass Chat Experience',
            description:
                'Messages glide beneath a floating glass input bar with tap-to-focus bubble actions for quick Copy, Star, and Edit.',
            spotlightRadius: 26,
            onBeforeEnter: onCloseSidebar,
          ),
          ReleaseTourStep(
            targetKey: sidebarToolsKey,
            title: 'Liquid Glass Physics Toggles',
            description:
                'Every switch across Blorple now uses a 4-oscillator Liquid Glass toggle engine with tactile drag and automatic rest sleep.',
            spotlightRadius: 20,
            onBeforeEnter: onOpenSidebar,
            settleDelay: const Duration(milliseconds: 360),
          ),
        ],
      ),
    };
  }
}

/// Manages once-per-update tour triggering, Back/Next/Skip navigation, and persistence.
class ReleaseTourController extends ChangeNotifier {
  ReleaseTourController({
    required this.storage,
    required Map<String, ReleaseTourDefinition> releases,
    this.onCompleteOrSkip,
  }) : _releases = releases;

  final ReleaseTourStorage storage;
  final Map<String, ReleaseTourDefinition> _releases;
  final VoidCallback? onCompleteOrSkip;

  ReleaseTourDefinition? _activeRelease;
  int _stepIndex = 0;
  bool _isVisible = false;
  Rect? _currentTargetRect;

  bool get isVisible => _isVisible && _activeRelease != null;
  bool get isBlockingOverlay =>
      isVisible &&
      _activeRelease!.presentationMode == ReleasePresentationMode.spotlightTour;
  ReleaseTourDefinition? get activeRelease => _activeRelease;
  int get stepIndex => _stepIndex;
  int get totalSteps => _activeRelease?.steps.length ?? 0;
  ReleaseTourStep? get currentStep => (isVisible && _stepIndex < totalSteps)
      ? _activeRelease!.steps[_stepIndex]
      : null;
  Rect? get currentTargetRect => _currentTargetRect;

  /// Call once after the first frame of the main chat screen.
  /// Automatically shows the tour ONLY if [currentAppVersion] has a registered
  /// tour and differs from the persisted `last_seen_tour_version`.
  Future<void> maybeStartForVersion(String currentAppVersion) async {
    final normalized = currentAppVersion.split('+').first.trim();
    final def = _releases[normalized];
    if (def == null || def.steps.isEmpty) return;

    final lastSeen = await storage.getLastSeenTourVersion();
    if (lastSeen == normalized) return;

    await startTour(normalized, force: true);
  }

  /// Launches a specific release tour (used for auto-launch or manual "What's New" replay).
  Future<void> startTour(String version, {bool force = false}) async {
    final normalized = version.split('+').first.trim();
    final def = _releases[normalized];
    if (def == null || def.steps.isEmpty) return;

    if (!force) {
      final lastSeen = await storage.getLastSeenTourVersion();
      if (lastSeen == normalized) return;
    }

    _activeRelease = def;
    _stepIndex = 0;
    _isVisible = true;
    notifyListeners();
    if (def.presentationMode == ReleasePresentationMode.notification) {
      return;
    }
    await _prepareAndMeasureCurrentStep();
  }

  Future<void> next() async {
    if (!isVisible) return;
    HapticFeedback.selectionClick();
    if (_stepIndex + 1 < totalSteps) {
      _stepIndex++;
      notifyListeners();
      await _prepareAndMeasureCurrentStep();
    } else {
      await finish();
    }
  }

  Future<void> back() async {
    if (!isVisible || _stepIndex == 0) return;
    HapticFeedback.selectionClick();
    _stepIndex--;
    notifyListeners();
    await _prepareAndMeasureCurrentStep();
  }

  Future<void> skip() => finish();

  Future<void> finish() async {
    if (!_isVisible) return;
    final seenVersion = _activeRelease?.version;
    _isVisible = false;
    _currentTargetRect = null;
    notifyListeners();

    if (seenVersion != null) {
      await storage.setLastSeenTourVersion(seenVersion);
    }
    onCompleteOrSkip?.call();
  }

  /// Re-measures the current target rect (called on layout/orientation changes).
  void remeasure(GlobalKey overlayRootKey) {
    final step = currentStep;
    if (step == null) return;
    final rect = _computeTargetRect(step, overlayRootKey);
    if (rect != null && rect != _currentTargetRect) {
      _currentTargetRect = rect;
      notifyListeners();
    }
  }

  GlobalKey? _overlayRootKey;

  void _attachOverlayKey(GlobalKey key) {
    _overlayRootKey = key;
  }

  Future<void> _prepareAndMeasureCurrentStep() async {
    final step = currentStep;
    if (step == null) return;

    if (step.onBeforeEnter != null) {
      await step.onBeforeEnter!();
    }
    if (step.settleDelay > Duration.zero) {
      await Future<void>.delayed(step.settleDelay);
    }
    if (!isVisible) return;

    final isOverlayMounted = _overlayRootKey?.currentContext != null;
    final rect = _computeTargetRect(step, _overlayRootKey);
    if (isOverlayMounted && rect == null && _stepIndex + 1 < totalSteps) {
      // Gracefully skip an unmounted target instead of trapping the user
      _stepIndex++;
      notifyListeners();
      await _prepareAndMeasureCurrentStep();
      return;
    }

    _currentTargetRect = rect;
    notifyListeners();
  }

  Rect? _computeTargetRect(ReleaseTourStep step, GlobalKey? rootKey) {
    final targetCtx = step.targetKey.currentContext;
    if (targetCtx == null) return null;
    final targetBox = targetCtx.findRenderObject() as RenderBox?;
    if (targetBox == null || !targetBox.attached || !targetBox.hasSize) {
      return null;
    }

    final rootBox = rootKey?.currentContext?.findRenderObject() as RenderBox?;
    final topLeft = rootBox != null
        ? targetBox.localToGlobal(Offset.zero, ancestor: rootBox)
        : targetBox.localToGlobal(Offset.zero);
    return (topLeft & targetBox.size).inflate(step.spotlightPadding);
  }
}

/// Full-screen spotlight overlay + smartly positioned glass coachmark card.
/// Wrap the Chat Screen (outside `LiquidGlassSidebarScaffold`) with this widget.
class ReleaseTourOverlay extends StatefulWidget {
  const ReleaseTourOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  final ReleaseTourController controller;
  final Widget child;

  @override
  State<ReleaseTourOverlay> createState() => _ReleaseTourOverlayState();
}

class _ReleaseTourOverlayState extends State<ReleaseTourOverlay> {
  final GlobalKey _rootKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.controller._attachOverlayKey(_rootKey);
  }

  @override
  void didUpdateWidget(covariant ReleaseTourOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.controller._attachOverlayKey(_rootKey);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: _rootKey,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final ctrl = widget.controller;
            if (!ctrl.isVisible || ctrl.currentStep == null) {
              return const SizedBox.shrink();
            }

            if (ctrl.activeRelease!.presentationMode ==
                ReleasePresentationMode.notification) {
              return _ReleaseNotificationBanner(
                release: ctrl.activeRelease!,
                onDismiss: () {
                  HapticFeedback.selectionClick();
                  unawaited(ctrl.finish());
                },
              );
            }

            final step = ctrl.currentStep!;
            final mq = MediaQuery.of(context);
            final size = mq.size;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final targetRect = ctrl.currentTargetRect ??
                Rect.fromCenter(
                  center: Offset(size.width * 0.5, size.height * 0.45),
                  width: 60,
                  height: 60,
                );

            final cardWidth = (size.width - 32.0).clamp(260.0, 336.0);
            const estimatedCardH = 205.0;
            final spaceBelow =
                size.height - targetRect.bottom - mq.padding.bottom - 18.0;
            final placeAbove = spaceBelow < estimatedCardH + 20.0 &&
                targetRect.top > estimatedCardH + mq.padding.top + 20.0;

            final cardLeft = (targetRect.center.dx - cardWidth * 0.5)
                .clamp(16.0, size.width - cardWidth - 16.0);

            final cardBg =
                isDark ? const Color(0xEB1C1A28) : const Color(0xF0FFFFFF);
            final cardBorder =
                isDark ? const Color(0x24FFFFFF) : const Color(0x1C11101A);
            final strongFg =
                isDark ? const Color(0xFFF6F5FB) : const Color(0xFF11101A);
            final mutedFg =
                isDark ? const Color(0xFF9A96AA) : const Color(0xFF646277);
            final badgeBg =
                isDark ? const Color(0x33818CF8) : const Color(0x1F6366F1);
            final badgeFg =
                isDark ? const Color(0xFFC7D2FE) : const Color(0xFF4F46E5);

            return Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: Stack(
                  children: [
                    // 1. Animated Dimmed Spotlight Cutout
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {},
                        child: TweenAnimationBuilder<Rect?>(
                          tween: RectTween(end: targetRect),
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          builder: (context, animatedRect, _) {
                            final r = animatedRect ?? targetRect;
                            return CustomPaint(
                              painter: _SpotlightMaskPainter(
                                cutoutRect: r,
                                radius: step.spotlightRadius,
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // 2. Smartly Positioned Liquid Glass Coachmark Card
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      left: cardLeft,
                      top: placeAbove
                          ? null
                          : (targetRect.bottom + 14.0).clamp(
                              mq.padding.top + 16.0,
                              size.height - estimatedCardH - 16.0,
                            ),
                      bottom: placeAbove
                          ? (size.height - targetRect.top + 14.0).clamp(
                              mq.padding.bottom + 16.0,
                              size.height - estimatedCardH - 16.0,
                            )
                          : null,
                      width: cardWidth,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(17, 15, 17, 14),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: cardBorder, width: 1.0),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x70000000),
                                  blurRadius: 42,
                                  offset: Offset(0, 18),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badgeBg,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '${ctrl.activeRelease!.badgeLabel} · ${ctrl.stepIndex + 1}/${ctrl.totalSteps}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.8,
                                            fontWeight: FontWeight.w600,
                                            color: badgeFg,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () {
                                        unawaited(ctrl.skip());
                                      },
                                      style: TextButton.styleFrom(
                                        minimumSize: Size.zero,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        'Skip',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: mutedFg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  step.title,
                                  style: TextStyle(
                                    fontSize: 15.2,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                    color: strongFg,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  step.description,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.46,
                                    color: mutedFg,
                                  ),
                                ),
                                if (step.tip != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0x12FFFFFF)
                                          : const Color(0x0D11101A),
                                      borderRadius: BorderRadius.circular(11),
                                      border: Border.all(
                                        color: isDark
                                            ? const Color(0x14FFFFFF)
                                            : const Color(0x1211101A),
                                      ),
                                    ),
                                    child: Text(
                                      step.tip!,
                                      style: TextStyle(
                                        fontSize: 11.8,
                                        height: 1.4,
                                        color: strongFg.withValues(alpha: 0.90),
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        for (int i = 0;
                                            i < ctrl.totalSteps;
                                            i++)
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            margin:
                                                const EdgeInsets.only(right: 5),
                                            width: i == ctrl.stepIndex ? 18 : 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              color: i == ctrl.stepIndex
                                                  ? const Color(0xFF818CF8)
                                                  : mutedFg.withValues(
                                                      alpha: 0.30,
                                                    ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        if (ctrl.stepIndex > 0) ...[
                                          OutlinedButton(
                                            onPressed: () {
                                              unawaited(ctrl.back());
                                            },
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 32),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 13,
                                              ),
                                              shape: const StadiumBorder(),
                                              side: BorderSide(
                                                color: cardBorder,
                                              ),
                                              foregroundColor: strongFg,
                                            ),
                                            child: const Text(
                                              'Back',
                                              style: TextStyle(fontSize: 12.2),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                        FilledButton(
                                          onPressed: () {
                                            unawaited(ctrl.next());
                                          },
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(0, 32),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 15,
                                            ),
                                            shape: const StadiumBorder(),
                                            backgroundColor:
                                                const Color(0xFF6366F1),
                                            foregroundColor: Colors.white,
                                          ),
                                          child: Text(
                                            ctrl.stepIndex ==
                                                    ctrl.totalSteps - 1
                                                ? 'Got it'
                                                : 'Next',
                                            style: const TextStyle(
                                              fontSize: 12.2,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SpotlightMaskPainter extends CustomPainter {
  const _SpotlightMaskPainter({
    required this.cutoutRect,
    required this.radius,
  });

  final Rect cutoutRect;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final holeRRect =
        RRect.fromRectAndRadius(cutoutRect, Radius.circular(radius));
    final holePath = Path()..addRRect(holeRRect);
    final overlayPath =
        Path.combine(PathOperation.difference, fullPath, holePath);

    canvas.drawPath(
      overlayPath,
      Paint()..color = const Color(0xB305040C),
    );

    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..color = const Color(0x38818CF8)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    canvas.drawRRect(holeRRect, haloPaint);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..color = const Color(0xEB818CF8);
    canvas.drawRRect(holeRRect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightMaskPainter old) =>
      old.cutoutRect != cutoutRect || old.radius != radius;
}

/// Non-blocking floating Liquid Glass "What's New" notification banner.
///
/// Slides in cleanly beneath the top bar without dimming the screen or
/// interrupting the live shark canvas or chat interactions.
class _ReleaseNotificationBanner extends StatelessWidget {
  const _ReleaseNotificationBanner({
    required this.release,
    required this.onDismiss,
  });

  final ReleaseTourDefinition release;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final title = release.notificationTitle ??
        (release.steps.isNotEmpty
            ? release.steps.first.title
            : release.badgeLabel);
    final summary = release.notificationSummary ??
        (release.steps.isNotEmpty ? release.steps.first.description : '');

    return Positioned(
      top: mq.padding.top + 64,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) {
              return Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, (1.0 - t) * -14.0),
                  child: child,
                ),
              );
            },
            child: Dismissible(
              key: ValueKey<String>('release_notif_${release.version}'),
              direction: DismissDirection.up,
              onDismissed: (_) => onDismiss(),
              child: Material(
                type: MaterialType.transparency,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(15, 12, 10, 13),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh
                            .withValues(alpha: isDark ? 0.88 : 0.94),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colorScheme.outlineVariant
                              .withValues(alpha: isDark ? 0.45 : 0.65),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: colorScheme.shadow
                                .withValues(alpha: isDark ? 0.42 : 0.14),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primaryContainer
                                        .withValues(
                                            alpha: isDark ? 0.72 : 0.85),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    release.badgeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.6,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 13.8,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                if (summary.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    summary,
                                    style: TextStyle(
                                      fontSize: 12.2,
                                      height: 1.38,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: onDismiss,
                            tooltip: 'Dismiss',
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
