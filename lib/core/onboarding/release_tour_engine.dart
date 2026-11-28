import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_constants.dart';
import '../../services/storage_service.dart';

/// Persistence boundary for versioned "What's New" spotlight tours.
///
/// Using a tiny interface keeps unit tests lightweight (with an in-memory
/// implementation) while app runtime persists to Hive via [StorageService].
abstract class ReleaseTourStorage {
  Future<String?> getLastSeenVersion();
  Future<void> setLastSeenVersion(String version);
}

/// Default Hive-backed storage implementation using [StorageService].
class StorageReleaseTourStorage implements ReleaseTourStorage {
  StorageReleaseTourStorage(this._storage);

  final StorageService _storage;

  @override
  Future<String?> getLastSeenVersion() async {
    final value = _storage.getSetting(
      AppConstants.lastSeenTourVersionKey,
      defaultValue: null,
    );
    return value?.toString();
  }

  @override
  Future<void> setLastSeenVersion(String version) async {
    await _storage.saveSetting(AppConstants.lastSeenTourVersionKey, version);
  }
}

/// One spotlight step inside a [ReleaseTourDefinition].
@immutable
class ReleaseTourStep {
  const ReleaseTourStep({
    required this.id,
    required this.title,
    required this.description,
    this.targetKey,
    this.icon = LucideIcons.sparkles,
    this.badge,
    this.onBeforeShow,
    this.targetCornerRadius = 18.0,
    this.targetPadding = const EdgeInsets.all(6),
  });

  final String id;
  final String title;
  final String description;
  final GlobalKey? targetKey;
  final IconData icon;
  final String? badge;
  final VoidCallback? onBeforeShow;
  final double targetCornerRadius;
  final EdgeInsets targetPadding;
}

/// Complete tour definition for one app version (e.g., `'1.0.52'`).
@immutable
class ReleaseTourDefinition {
  const ReleaseTourDefinition({
    required this.version,
    required this.headline,
    required this.steps,
  });

  final String version;
  final String headline;
  final List<ReleaseTourStep> steps;
}

/// Manages active step state and version-gated first-launch presentation for
/// "What's New" spotlight tours.
class ReleaseTourController extends ChangeNotifier {
  ReleaseTourController({required ReleaseTourStorage storage})
      : _storage = storage;

  final ReleaseTourStorage _storage;

  ReleaseTourDefinition? _activeTour;
  int _stepIndex = 0;
  bool _isShowing = false;
  bool _markSeenPending = false;

  bool get isShowing => _isShowing;
  ReleaseTourDefinition? get activeTour => _activeTour;
  int get stepIndex => _stepIndex;
  int get stepCount => _activeTour?.steps.length ?? 0;

  ReleaseTourStep? get currentStep {
    if (!_isShowing || _activeTour == null) return null;
    if (_stepIndex < 0 || _stepIndex >= _activeTour!.steps.length) return null;
    return _activeTour!.steps[_stepIndex];
  }

  bool get isFirstStep => _stepIndex <= 0;
  bool get isLastStep =>
      _activeTour != null && _stepIndex >= _activeTour!.steps.length - 1;

  /// Shows [tour] automatically if [tour.version] has not been seen yet.
  Future<bool> maybeStartForVersion(ReleaseTourDefinition tour) async {
    if (tour.steps.isEmpty) return false;
    final lastSeen = await _storage.getLastSeenVersion();
    if (lastSeen == tour.version) {
      return false;
    }
    start(tour, markSeenOnComplete: true);
    return true;
  }

  /// Starts [tour] immediately (used both automatically and for manual replay).
  void start(
    ReleaseTourDefinition tour, {
    bool markSeenOnComplete = true,
  }) {
    if (tour.steps.isEmpty) return;
    _activeTour = tour;
    _stepIndex = 0;
    _isShowing = true;
    _markSeenPending = markSeenOnComplete;
    currentStep?.onBeforeShow?.call();
    notifyListeners();
  }

  void next() {
    if (!_isShowing || _activeTour == null) return;
    if (_stepIndex < _activeTour!.steps.length - 1) {
      _stepIndex += 1;
      currentStep?.onBeforeShow?.call();
      notifyListeners();
    } else {
      unawaited(finish());
    }
  }

  void back() {
    if (!_isShowing || _activeTour == null) return;
    if (_stepIndex > 0) {
      _stepIndex -= 1;
      currentStep?.onBeforeShow?.call();
      notifyListeners();
    }
  }

  Future<void> skip() => finish();

  Future<void> finish() async {
    final completedVersion = _activeTour?.version;
    final shouldPersist = _markSeenPending && completedVersion != null;
    _isShowing = false;
    _activeTour = null;
    _stepIndex = 0;
    _markSeenPending = false;
    notifyListeners();
    if (shouldPersist) {
      await _storage.setLastSeenVersion(completedVersion);
    }
  }
}

