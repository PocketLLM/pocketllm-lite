import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Lifecycle states for the on-device Prompt Enhancer.
enum PromptEnhanceState {
  /// Completely idle — prismatic glow & review bar are strictly hidden (0% CPU).
  idle,

  /// Actively rewriting the prompt locally — full moving rim & in-glass caustic wave.
  enhancing,

  /// Enhanced text is ready — serene lingering shimmer + Accept / Reject bar visible.
  reviewing,
}

/// Crisp, Light/Dark-adaptive Liquid Glass composer shell.
///
/// Preserves existing [leadingActions] (e.g. `+` button, Voice Input button)
/// and [trailingAction] (existing Send / Stop / Voice button) completely untouched.
class LiquidGlassComposerShell extends StatefulWidget {
  const LiquidGlassComposerShell({
    super.key,
    required this.inputChild,
    required this.trailingAction,
    this.leadingActions = const [],
    this.topBanner,
    this.footerNote,
    this.enhanceState = PromptEnhanceState.idle,
    this.canEnhance = true,
    this.onEnhanceTap,
    this.onAcceptEnhance,
    this.onRejectEnhance,
    this.focusNode,
    this.composerKey,
    this.enhanceButtonKey,
    this.borderRadius = 26.0,
    this.blurSigma = 26.0,
    this.padding = const EdgeInsets.fromLTRB(17, 14, 14, 12),
    this.showEnhanceButton = true,
  });

  /// Existing `TextField` / multiline input widget.
  final Widget inputChild;

  /// Existing Send / Stop / Voice button widget — preserved completely unchanged.
  final Widget trailingAction;

  /// Existing left toolbar buttons (`+`, Voice Input mic, Web Search).
  final List<Widget> leadingActions;

  /// Optional banner rendered inside the glass shell above [inputChild] (edit mode / attachments).
  final Widget? topBanner;

  /// Optional compact note rendered below the composer capsule.
  final Widget? footerNote;

  final PromptEnhanceState enhanceState;
  final bool canEnhance;
  final VoidCallback? onEnhanceTap;
  final VoidCallback? onAcceptEnhance;
  final VoidCallback? onRejectEnhance;

  /// Optional FocusNode linked to the TextField for subtle spring lift on focus.
  final FocusNode? focusNode;

  final Key? composerKey;
  final Key? enhanceButtonKey;

  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry padding;
  final bool showEnhanceButton;

  @override
  State<LiquidGlassComposerShell> createState() =>
      _LiquidGlassComposerShellState();
}

