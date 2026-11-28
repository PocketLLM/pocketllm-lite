import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Lifecycle states for the local prompt enhancement action inside the composer.
enum PromptEnhanceState {
  idle,
  enhancing,
  reviewing,
}

/// Floating Liquid Glass composer shell for the PocketLLM chat input bar.
///
/// Key visual guarantees:
/// - **Zero idle edge glow:** The prismatic shimmer rim and wave overlay stay
///   at opacity `0.0` while `enhanceState == PromptEnhanceState.idle`. They
///   animate strictly while enhancing or awaiting Accept/Reject.
/// - **Non-intrusive action slots:** Preserves the exact existing `leadingActions`
///   (`+`, Voice Mic / DictationDune) and `trailingAction` (Send / Stop / Voice
///   Conversation button) without altering their behavior.
/// - **Theme-pure glass:** Uses Material 3 `colorScheme` tokens so light mode
///   renders bright translucent crystal glass and dark mode renders deep smoked
///   glass with crisp `outlineVariant` borders.
class LiquidGlassComposerShell extends StatefulWidget {
  const LiquidGlassComposerShell({
    super.key,
    required this.inputChild,
    required this.leadingActions,
    required this.trailingAction,
    this.topBanner,
    this.enhanceState = PromptEnhanceState.idle,
    this.canEnhance = true,
    this.onEnhanceTap,
    this.onAcceptEnhance,
    this.onRejectEnhance,
    this.enhanceButtonKey,
    this.composerKey,
    this.footerNote,
    this.borderRadius = 28.0,
    this.maxWidth = 760.0,
  });

  final Widget inputChild;
  final List<Widget> leadingActions;
  final Widget trailingAction;
  final Widget? topBanner;
  final PromptEnhanceState enhanceState;
  final bool canEnhance;
  final VoidCallback? onEnhanceTap;
  final VoidCallback? onAcceptEnhance;
  final VoidCallback? onRejectEnhance;
  final Key? enhanceButtonKey;
  final Key? composerKey;
  final Widget? footerNote;
  final double borderRadius;
  final double maxWidth;

  @override
  State<LiquidGlassComposerShell> createState() =>
      _LiquidGlassComposerShellState();
}