/// Central registry mapping release versions (`MAJOR.MINOR.PATCH`) to interactive
/// "What's New" spotlight tours.
///
/// STANDING RELEASE RULE (see `AGENTS.md` Section 3.6):
/// Every future release MUST add a concise tour entry here highlighting only
/// the genuinely new or changed user-facing features for that version.
class ReleaseTourRegistry {
  ReleaseTourRegistry._();

  static ReleaseTourDefinition? forVersion(
    String version, {
    required GlobalKey composerKey,
    required GlobalKey enhanceButtonKey,
    required GlobalKey menuButtonKey,
    GlobalKey? sidebarToolsKey,
    VoidCallback? onOpenSidebar,
    VoidCallback? onCloseSidebar,
  }) {
    final normalized = version.split('+').first.trim();
    switch (normalized) {
      case '1.0.53':
        return ReleaseTourDefinition(
          version: '1.0.53',
          headline: "What's New in v1.0.53",
          steps: [
            ReleaseTourStep(
              id: 'liquid_glass_composer',
              badge: 'v1.0.53',
              icon: LucideIcons.messageSquare,
              title: 'Liquid Glass Workspace',
              description:
                  'Your message bar floats over a frosted translucent layer so messages slide smoothly beneath, with 100% local Sparkles prompt refinement.',
              targetKey: composerKey,
              onBeforeShow: onCloseSidebar,
              targetCornerRadius: 28,
            ),
            ReleaseTourStep(
              id: 'local_prompt_enhance',
              badge: '100% Local',
              icon: LucideIcons.sparkles,
              title: 'Refine Prompts On-Device',
              description:
                  'Tap the sparkles icon before sending to structure your prompt clearly on-device, with one-tap Keep or Revert.',
              targetKey: enhanceButtonKey,
              onBeforeShow: onCloseSidebar,
              targetCornerRadius: 18,
            ),
            ReleaseTourStep(
              id: 'docked_glass_sidebar',
              badge: 'Navigation & OTA',
              icon: LucideIcons.panelLeft,
              title: 'Sidebar & Seamless In-App Updates',
              description:
                  'Open the docked glass drawer for chats, Personas, Tools, and manual GitHub update checks — now with guided install permissions and native APK installation.',
              targetKey: menuButtonKey,
              onBeforeShow: onCloseSidebar,
              targetCornerRadius: 14,
            ),
            ReleaseTourStep(
              id: 'toggles_and_tools',
              badge: 'Tools & Controls',
              icon: LucideIcons.slidersHorizontal,
              title: 'Tactile Toggles & Permissions',
              description:
                  'Manage per-tool policies, phone app connectors, and Liquid Glass switches right inside Tools & Permissions.',
              targetKey: sidebarToolsKey,
              onBeforeShow: onOpenSidebar,
              targetCornerRadius: 16,
            ),
          ],
        );
      case '1.0.52':
        return ReleaseTourDefinition(
          version: '1.0.52',
          headline: "What's New in PocketLLM Lite",
          steps: [
            ReleaseTourStep(
              id: 'liquid_glass_composer',
              badge: 'v1.0.52',
              icon: LucideIcons.messageSquare,
              title: 'Liquid Glass Composer',
              description:
                  'Your message bar now floats over a frosted translucent layer so messages slide smoothly beneath as you read.',
              targetKey: composerKey,
              onBeforeShow: onCloseSidebar,
              targetCornerRadius: 28,
            ),
            ReleaseTourStep(
              id: 'local_prompt_enhance',
              badge: '100% Local',
              icon: LucideIcons.sparkles,
              title: 'Refine Prompts Locally',
              description:
                  'Tap the sparkles icon before sending to structure your prompt clearly on-device, with one-tap Keep or Revert.',
              targetKey: enhanceButtonKey,
              onBeforeShow: onCloseSidebar,
              targetCornerRadius: 18,
            ),
            ReleaseTourStep(
              id: 'docked_glass_sidebar',
              badge: 'Navigation',
              icon: LucideIcons.panelLeft,
              title: 'Docked Glass Workspace',
              description:
                  'Swipe from the left edge or tap here to open chats, Personas, Model Store, Knowledge Base, and Tools in one drawer.',
              targetKey: menuButtonKey,
              onBeforeShow: onCloseSidebar,
              targetCornerRadius: 14,
            ),
            ReleaseTourStep(
              id: 'toggles_tools_and_updates',
              badge: 'Tools & OTA',
              icon: LucideIcons.slidersHorizontal,
              title: 'Toggles, Progress & Updates',
              description:
                  'Settings now feature tactile Liquid Glass switches, model buttons display inline download progress, and Tools & Permissions live right here.',
              targetKey: sidebarToolsKey,
              onBeforeShow: onOpenSidebar,
              targetCornerRadius: 16,
            ),
          ],
        );
      default:
        return null;
    }
  }
}

/// Interactive spotlight overlay paired with [ReleaseTourController].
class ReleaseTourOverlay extends StatefulWidget {
  const ReleaseTourOverlay({
    super.key,
    required this.controller,
  });

  final ReleaseTourController controller;

