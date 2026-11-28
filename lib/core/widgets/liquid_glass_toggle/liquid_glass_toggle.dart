import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'liquid_glass_painters.dart';
import 'liquid_glass_physics_engine.dart';
import 'liquid_glass_toggle_config.dart';

export 'liquid_glass_physics_engine.dart' show LiquidGlassToggleController;
export 'liquid_glass_toggle_config.dart';

/// Customizable physical Liquid Glass Toggle for Flutter / Impeller.
///
/// Features:
/// - 4-oscillator coupled spring physics (position, glass bloom, jelly wobble, caustic slosh)
/// - Diffused radial light dome & crystal-clear glass core (zero harsh top bar)
/// - Convex magnified inner track/glyph refraction + live BackdropFilter ONLY while active
/// - Auto-sleeping Ticker (0% CPU/GPU at rest)
/// - Full ThemeExtension, preset, and per-instance customization
class LiquidGlassToggle extends StatefulWidget {
  const LiquidGlassToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.controller,
    this.preset,
    this.physics,
    this.optics,
    this.style,
    this.activeColor,
    this.inactiveTrackColor,
    this.width,
    this.height,
    this.enabled = true,
    this.enableHaptics,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final LiquidGlassToggleController? controller;

  /// Optional quick preset override (falls back to `LiquidGlassToggleTheme` or `standard`).
  final LiquidGlassTogglePreset? preset;

  /// Fine-grained physics overrides.
  final LiquidGlassPhysicsConfig? physics;

  /// Fine-grained optics/glow/refraction overrides.
  final LiquidGlassOpticsConfig? optics;

  /// Fine-grained geometry/color overrides.
  final LiquidGlassToggleStyle? style;

  /// Shorthand color overrides (take highest precedence over [style] and theme).
  final Color? activeColor;
  final Color? inactiveTrackColor;

  /// Shorthand size overrides.
  final double? width;
  final double? height;

  final bool enabled;
  final bool? enableHaptics;
  final String? semanticLabel;

  @override
  State<LiquidGlassToggle> createState() => _LiquidGlassToggleState();
}