class _LiquidGlassComposerShellState extends State<LiquidGlassComposerShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerController;

  bool get _isEnhanceActive => widget.enhanceState != PromptEnhanceState.idle;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (_isEnhanceActive) {
      _shimmerController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LiquidGlassComposerShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isEnhanceActive && !_shimmerController.isAnimating) {
      _shimmerController.repeat();
    } else if (!_isEnhanceActive && _shimmerController.isAnimating) {
      _shimmerController.stop();
      _shimmerController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final glassFill = isDark
        ? colors.surfaceContainerHigh.withValues(alpha: 0.78)
        : colors.surface.withValues(alpha: 0.84);
    final innerTint = isDark
        ? colors.surfaceContainerHighest.withValues(alpha: 0.34)
        : colors.surfaceContainerLow.withValues(alpha: 0.56);
    final restBorder = colors.outlineVariant.withValues(
      alpha: isDark ? 0.42 : 0.65,
    );

    final radius = BorderRadius.circular(widget.borderRadius);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated review bar when local enhancement finishes
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: widget.enhanceState == PromptEnhanceState.reviewing
                    ? Padding(
                        key: const ValueKey('enhance_review_bar'),
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _EnhanceReviewBar(
                          onAccept: widget.onAcceptEnhance,
                          onReject: widget.onRejectEnhance,
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey('no_review_bar')),
              ),

              // Main Liquid Glass capsule
              Container(
                key: widget.composerKey,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadow.withValues(
                        alpha: isDark ? 0.36 : 0.12,
                      ),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: AnimatedBuilder(
                      animation: _shimmerController,
                      builder: (context, child) {
                        final shimmerPhase =
                            disableAnimations ? 0.25 : _shimmerController.value;
                        return CustomPaint(
                          foregroundPainter: _EnhancePrismBorderPainter(
                            progress: shimmerPhase,
                            active: _isEnhanceActive,
                            isReviewing: widget.enhanceState ==
                                PromptEnhanceState.reviewing,
                            borderRadius: widget.borderRadius,
                            primary: colors.primary,
                            secondary: colors.secondary,
                            tertiary: colors.tertiary,
                            restBorderColor: restBorder,
                          ),
                          child: child,
                        );
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [glassFill, innerTint],
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.topBanner != null) widget.topBanner!,

                            // TextField / DictationDune area
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                              child: widget.inputChild,
                            ),

                            // Bottom controls toolbar
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
                              child: Row(
                                children: [
                                  ...widget.leadingActions,
                                  if (widget.onEnhanceTap != null) ...[
                                    const SizedBox(width: 2),
                                    LiquidGlassEnhanceButton(
                                      key: widget.enhanceButtonKey,
                                      state: widget.enhanceState,
                                      enabled: widget.canEnhance,
                                      onPressed: widget.onEnhanceTap,
                                    ),
                                  ],
                                  const Spacer(),
                                  widget.trailingAction,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              if (widget.footerNote != null) ...[
                const SizedBox(height: 6),
                widget.footerNote!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive Sparkles enhance trigger inside the composer toolbar.
class LiquidGlassEnhanceButton extends StatelessWidget {
  const LiquidGlassEnhanceButton({
    super.key,
    required this.state,
    required this.enabled,
    this.onPressed,
  });

  final PromptEnhanceState state;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isBusy = state == PromptEnhanceState.enhancing;
    final isReviewing = state == PromptEnhanceState.reviewing;
    final isHighlighted = isBusy || isReviewing;

    return Tooltip(
      message: isBusy
          ? 'Refining prompt locally…'
          : isReviewing
              ? 'Review enhanced prompt'
              : 'Enhance prompt locally',
      child: Material(
        color: isHighlighted
            ? colors.primaryContainer.withValues(alpha: 0.72)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: (enabled && !isBusy)
              ? () {
                  HapticFeedback.selectionClick();
                  onPressed?.call();
                }
              : null,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: isBusy
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.primary,
                      ),
                    )
                  : Icon(
                      LucideIcons.sparkles,
                      size: 19,
                      color: !enabled
                          ? colors.onSurfaceVariant.withValues(alpha: 0.35)
                          : isHighlighted
                              ? colors.primary
                              : colors.onSurfaceVariant,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EnhanceReviewBar extends StatelessWidget {
  const _EnhanceReviewBar({
    this.onAccept,
    this.onReject,
  });

  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: (isDark
                    ? colors.surfaceContainerHigh
                    : colors.surfaceContainerLow)
                .withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.primary.withValues(alpha: 0.38),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.sparkles, size: 15, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Prompt refined locally',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onReject?.call();
                },
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: colors.onSurfaceVariant,
                ),
                icon: const Icon(LucideIcons.undo2, size: 14),
                label: const Text('Revert'),
              ),
              const SizedBox(width: 4),
              FilledButton.tonalIcon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onAccept?.call();
                },
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(LucideIcons.check, size: 14),
                label: const Text('Keep'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws a crisp rest border at rest (`0.0` glow), switching to a rotating
/// multi-tone theme prism rim strictly while enhancing/reviewing.
class _EnhancePrismBorderPainter extends CustomPainter {
  _EnhancePrismBorderPainter({
    required this.progress,
    required this.active,
    required this.isReviewing,
    required this.borderRadius,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.restBorderColor,
  });

  final double progress;
  final bool active;
  final bool isReviewing;
  final double borderRadius;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color restBorderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(borderRadius),
    );

    if (!active) {
      final restPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = restBorderColor;
      canvas.drawRRect(rrect, restPaint);
      return;
    }

    final angle = progress * math.pi * 2;
    final sweep = SweepGradient(
      center: Alignment.center,
      colors: [
        primary.withValues(alpha: isReviewing ? 0.55 : 0.85),
        tertiary.withValues(alpha: isReviewing ? 0.45 : 0.85),
        secondary.withValues(alpha: isReviewing ? 0.45 : 0.8),
        primary.withValues(alpha: isReviewing ? 0.55 : 0.85),
      ],
      transform: GradientRotation(angle),
    );

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isReviewing ? 1.5 : 2.2
      ..shader = sweep.createShader(rect);
    canvas.drawRRect(rrect, glowPaint);

    if (!isReviewing) {
      final auraPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0)
        ..shader = SweepGradient(
          colors: [
            primary.withValues(alpha: 0.24),
            tertiary.withValues(alpha: 0.22),
            secondary.withValues(alpha: 0.2),
            primary.withValues(alpha: 0.24),
          ],
          transform: GradientRotation(angle),
        ).createShader(rect);
      canvas.drawRRect(rrect, auraPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EnhancePrismBorderPainter oldDelegate) {
    return oldDelegate.active != active ||
        oldDelegate.isReviewing != isReviewing ||
        (active && oldDelegate.progress != progress) ||
        oldDelegate.restBorderColor != restBorderColor;
  }
}