  @override
  State<ReleaseTourOverlay> createState() => _ReleaseTourOverlayState();
}

class _ReleaseTourOverlayState extends State<ReleaseTourOverlay> {
  Rect? _targetRect;
  String? _lastStepId;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    _scheduleRectMeasure();
  }

  @override
  void didUpdateWidget(covariant ReleaseTourOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _scheduleRectMeasure();
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {});
    _scheduleRectMeasure();
  }

  void _scheduleRectMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.controller.isShowing) return;
      _measureCurrentTarget();
      // Remeasure shortly after any drawer/transition settles (e.g. sidebar open).
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        if (mounted && widget.controller.isShowing) {
          _measureCurrentTarget();
        }
      });
    });
  }

  void _measureCurrentTarget() {
    final step = widget.controller.currentStep;
    if (step == null) return;

    Rect? measured;
    final ctx = step.targetKey?.currentContext;
    if (ctx != null) {
      final renderObj = ctx.findRenderObject();
      if (renderObj is RenderBox && renderObj.hasSize && renderObj.attached) {
        final topLeft = renderObj.localToGlobal(Offset.zero);
        final rect = topLeft & renderObj.size;
        measured = step.targetPadding.inflateRect(rect);
      }
    }

    if (measured != _targetRect || _lastStepId != step.id) {
      setState(() {
        _targetRect = measured;
        _lastStepId = step.id;
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (!controller.isShowing) {
      return const SizedBox.shrink();
    }

    final step = controller.currentStep;
    final tour = controller.activeTour;
    if (step == null || tour == null) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final cutout = _targetRect;

    // Position the tooltip card either below or above the spotlight target so
    // it never covers the highlighted UI element.
    const estimatedCardHeight = 228.0;
    double? cardTop;
    double? cardBottom;

    if (cutout == null) {
      cardTop = (size.height - estimatedCardHeight) * 0.5;
    } else {
      final spaceBelow = size.height - cutout.bottom - mq.padding.bottom;
      final spaceAbove = cutout.top - mq.padding.top;
      if (spaceBelow >= estimatedCardHeight + 20 || spaceBelow >= spaceAbove) {
        cardTop = math.min(
          cutout.bottom + 14.0,
          size.height - estimatedCardHeight - mq.padding.bottom - 12.0,
        );
      } else {
        cardBottom = math.min(
          size.height - cutout.top + 14.0,
          size.height - mq.padding.top - estimatedCardHeight - 12.0,
        );
      }
    }

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Dimmed scrim with rounded spotlight cutout
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: CustomPaint(
                  painter: _SpotlightScrimPainter(
                    cutout: cutout,
                    cornerRadius: step.targetCornerRadius,
                    scrimColor: colors.scrim.withValues(alpha: 0.64),
                    ringColor: colors.primary.withValues(alpha: 0.90),
                  ),
                ),
              ),
            ),

            // Frosted Glass coachmark card
            Positioned(
              left: 16,
              right: 16,
              top: cardTop,
              bottom: cardBottom,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? colors.surfaceContainerHigh
                                  : colors.surface)
                              .withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color:
                                colors.outlineVariant.withValues(alpha: 0.65),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: colors.shadow.withValues(alpha: 0.25),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header: step badge + progress counter + Skip
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: colors.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    step.icon,
                                    size: 18,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tour.headline,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Step ${controller.stepIndex + 1} of ${controller.stepCount}'
                                        '${step.badge != null ? ' · ${step.badge}' : ''}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    controller.skip();
                                  },
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Skip'),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            Text(
                              step.title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.description,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                height: 1.38,
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Dots + Back / Next / Got it
                            Row(
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    controller.stepCount,
                                    (i) {
                                      final active = i == controller.stepIndex;
                                      return AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        margin: const EdgeInsets.only(right: 5),
                                        width: active ? 18 : 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? colors.primary
                                              : colors.outlineVariant,
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const Spacer(),
                                if (!controller.isFirstStep) ...[
                                  TextButton(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      controller.back();
                                    },
                                    child: const Text('Back'),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                FilledButton(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    controller.next();
                                  },
                                  child: Text(
                                    controller.isLastStep ? 'Got it' : 'Next',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  _SpotlightScrimPainter({
    required this.cutout,
    required this.cornerRadius,
    required this.scrimColor,
    required this.ringColor,
  });

  final Rect? cutout;
  final double cornerRadius;
  final Color scrimColor;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    if (cutout == null) {
      canvas.drawPath(fullPath, Paint()..color = scrimColor);
      return;
    }

    final rrect = RRect.fromRectAndRadius(
      cutout!,
      Radius.circular(cornerRadius),
    );
    final holePath = Path()..addRRect(rrect);
    final combined = Path.combine(PathOperation.difference, fullPath, holePath);

    canvas.drawPath(combined, Paint()..color = scrimColor);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = ringColor;
    canvas.drawRRect(rrect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) {
    return oldDelegate.cutout != cutout ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.scrimColor != scrimColor ||
        oldDelegate.ringColor != ringColor;
  }
}