class _LiquidGlassToggleState extends State<LiquidGlassToggle>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  late final LiquidGlassPhysicsEngine _engine;

  Duration _lastElapsed = Duration.zero;
  DateTime _lastDragTime = DateTime.now();
  double _dragStartLocalX = 0.0;
  double _dragStartPos = 0.0;
  double _lastDragLocalX = 0.0;

  bool _appResumed = true;
  bool _reducedMotion = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  LiquidGlassToggleTheme _resolveTheme(BuildContext context) {
    final ext = Theme.of(context).extension<LiquidGlassToggleTheme>();
    final base = widget.preset != null
        ? LiquidGlassToggleTheme.fromPreset(widget.preset!)
        : (ext ?? const LiquidGlassToggleTheme());

    return LiquidGlassToggleTheme(
      physics: widget.physics ?? base.physics,
      optics: widget.optics ?? base.optics,
      style: (widget.style ?? base.style).copyWith(
        activeColor: widget.activeColor,
        inactiveTrackColor: widget.inactiveTrackColor,
        width: widget.width,
        height: widget.height,
      ),
      enableHaptics: widget.enableHaptics ?? base.enableHaptics,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = LiquidGlassPhysicsEngine(
      initialValue: widget.value,
      physics: widget.physics ?? LiquidGlassPhysicsConfig.standard,
    );
    _ticker = createTicker(_onTick);
    _bindController(widget.controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _engine.physics = _resolveTheme(context).physics;
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant LiquidGlassToggle oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detachCallbacks();
      _bindController(widget.controller);
    }

    _engine.physics = _resolveTheme(context).physics;

    if (oldWidget.value != widget.value && !_engine.isDragging) {
      _engine.syncExternalValue(widget.value, reducedMotion: _reducedMotion);
      _syncTicker();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  void _bindController(LiquidGlassToggleController? controller) {
    controller?.attachCallbacks(
      onPulse: () {
        if (!mounted || _reducedMotion) return;
        _engine.triggerPulse();
        _syncTicker();
      },
      onAnimateTo: (next) {
        if (!mounted) return;
        _engine.syncExternalValue(next, reducedMotion: _reducedMotion);
        _syncTicker();
      },
    );
  }

  void _syncTicker() {
    if (!_appResumed || _reducedMotion) {
      if (_ticker.isActive) _ticker.stop();
      return;
    }
    if (!_engine.isAtRest && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (_engine.isAtRest && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    final dtSec = _lastElapsed == Duration.zero
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0)
            .clamp(0.001, 0.04);
    _lastElapsed = elapsed;

    _engine.step(dtSec);
    if (_engine.isAtRest && _ticker.isActive) {
      _ticker.stop();
    }
  }

  double _travelDistance(LiquidGlassToggleStyle style) {
    final sf = style.height / 38.0;
    final trackW = style.width - 6.0 * sf;
    final trackH = style.height - 8.0 * sf;
    final restW = math.max(trackH - 4.0 * sf, trackW * 0.56);
    return math.max(1.0, trackW - restW - 6.0 * sf);
  }

  void _hapticSelection(bool enabled) {
    if (enabled) HapticFeedback.selectionClick();
  }

  void _hapticImpact(bool enabled) {
    if (enabled) HapticFeedback.lightImpact();
  }

  void _handleTapDown(TapDownDetails details, LiquidGlassToggleTheme resolved) {
    if (!_isInteractive) return;
    if (!_reducedMotion) {
      _engine.setPointerLight(
        details.localPosition.dx / resolved.style.width,
        details.localPosition.dy / resolved.style.height,
      );
      _engine.beginPress();
      _syncTicker();
    }
    _hapticSelection(resolved.enableHaptics);
  }

  void _handleTap(LiquidGlassToggleTheme resolved) {
    if (!_isInteractive) return;
    final next = !widget.value;
    _hapticImpact(resolved.enableHaptics);
    _engine.completeTap(next, reducedMotion: _reducedMotion);
    _syncTicker();
    widget.onChanged?.call(next);
  }

  void _handleTapCancel() {
    if (!_engine.isDragging) {
      _engine.cancelInteraction();
      _syncTicker();
    }
  }

  void _handleDragStart(
    DragStartDetails details,
    LiquidGlassToggleTheme resolved,
  ) {
    if (!_isInteractive) return;
    _dragStartLocalX = details.localPosition.dx;
    _lastDragLocalX = details.localPosition.dx;
    _dragStartPos = _engine.pos;
    _lastDragTime = DateTime.now();
    _engine.beginDrag();
    _syncTicker();
  }

  void _handleDragUpdate(
    DragUpdateDetails details,
    LiquidGlassToggleTheme resolved,
  ) {
    if (!_isInteractive || !_engine.isDragging) return;
    final travel = _travelDistance(resolved.style);
    final now = DateTime.now();
    final dtSec = math.max(
      0.002,
      now.difference(_lastDragTime).inMicroseconds / 1000000.0,
    );

    final dxStep = details.localPosition.dx - _lastDragLocalX;
    final totalDx = details.localPosition.dx - _dragStartLocalX;
    _lastDragLocalX = details.localPosition.dx;
    _lastDragTime = now;

    if (resolved.optics.enablePointerLightTracking) {
      _engine.setPointerLight(
        details.localPosition.dx / resolved.style.width,
        details.localPosition.dy / resolved.style.height,
      );
    }

    final crossed = _engine.updateDrag(
      rawNormalizedPos: _dragStartPos + totalDx / travel,
      instantNormVel: (dxStep / travel) / dtSec,
      dtSec: dtSec,
    );
    if (crossed) {
      _hapticSelection(resolved.enableHaptics);
    }
    _syncTicker();
  }

  void _handleDragEnd(DragEndDetails details, LiquidGlassToggleTheme resolved) {
    if (!_isInteractive || !_engine.isDragging) return;
    final travel = _travelDistance(resolved.style);
    final normVel = details.velocity.pixelsPerSecond.dx / travel;
    final next = _engine.completeDrag(
      releaseNormVelocity: normVel,
      reducedMotion: _reducedMotion,
    );
    _syncTicker();
    if (next != widget.value) {
      _hapticImpact(resolved.enableHaptics);
      widget.onChanged?.call(next);
    }
  }

  void _handleDragCancel() {
    if (!_engine.isDragging) return;
    _engine.cancelInteraction();
    _syncTicker();
  }

  @override
  void dispose() {
    widget.controller?.detachCallbacks();
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final resolved = _resolveTheme(context);
    final style = resolved.style;
    final optics = resolved.optics;
    final isDark = theme.brightness == Brightness.dark;

    final activeCol = style.activeColor ?? colors.primary;
    final inactiveCol = style.inactiveTrackColor ??
        (isDark ? colors.surfaceContainerHighest : colors.outlineVariant);

    return Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: _isInteractive,
      child: FocusableActionDetector(
        enabled: _isInteractive,
        mouseCursor: _isInteractive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleTap(resolved);
              return null;
            },
          ),
        },
        child: MouseRegion(
          onHover: (e) {
            if (!optics.enablePointerLightTracking || _reducedMotion) return;
            _engine.setPointerLight(
              e.localPosition.dx / style.width,
              e.localPosition.dy / style.height,
            );
            _syncTicker();
          },
          onExit: (_) {
            if (!optics.enablePointerLightTracking) return;
            _engine.resetPointerLight();
            _syncTicker();
          },
          child: Opacity(
            opacity: widget.enabled ? 1.0 : style.disabledOpacity,
            child: RepaintBoundary(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _handleTapDown(d, resolved),
                onTap: () => _handleTap(resolved),
                onTapCancel: _handleTapCancel,
                onHorizontalDragStart: (d) => _handleDragStart(d, resolved),
                onHorizontalDragUpdate: (d) => _handleDragUpdate(d, resolved),
                onHorizontalDragEnd: (d) => _handleDragEnd(d, resolved),
                onHorizontalDragCancel: _handleDragCancel,
                child: SizedBox(
                  width: style.width,
                  height: style.height,
                  child: AnimatedBuilder(
                    animation: _engine,
                    builder: (context, _) {
                      final geo = LiquidGlassFrameGeometry.compute(
                        engine: _engine,
                        style: style,
                        activeColor: activeCol,
                        inactiveColor: inactiveCol,
                      );

                      final g = geo.glassNorm;
                      final sf = geo.scaleFactor;
                      final dropletRadius =
                          BorderRadius.circular(geo.thumbRect.height * 0.5);

                      final dropletPainter = CustomPaint(
                        painter: LiquidGlassDropletPainter(
                          geo: geo,
                          engine: _engine,
                          optics: optics,
                          style: style,
                          isDark: isDark,
                        ),
                      );

                      final useLiveBackdropBlur = optics.enableBackdropBlur &&
                          g > 0.01 &&
                          optics.backdropBlurSigma > 0.1;

                      final blurSigma =
                          (optics.backdropBlurSigma * g * optics.glowSoftness)
                              .clamp(0.1, 14.0);

                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // 1. Floor glow + base track + focused colored caustic spot
                          Positioned.fill(
                            child: CustomPaint(
                              painter: LiquidGlassBackdropPainter(
                                geo: geo,
                                engine: _engine,
                                optics: optics,
                                style: style,
                                isDark: isDark,
                              ),
                            ),
                          ),

                          // 2. Soft physical drop shadow + active bloom aura
                          Positioned.fromRect(
                            rect: geo.thumbRect,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: dropletRadius,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark
                                            ? (0.44 - 0.15 * g)
                                            : (0.19 - 0.05 * g),
                                      ),
                                      blurRadius: (5.5 + 9.5 * g) * sf,
                                      offset: Offset(0, (2.3 + 3.0 * g) * sf),
                                    ),
                                    if (geo.clampedPos > 0.12 &&
                                        g > 0.03 &&
                                        optics.glowGain > 0.01)
                                      BoxShadow(
                                        color: activeCol.withValues(
                                          alpha: (0.36 *
                                                  geo.clampedPos *
                                                  g *
                                                  optics.glowGain)
                                              .clamp(0.0, 0.70),
                                        ),
                                        blurRadius: 16.0 * sf,
                                        spreadRadius: -1.0,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // 3. Morphing Liquid Glass Droplet with dynamic motion skew
                          Positioned.fromRect(
                            rect: geo.thumbRect,
                            child: Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.skewX(geo.skewRad),
                              child: ClipRRect(
                                borderRadius: dropletRadius,
                                child: useLiveBackdropBlur
                                    ? BackdropFilter(
                                        filter: ui.ImageFilter.blur(
                                          sigmaX: blurSigma,
                                          sigmaY: blurSigma,
                                        ),
                                        child: dropletPainter,
                                      )
                                    : dropletPainter,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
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

/// Drop-in replacement for `SwitchListTile` powered by [LiquidGlassToggle].
///
/// Tapping anywhere on the row pulses the liquid glass droplet and toggles
/// [value], while keeping Material 3 list-tile layout and theme tokens.
class LiquidGlassToggleListTile extends StatefulWidget {
  const LiquidGlassToggleListTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.secondary,
    this.contentPadding,
    this.dense,
    this.isThreeLine = false,
    this.shape,
    this.tileColor,
    this.selectedTileColor,
    this.activeColor,
    this.inactiveTrackColor,
    this.preset,
    this.style,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget title;
  final Widget? subtitle;
  final Widget? secondary;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;
  final bool isThreeLine;
  final ShapeBorder? shape;
  final Color? tileColor;
  final Color? selectedTileColor;
  final Color? activeColor;
  final Color? inactiveTrackColor;
  final LiquidGlassTogglePreset? preset;
  final LiquidGlassToggleStyle? style;
  final String? semanticLabel;

  @override
  State<LiquidGlassToggleListTile> createState() =>
      _LiquidGlassToggleListTileState();
}

class _LiquidGlassToggleListTileState extends State<LiquidGlassToggleListTile> {
  final LiquidGlassToggleController _controller = LiquidGlassToggleController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleFromRow() {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    _controller.pulse();
    onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    return ListTile(
      leading: widget.secondary,
      title: widget.title,
      subtitle: widget.subtitle,
      contentPadding: widget.contentPadding,
      dense: widget.dense,
      isThreeLine: widget.isThreeLine,
      shape: widget.shape,
      tileColor: widget.tileColor,
      selectedTileColor: widget.selectedTileColor,
      enabled: enabled,
      onTap: enabled ? _toggleFromRow : null,
      trailing: LiquidGlassToggle(
        value: widget.value,
        onChanged: widget.onChanged,
        controller: _controller,
        enabled: enabled,
        preset: widget.preset,
        style: widget.style ?? LiquidGlassToggleStyle.compact,
        activeColor: widget.activeColor,
        inactiveTrackColor: widget.inactiveTrackColor,
        semanticLabel: widget.semanticLabel,
      ),
    );
  }
}