class _LiquidGlassComposerShellState extends State<LiquidGlassComposerShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  late final _ComposerMotionState _motion;

  Duration _lastElapsed = Duration.zero;
  bool _isFocused = false;
  bool _appResumed = true;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _motion = _ComposerMotionState();
    _ticker = createTicker(_onTick);
    _bindFocusNode(widget.focusNode);
    _applyEnhanceTargets(widget.enhanceState, initial: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant LiquidGlassComposerShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      _bindFocusNode(widget.focusNode);
    }
    if (oldWidget.enhanceState != widget.enhanceState) {
      _applyEnhanceTargets(widget.enhanceState);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  void _bindFocusNode(FocusNode? node) {
    _isFocused = node?.hasFocus ?? false;
    node?.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    final nowFocused = widget.focusNode?.hasFocus ?? false;
    if (nowFocused == _isFocused) return;
    _isFocused = nowFocused;
    _updateLiftTargets();
    if (nowFocused && !_reducedMotion) {
      _motion.scaleVel += 0.12;
    }
    _syncTicker();
    if (mounted) setState(() {});
  }

  void _updateLiftTargets() {
    switch (widget.enhanceState) {
      case PromptEnhanceState.enhancing:
        _motion.targetScale = 1.018;
        _motion.targetLiftY = -2.4;
        break;
      case PromptEnhanceState.reviewing:
        _motion.targetScale = 1.008;
        _motion.targetLiftY = -1.2;
        break;
      case PromptEnhanceState.idle:
        _motion.targetScale = _isFocused ? 1.008 : 1.0;
        _motion.targetLiftY = _isFocused ? -1.4 : 0.0;
        break;
    }
  }

  void _applyEnhanceTargets(PromptEnhanceState state, {bool initial = false}) {
    _updateLiftTargets();
    switch (state) {
      case PromptEnhanceState.enhancing:
        _motion.targetGlow = 1.0;
        _motion.targetSpeed = 3.9;
        if (!initial) _motion.scaleVel += 0.22;
        break;
      case PromptEnhanceState.reviewing:
        _motion.targetGlow = 0.56;
        _motion.targetSpeed = 1.15;
        break;
      case PromptEnhanceState.idle:
        _motion.targetGlow = 0.0;
        _motion.targetSpeed = 1.4;
        if (!initial) _motion.scaleVel += 0.14;
        break;
    }
    if (_reducedMotion) {
      _motion.snapToTargets();
    }
    _syncTicker();
  }

  void _syncTicker() {
    if (!_appResumed || _reducedMotion) {
      if (_ticker.isActive) _ticker.stop();
      return;
    }
    if (!_motion.isAtRest && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (_motion.isAtRest && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.04);
    _lastElapsed = elapsed;

    _motion.step(dt,
        activeGlow: widget.enhanceState != PromptEnhanceState.idle);
    if (_motion.isAtRest && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_handleFocusChange);
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(widget.borderRadius);
    final showReview = widget.enhanceState == PromptEnhanceState.reviewing;

    // Clean, haze-free Liquid Glass palette tuned separately for Dark & Light themes
    final bodyGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xBD221F2E), Color(0xC7181523)],
          )
        : const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xBAFFFFFF), Color(0xA6F4F6FF)],
          );

    final idleBorderColor = _isFocused
        ? (isDark ? const Color(0x47A78BFA) : const Color(0x576366F1))
        : (isDark ? const Color(0x1AFFFFFF) : const Color(0x1711101A));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _motion,
            builder: (context, child) {
              final glow = _motion.glowIntensity;
              return Transform.translate(
                offset: Offset(0.0, _motion.liftY),
                child: Transform.scale(
                  scale: _motion.scale,
                  alignment: Alignment.center,
                  child: Stack(
                    key: widget.composerKey,
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Exterior Aurora Halo (strictly 0 when idle — zero resting edge haze!)
                      if (glow > 0.005)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _ComposerOuterAuraPainter(
                                angleRad: _motion.glowAngle,
                                intensity: glow * (isDark ? 0.84 : 0.50),
                                borderRadius: widget.borderRadius,
                              ),
                            ),
                          ),
                        ),

                      // 2. Main Frosted Liquid Glass Surface
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          boxShadow: [
                            BoxShadow(
                              color: isDark
                                  ? const Color(0x70000000)
                                  : const Color(0x1F1E293B),
                              blurRadius: _isFocused ? 38 : 30,
                              offset: const Offset(0, 12),
                            ),
                            if (_isFocused)
                              BoxShadow(
                                color: (isDark
                                        ? const Color(0xFF818CF8)
                                        : const Color(0xFF6366F1))
                                    .withValues(alpha: isDark ? 0.12 : 0.14),
                                blurRadius: 20,
                              ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: radius,
                          child: BackdropFilter(
                            filter: ui.ImageFilter.blur(
                              sigmaX: widget.blurSigma,
                              sigmaY: widget.blurSigma,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: bodyGradient,
                                borderRadius: radius,
                                border: Border.all(
                                  color: idleBorderColor,
                                  width: 1.0,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  // Subtle 1px top specular glass lip (crisp, zero white wash)
                                  Positioned(
                                    top: 0,
                                    left: widget.borderRadius * 0.6,
                                    right: widget.borderRadius * 0.6,
                                    height: 1.0,
                                    child: IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              Colors.white.withValues(
                                                alpha: 0.0,
                                              ),
                                              Colors.white.withValues(
                                                alpha: isDark ? 0.18 : 0.85,
                                              ),
                                              Colors.white.withValues(
                                                alpha: 0.0,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // 3. In-Glass Sweeping Caustic Aurora (ONLY during Enhance / Review)
                                  if (glow > 0.005)
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: CustomPaint(
                                          painter:
                                              _ComposerInGlassCausticPainter(
                                            sweepPhase: _motion.sweepPhase,
                                            intensity: glow,
                                            isDark: isDark,
                                          ),
                                        ),
                                      ),
                                    ),

                                  // 4. Composer Content
                                  child!,

                                  // 5. Orbiting Prismatic Bevel Rim (strictly 0 when idle!)
                                  if (glow > 0.005)
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: CustomPaint(
                                          painter: _ComposerPrismRimPainter(
                                            angleRad: _motion.glowAngle,
                                            intensity: glow,
                                            borderRadius: widget.borderRadius,
                                          ),
                                        ),
                                      ),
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
            child: Padding(
              padding: widget.padding,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.topBanner != null) widget.topBanner!,

                  // Animated Accept / Reject Liquid Glass Bar
                  AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topRight,
                    child: showReview
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _GlassDecisionButton(
                                  label: 'Reject',
                                  icon: Icons.close_rounded,
                                  isAccept: false,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    widget.onRejectEnhance?.call();
                                  },
                                ),
                                const SizedBox(width: 8),
                                _GlassDecisionButton(
                                  label: 'Accept',
                                  icon: Icons.check_rounded,
                                  isAccept: true,
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    widget.onAcceptEnhance?.call();
                                  },
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  // Existing Chat TextField Slot
                  widget.inputChild,

                  const SizedBox(height: 10),

                  // Bottom Toolbar: Existing Leading Actions + Enhance Pill + Trailing Send/Stop
                  Row(
                    children: [
                      for (int i = 0;
                          i < widget.leadingActions.length;
                          i++) ...[
                        widget.leadingActions[i],
                        const SizedBox(width: 8),
                      ],
                      if (widget.showEnhanceButton)
                        LiquidGlassEnhanceButton(
                          key: widget.enhanceButtonKey,
                          isEnhancing: widget.enhanceState ==
                              PromptEnhanceState.enhancing,
                          onTap: widget.canEnhance &&
                                  widget.enhanceState !=
                                      PromptEnhanceState.enhancing
                              ? () {
                                  HapticFeedback.selectionClick();
                                  widget.onEnhanceTap?.call();
                                }
                              : null,
                        ),
                      const Spacer(),
                      widget.trailingAction,
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.footerNote != null) widget.footerNote!,
      ],
    );
  }
}

/// Frosted Liquid Glass "Enhance" pill button matching Dark & Light themes.
class LiquidGlassEnhanceButton extends StatelessWidget {
  const LiquidGlassEnhanceButton({
    super.key,
    required this.isEnhancing,
    required this.onTap,
  });

  final bool isEnhancing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isEnhancing
        ? Colors.white
        : (isDark ? const Color(0xFFE4DCFF) : const Color(0xFF4F3CC9));

    final bgColors = isEnhancing
        ? const [Color(0x6B38BDF8), Color(0x70A855F7)]
        : isDark
            ? const [Color(0x3D6366F1), Color(0x2EC084FC)]
            : const [Color(0x246366F1), Color(0x1FA855F7)];

    final borderCol = isEnhancing
        ? const Color(0xA67DD3FC)
        : (isDark ? const Color(0x4AC4B5FD) : const Color(0x426366F1));

    return Opacity(
      opacity: (onTap == null && !isEnhancing) ? 0.5 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 36,
            padding: const EdgeInsets.only(left: 10, right: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: bgColors,
              ),
              border: Border.all(color: borderCol, width: 1.0),
              boxShadow: isEnhancing
                  ? const [BoxShadow(color: Color(0x668B5CF6), blurRadius: 16)]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome_rounded, size: 15, color: fg),
                const SizedBox(width: 6),
                Text(
                  isEnhancing ? 'Enhancing' : 'Enhance',
                  style: TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassDecisionButton extends StatelessWidget {
  const _GlassDecisionButton({
    required this.label,
    required this.icon,
    required this.isAccept,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isAccept;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color fg;
    final Color border;
    final List<Color> bg;

    if (isAccept) {
      fg = isDark ? const Color(0xFFA7F3D0) : const Color(0xFF047857);
      border = isDark ? const Color(0x616EE7B7) : const Color(0x57059669);
      bg = isDark
          ? const [Color(0x4210B981), Color(0x2934D399)]
          : const [Color(0x2E10B981), Color(0x1F059669)];
    } else {
      fg = isDark ? const Color(0xFFFECDD3) : const Color(0xFFBE123C);
      border = isDark ? const Color(0x52FDA4AF) : const Color(0x4DE11D48);
      bg = isDark
          ? const [Color(0x33F43F5E), Color(0x1FFB7185)]
          : const [Color(0x24F43F5E), Color(0x17E11D48)];
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 30,
          padding: const EdgeInsets.only(left: 10, right: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(colors: bg),
            border: Border.all(color: border, width: 1.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComposerMotionState extends ChangeNotifier {
  double scale = 1.0;
  double scaleVel = 0.0;
  double targetScale = 1.0;

  double liftY = 0.0;
  double liftVel = 0.0;
  double targetLiftY = 0.0;

  double glowIntensity = 0.0;
  double targetGlow = 0.0;
  double glowAngle = 0.35;
  double glowSpeed = 1.6;
  double targetSpeed = 1.6;
  double sweepPhase = 0.0;

  bool get isAtRest {
    if (targetGlow > 0.005 || glowIntensity > 0.004) return false;
    return (targetScale - scale).abs() < 0.0004 &&
        scaleVel.abs() < 0.001 &&
        (targetLiftY - liftY).abs() < 0.02 &&
        liftVel.abs() < 0.02;
  }

  void snapToTargets() {
    scale = targetScale;
    scaleVel = 0.0;
    liftY = targetLiftY;
    liftVel = 0.0;
    glowIntensity = targetGlow;
    glowSpeed = targetSpeed;
    notifyListeners();
  }

  void step(double dt, {required bool activeGlow}) {
    const subSteps = 3;
    final sdt = dt / subSteps;
    for (int i = 0; i < subSteps; i++) {
      final fScale = (targetScale - scale) * 320.0 - scaleVel * 20.0;
      scaleVel += fScale * sdt;
      scale = (scale + scaleVel * sdt).clamp(0.96, 1.04);

      final fLift = (targetLiftY - liftY) * 280.0 - liftVel * 19.0;
      liftVel += fLift * sdt;
      liftY = (liftY + liftVel * sdt).clamp(-6.0, 3.0);
    }

    glowIntensity += (targetGlow - glowIntensity) * (1.0 - math.exp(-7.0 * dt));
    glowSpeed += (targetSpeed - glowSpeed) * (1.0 - math.exp(-4.5 * dt));

    if (glowIntensity > 0.004) {
      glowAngle = (glowAngle + glowSpeed * dt) % (math.pi * 2.0);
      sweepPhase += dt * (activeGlow ? 2.4 : 1.0);
    } else if (targetGlow <= 0.001) {
      glowIntensity = 0.0;
    }

    notifyListeners();
  }
}

class _ComposerOuterAuraPainter extends CustomPainter {
  const _ComposerOuterAuraPainter({
    required this.angleRad,
    required this.intensity,
    required this.borderRadius,
  });

  final double angleRad;
  final double intensity;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).inflate(4.0);
    final rrect =
        RRect.fromRectAndRadius(rect, Radius.circular(borderRadius + 4));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0)
      ..shader = SweepGradient(
        transform: GradientRotation(angleRad),
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.72 * intensity),
          const Color(0xFF6366F1).withValues(alpha: 0.80 * intensity),
          const Color(0xFFD946EF).withValues(alpha: 0.78 * intensity),
          const Color(0xFFFB923C).withValues(alpha: 0.48 * intensity),
          const Color(0xFF10B981).withValues(alpha: 0.68 * intensity),
          const Color(0xFF38BDF8).withValues(alpha: 0.72 * intensity),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _ComposerOuterAuraPainter old) =>
      old.angleRad != angleRad || old.intensity != intensity;
}

class _ComposerInGlassCausticPainter extends CustomPainter {
  const _ComposerInGlassCausticPainter({
    required this.sweepPhase,
    required this.intensity,
    required this.isDark,
  });

  final double sweepPhase;
  final double intensity;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final alphaMult = intensity * (isDark ? 0.50 : 0.24);
    final sx = 0.5 + math.cos(sweepPhase) * 0.42;
    final sy = 0.5 + math.sin(sweepPhase * 0.78) * 0.36;

    void drawWave(Offset center, double rx, double ry, Color color) {
      final rect =
          Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
      final paint = Paint()
        ..blendMode = isDark ? BlendMode.screen : BlendMode.srcOver
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22.0)
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alphaMult),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(rect);
      canvas.drawOval(rect, paint);
    }

    drawWave(
      Offset(size.width * sx, size.height * sy),
      size.width * 0.36,
      size.height * 0.75,
      const Color(0xFF38BDF8),
    );
    drawWave(
      Offset(size.width * (1.0 - sx), size.height * (1.0 - sy)),
      size.width * 0.40,
      size.height * 0.80,
      const Color(0xFFD946EF),
    );
    drawWave(
      Offset(size.width * 0.5, size.height * 0.96),
      size.width * 0.34,
      size.height * 0.55,
      const Color(0xFF10B981),
    );
  }

  @override
  bool shouldRepaint(covariant _ComposerInGlassCausticPainter old) =>
      old.sweepPhase != sweepPhase ||
      old.intensity != intensity ||
      old.isDark != isDark;
}

class _ComposerPrismRimPainter extends CustomPainter {
  const _ComposerPrismRimPainter({
    required this.angleRad,
    required this.intensity,
    required this.borderRadius,
  });

  final double angleRad;
  final double intensity;
  final double borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.9);
    final rrect =
        RRect.fromRectAndRadius(rect, Radius.circular(borderRadius - 0.9));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..shader = SweepGradient(
        transform: GradientRotation(angleRad),
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.12 * intensity),
          const Color(0xFF38BDF8).withValues(alpha: 0.96 * intensity),
          const Color(0xFFA78BFA).withValues(alpha: 1.00 * intensity),
          const Color(0xFFEC4899).withValues(alpha: 0.92 * intensity),
          Colors.white.withValues(alpha: 0.14 * intensity),
          const Color(0xFF34D399).withValues(alpha: 0.85 * intensity),
          const Color(0xFF38BDF8).withValues(alpha: 0.12 * intensity),
        ],
        stops: const [0.0, 0.13, 0.27, 0.42, 0.60, 0.82, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _ComposerPrismRimPainter old) =>
      old.angleRad != angleRad || old.intensity != intensity;
}
