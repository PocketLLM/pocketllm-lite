import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'pocket_design_tokens.dart';

// =============================================================================
// 1. PILL-SHAPED LIQUID GLASS SEGMENTED CONTROL (Light | Dark | System)
// =============================================================================

@immutable
class PocketSegmentOption<T> {
  const PocketSegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Pill-shaped Liquid Glass segmented selector with spring physics, drag-across
/// selection, velocity stretch, and crisp frosted glass depth in Light & Dark modes.
class PocketGlassSegmentedControl<T> extends StatefulWidget {
  const PocketGlassSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 46.0,
    this.enableHaptics = true,
  }) : assert(options.length >= 2);

  final List<PocketSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final bool enableHaptics;

  @override
  State<PocketGlassSegmentedControl<T>> createState() =>
      _PocketGlassSegmentedControlState<T>();
}

class _PocketGlassSegmentedControlState<T>
    extends State<PocketGlassSegmentedControl<T>>
    with TickerProviderStateMixin {
  late final AnimationController _posController;
  late final AnimationController _bloomController;

  static const SpringDescription _spring = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 24.0,
  );

  bool _dragging = false;
  int _lastCrossedIdx = 0;

  int get _selectedIndex {
    final idx = widget.options.indexWhere((o) => o.value == widget.selected);
    return idx < 0 ? 0 : idx;
  }

  @override
  void initState() {
    super.initState();
    _lastCrossedIdx = _selectedIndex;
    _posController = AnimationController.unbounded(
      vsync: this,
      value: _selectedIndex.toDouble(),
    );
    _bloomController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
      reverseDuration: const Duration(milliseconds: 240),
    );
  }

  @override
  void didUpdateWidget(covariant PocketGlassSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected && !_dragging) {
      _animateToIndex(_selectedIndex);
    }
  }

  @override
  void dispose() {
    _posController.dispose();
    _bloomController.dispose();
    super.dispose();
  }

  void _animateToIndex(int idx, {double velocity = 0.0}) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) {
      _posController.value = idx.toDouble();
      _bloomController.value = 0.0;
      return;
    }
    _bloomController.forward().then((_) {
      if (mounted && !_dragging) _bloomController.reverse();
    });
    _posController.animateWith(
      SpringSimulation(
          _spring, _posController.value, idx.toDouble(), velocity.clamp(-8, 8)),
    );
  }

  void _selectIndex(int idx, {double velocity = 0.0}) {
    final clamped = idx.clamp(0, widget.options.length - 1);
    _lastCrossedIdx = clamped;
    _animateToIndex(clamped, velocity: velocity);
    if (widget.options[clamped].value != widget.selected) {
      if (widget.enableHaptics) HapticFeedback.selectionClick();
      widget.onChanged(widget.options[clamped].value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final count = widget.options.length;
    const pad = 4.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalW =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0;
        final innerW = math.max(1.0, totalW - pad * 2);
        final slotW = innerW / count;

        return RepaintBoundary(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) {
              _dragging = true;
              _posController.stop();
              _bloomController.forward();
            },
            onHorizontalDragUpdate: (d) {
              final raw = ((d.localPosition.dx - pad) / slotW) - 0.5;
              _posController.value = raw.clamp(-0.08, count - 1 + 0.08);
              final nearest = raw.round().clamp(0, count - 1);
              if (nearest != _lastCrossedIdx) {
                _lastCrossedIdx = nearest;
                if (widget.enableHaptics) HapticFeedback.selectionClick();
              }
            },
            onHorizontalDragEnd: (d) {
              _dragging = false;
              final velSlots = d.velocity.pixelsPerSecond.dx / slotW;
              final target = (_posController.value + velSlots * 0.06)
                  .round()
                  .clamp(0, count - 1);
              _bloomController.reverse();
              _selectIndex(target, velocity: velSlots);
            },
            onHorizontalDragCancel: () {
              _dragging = false;
              _bloomController.reverse();
              _animateToIndex(_selectedIndex);
            },
            child: Container(
              height: widget.height,
              padding: const EdgeInsets.all(pad),
              decoration: BoxDecoration(
                color: tokens.segmentedTrackBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.hairline, width: 1.0),
              ),
              child: AnimatedBuilder(
                animation: Listenable.merge([_posController, _bloomController]),
                builder: (context, _) {
                  final pos = _posController.value;
                  final bloom =
                      Curves.easeOutCubic.transform(_bloomController.value);
                  final speedNorm =
                      (_posController.velocity.abs() / 6.0).clamp(0.0, 1.0);

                  final pillW = (slotW + speedNorm * 10.0 + bloom * 4.0)
                      .clamp(slotW, innerW);
                  final rawLeft = pos * slotW - (pillW - slotW) * 0.5;
                  final pillLeft = rawLeft.clamp(0.0, innerW - pillW);
                  final pillH = widget.height - pad * 2;

                  return Stack(
                    children: [
                      // Sliding Frosted Liquid Glass Pill Thumb
                      Positioned(
                        left: pillLeft,
                        top: 0,
                        bottom: 0,
                        width: pillW,
                        child: Transform.scale(
                          scaleY: (1.0 + bloom * 0.05 - speedNorm * 0.03)
                              .clamp(0.92, 1.08),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: BackdropFilter(
                              filter: ui.ImageFilter.blur(
                                sigmaX: 12.0 + bloom * 4.0,
                                sigmaY: 12.0 + bloom * 4.0,
                              ),
                              child: Container(
                                height: pillH,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      tokens.segmentedPillTop,
                                      tokens.segmentedPillBottom,
                                    ],
                                  ),
                                  border: Border.all(
                                    color: tokens.segmentedPillBorder,
                                    width: 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: tokens.isDark
                                          ? const Color(0x4D000000)
                                          : const Color(0x1C0F172A),
                                      blurRadius: 12,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Segment Labels
                      Row(
                        children: [
                          for (int i = 0; i < count; i++)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _selectIndex(i),
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (widget.options[i].icon != null) ...[
                                        Icon(
                                          widget.options[i].icon,
                                          size: 15,
                                          color: i == _selectedIndex
                                              ? tokens.textStrong
                                              : tokens.textSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Text(
                                        widget.options[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.0,
                                          fontWeight: i == _selectedIndex
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          letterSpacing: -0.1,
                                          color: i == _selectedIndex
                                              ? tokens.textStrong
                                              : tokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// 2. HARDWARE TICK SCRUBBER + MECHANICAL ROLLING ODOMETER PILL (video_1.mp4)
// =============================================================================

/// Hardware-inspired vertical tick scrubber with a razor-sharp signal-orange
/// needle and a mechanical vertical-rolling odometer pill readout.
class PocketOdometerScrubber extends StatefulWidget {
  const PocketOdometerScrubber({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.formatBadge,
    this.startLabel,
    this.endLabel,
    this.tickCount = 25,
    this.needleColor,
    this.enableHaptics = true,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  /// Formats the rolling odometer pill (e.g. `"2h 05m"`, `"45m"`, `"128"`).
  final String Function(double value) formatBadge;

  final String? startLabel;
  final String? endLabel;
  final int tickCount;
  final Color? needleColor;
  final bool enableHaptics;

  @override
  State<PocketOdometerScrubber> createState() => _PocketOdometerScrubberState();
}

class _PocketOdometerScrubberState extends State<PocketOdometerScrubber> {
  bool _dragging = false;
  int _lastHapticTick = -1;

  double get _norm =>
      ((widget.value - widget.min) / math.max(0.0001, widget.max - widget.min))
          .clamp(0.0, 1.0);

  void _updateFromLocalX(double localX, double railWidth) {
    if (railWidth <= 0) return;
    final rawNorm = (localX / railWidth).clamp(0.0, 1.0);
    final snappedNorm = rawNorm < 0.02 ? 0.0 : (rawNorm > 0.98 ? 1.0 : rawNorm);
    final nextVal = widget.min + snappedNorm * (widget.max - widget.min);

    final tickIdx = (snappedNorm * (widget.tickCount - 1)).round();
    if (tickIdx != _lastHapticTick) {
      _lastHapticTick = tickIdx;
      if (widget.enableHaptics) HapticFeedback.selectionClick();
    }
    widget.onChanged(nextVal);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final needleCol = widget.needleColor ?? tokens.signalOrange;
    final badgeText = widget.formatBadge(widget.value);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 22, 12, 12),
      decoration: BoxDecoration(
        color: tokens.surface1,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.hairline, width: 1.0),
      ),
      child: Row(
        children: [
          if (widget.startLabel != null) ...[
            _ScrubEndCap(label: widget.startLabel!),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final railW = constraints.maxWidth;
                final norm = _norm;
                final needleX = norm * railW;
                final pillX = needleX.clamp(24.0, math.max(24.0, railW - 24.0));

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (d) {
                    setState(() => _dragging = true);
                    _updateFromLocalX(d.localPosition.dx, railW);
                  },
                  onHorizontalDragUpdate: (d) {
                    _updateFromLocalX(d.localPosition.dx, railW);
                  },
                  onHorizontalDragEnd: (_) => setState(() => _dragging = false),
                  onHorizontalDragCancel: () =>
                      setState(() => _dragging = false),
                  onTapDown: (d) =>
                      _updateFromLocalX(d.localPosition.dx, railW),
                  child: SizedBox(
                    height: 36,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        // Illuminated vertical tick ruler
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _TickScrubberPainter(
                              norm: norm,
                              tickCount: widget.tickCount,
                              idleColor: tokens.scrubberTickIdle,
                              litColor: tokens.scrubberTickLit,
                              needleColor: needleCol,
                            ),
                          ),
                        ),

                        // Floating Rolling Odometer Pill sitting right above the needle
                        Positioned(
                          left: pillX.toDouble(),
                          top: -18,
                          child: FractionalTranslation(
                            translation: const Offset(-0.5, 0),
                            child: AnimatedScale(
                              scale: _dragging ? 1.07 : 1.0,
                              duration: const Duration(milliseconds: 140),
                              curve: Curves.easeOutCubic,
                              child: Container(
                                height: 24,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: needleCol,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: needleCol.withValues(alpha: 0.42),
                                      blurRadius: 12,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: _RollingOdometerText(text: badgeText),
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
          ),
          if (widget.endLabel != null) ...[
            const SizedBox(width: 10),
            _ScrubEndCap(label: widget.endLabel!),
          ],
        ],
      ),
    );
  }
}

class _ScrubEndCap extends StatelessWidget {
  const _ScrubEndCap({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.hairline),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: tokens.textStrong,
        ),
      ),
    );
  }
}

class _RollingOdometerText extends StatelessWidget {
  const _RollingOdometerText({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 11.6,
      fontWeight: FontWeight.w700,
      height: 1.0,
      color: Colors.white,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < text.length; i++)
          _RollingOdometerChar(char: text[i], style: style),
      ],
    );
  }
}

class _RollingOdometerChar extends StatelessWidget {
  const _RollingOdometerChar({required this.char, required this.style});
  final String char;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final digit = int.tryParse(char);
    if (digit == null) {
      return Text(char, style: style);
    }

    const digitHeight = 14.0;
    return SizedBox(
      height: digitHeight,
      child: ClipRect(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: digit.toDouble()),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          builder: (context, val, _) {
            return Stack(
              children: [
                // Invisible anchor preserves exact monospace digit width
                Opacity(opacity: 0, child: Text('8', style: style)),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Transform.translate(
                    offset: Offset(0, -val * digitHeight),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int d = 0; d <= 9; d++)
                          SizedBox(
                            height: digitHeight,
                            child: Center(child: Text('$d', style: style)),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TickScrubberPainter extends CustomPainter {
  const _TickScrubberPainter({
    required this.norm,
    required this.tickCount,
    required this.idleColor,
    required this.litColor,
    required this.needleColor,
  });

  final double norm;
  final int tickCount;
  final Color idleColor;
  final Color litColor;
  final Color needleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.5;
    final tickPaint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < tickCount; i++) {
      final p = i / math.max(1, tickCount - 1);
      final x = p * size.width;
      tickPaint.color = p < norm - 0.01 ? litColor : idleColor;
      canvas.drawLine(Offset(x, cy - 8), Offset(x, cy + 8), tickPaint);
    }

    final nx = norm * size.width;
    final needleGlow = Paint()
      ..color = needleColor.withValues(alpha: 0.40)
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0);
    canvas.drawLine(Offset(nx, cy - 11), Offset(nx, cy + 11), needleGlow);

    final needlePaint = Paint()
      ..color = needleColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(nx, cy - 11), Offset(nx, cy + 11), needlePaint);
  }

  @override
  bool shouldRepaint(covariant _TickScrubberPainter old) =>
      old.norm != norm ||
      old.idleColor != idleColor ||
      old.litColor != litColor ||
      old.needleColor != needleColor;
}

// =============================================================================
// 3. PRECISION NUMERIC BOX + LIQUID-GLASS-MORPHING BAR SLIDER (64506.jpg)
// =============================================================================

/// Compact row pairing a label, recessed editable numeric box, and chunky pill
/// slider whose vertical thumb morphs into a refractive liquid glass lens on drag.
class PocketPrecisionBarSlider extends StatefulWidget {
  const PocketPrecisionBarSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 0.05,
    this.decimals = 2,
    this.unit = '',
    this.hint,
    this.enableHaptics = true,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double step;
  final int decimals;
  final String unit;
  final String? hint;
  final bool enableHaptics;
  final ValueChanged<double> onChanged;

  @override
  State<PocketPrecisionBarSlider> createState() =>
      _PocketPrecisionBarSliderState();
}

class _PocketPrecisionBarSliderState extends State<PocketPrecisionBarSlider> {
  late final TextEditingController _numController;
  final FocusNode _focusNode = FocusNode();
  bool _dragging = false;
  double _lastSnapped = 0.0;

  String _fmt(double v) => widget.decimals > 0
      ? v.toStringAsFixed(widget.decimals)
      : v.round().toString();

  @override
  void initState() {
    super.initState();
    _lastSnapped = widget.value;
    _numController = TextEditingController(text: _fmt(widget.value));
  }

  @override
  void didUpdateWidget(covariant PocketPrecisionBarSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && oldWidget.value != widget.value) {
      _numController.text = _fmt(widget.value);
    }
  }

  @override
  void dispose() {
    _numController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _emitFromNorm(double norm) {
    final raw = widget.min + norm.clamp(0.0, 1.0) * (widget.max - widget.min);
    final snapped =
        (((raw - widget.min) / widget.step).round() * widget.step + widget.min)
            .clamp(widget.min, widget.max);
    if ((snapped - _lastSnapped).abs() > 1e-6) {
      _lastSnapped = snapped;
      _numController.text = _fmt(snapped);
      if (widget.enableHaptics) HapticFeedback.selectionClick();
      widget.onChanged(snapped);
    }
  }

  void _commitTypedValue(String raw) {
    final parsed = double.tryParse(raw.trim());
    if (parsed == null) {
      _numController.text = _fmt(widget.value);
      return;
    }
    final clamped = parsed.clamp(widget.min, widget.max);
    _lastSnapped = clamped;
    _numController.text = _fmt(clamped);
    widget.onChanged(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final norm = ((widget.value - widget.min) /
            math.max(0.0001, widget.max - widget.min))
        .clamp(0.0, 1.0);
    final transparentFill = colorScheme.surface.withValues(alpha: 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w500,
                  color: tokens.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Overlaid Liquid Glass numeric pill (layered on top of sheet glass)
            _OverlaidGlassSurface(
              width: 82,
              height: 36,
              radius: 12,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _numController,
                      focusNode: _focusNode,
                      textAlign: widget.unit.isEmpty
                          ? TextAlign.center
                          : TextAlign.start,
                      textAlignVertical: TextAlignVertical.center,
                      cursorColor: colorScheme.onSurface,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onSubmitted: _commitTypedValue,
                      onTapOutside: (_) {
                        if (_focusNode.hasFocus) {
                          _focusNode.unfocus();
                          _commitTypedValue(_numController.text);
                        }
                      },
                      style: TextStyle(
                        fontSize: 13.8,
                        fontWeight: FontWeight.w600,
                        color: tokens.textStrong,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        filled: false,
                        fillColor: transparentFill,
                        hoverColor: transparentFill,
                        focusColor: transparentFill,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (widget.unit.isNotEmpty)
                    Text(
                      widget.unit,
                      style: TextStyle(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w500,
                        color: tokens.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Chunky Pill Track + Glass-Morphing Vertical Bar Thumb
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final barW = constraints.maxWidth;
                  final thumbW = _dragging ? 24.0 : 14.0;
                  final thumbH = _dragging ? 31.0 : 26.0;
                  final thumbCenterX = (norm * barW).clamp(thumbW * 0.5,
                      math.max(thumbW * 0.5, barW - thumbW * 0.5));

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) {
                      setState(() => _dragging = true);
                      _emitFromNorm(d.localPosition.dx / barW);
                    },
                    onHorizontalDragUpdate: (d) =>
                        _emitFromNorm(d.localPosition.dx / barW),
                    onHorizontalDragEnd: (_) =>
                        setState(() => _dragging = false),
                    onHorizontalDragCancel: () =>
                        setState(() => _dragging = false),
                    onTapDown: (d) => _emitFromNorm(d.localPosition.dx / barW),
                    child: SizedBox(
                      height: 34,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.centerLeft,
                        children: [
                          // Track + Fill
                          Container(
                            height: 24,
                            decoration: BoxDecoration(
                              color: tokens.sliderTrack,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: norm,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: tokens.sliderFill,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Vertical Bar -> Liquid Glass Lens on Drag
                          Positioned(
                            left: thumbCenterX - thumbW * 0.5,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 170),
                              curve: Curves.easeOutBack,
                              width: thumbW,
                              height: thumbH,
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(_dragging ? 10 : 6),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: _dragging ? 0.38 : 0.28,
                                    ),
                                    blurRadius: _dragging ? 14 : 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius:
                                    BorderRadius.circular(_dragging ? 10 : 6),
                                child: _dragging
                                    ? BackdropFilter(
                                        filter: ui.ImageFilter.blur(
                                            sigmaX: 5, sigmaY: 5),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: RadialGradient(
                                              center: const Alignment(0, -0.6),
                                              radius: 1.0,
                                              colors: [
                                                Colors.white
                                                    .withValues(alpha: 0.48),
                                                Colors.white
                                                    .withValues(alpha: 0.14),
                                              ],
                                            ),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.65),
                                              width: 1.1,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      )
                                    : const ColoredBox(color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        if (widget.hint != null) ...[
          const SizedBox(height: 5),
          Text(
            widget.hint!,
            style: TextStyle(fontSize: 11.8, color: tokens.textMuted),
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// 4. DISCRETE DOT-STEP SELECTOR (64506.jpg "â€¢ â€¢ â€¢ [ 2K ] â€¢")
// =============================================================================

class PocketDotStepSelector<T> extends StatelessWidget {
  const PocketDotStepSelector({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<PocketSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surface1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.hairline),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w500,
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final opt in options)
                  _DotStepItem(
                    label: opt.label,
                    active: opt.value == selected,
                    tokens: tokens,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(opt.value);
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DotStepItem extends StatelessWidget {
  const _DotStepItem({
    required this.label,
    required this.active,
    required this.tokens,
    required this.onTap,
  });

  final String label;
  final bool active;
  final PocketDesignTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        height: 32,
        constraints: BoxConstraints(minWidth: active ? 44 : 28),
        padding: EdgeInsets.symmetric(horizontal: active ? 13 : 0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? tokens.ctaBg : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: active
            ? Text(
                label,
                style: TextStyle(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w700,
                  color: tokens.ctaFg,
                ),
              )
            : Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: tokens.dotIdle,
                  shape: BoxShape.circle,
                ),
              ),
      ),
    );
  }
}

// =============================================================================
// 5. SPECTRUM ACCENT BAR (64505.gif)
// =============================================================================

class PocketSpectrumSlider extends StatelessWidget {
  const PocketSpectrumSlider({
    super.key,
    required this.hue,
    required this.onChanged,
  });

  /// Hue in degrees `[0..360)`.
  final double hue;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final norm = (hue / 360.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surface1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                void emit(double dx) {
                  final nextHue = ((dx / w).clamp(0.0, 1.0)) * 360.0;
                  onChanged(nextHue);
                }

                return GestureDetector(
                  onHorizontalDragUpdate: (d) => emit(d.localPosition.dx),
                  onTapDown: (d) => emit(d.localPosition.dx),
                  child: SizedBox(
                    height: 28,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 26,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFEF4444),
                                Color(0xFFF59E0B),
                                Color(0xFF10B981),
                                Color(0xFF38BDF8),
                                Color(0xFF6366F1),
                                Color(0xFFEC4899),
                                Color(0xFFEF4444),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: (norm * w - 11)
                              .clamp(2.0, math.max(2.0, w - 24.0)),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.22),
                              border:
                                  Border.all(color: Colors.white, width: 2.4),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x55000000), blurRadius: 8),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HSLColor.fromAHSL(1, hue % 360, 0.82, 0.56).toColor(),
              border: Border.all(color: tokens.hairlineStrong, width: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 6. UNIFIED ACTION BUTTONS, MINIMAL INPUTS & PICKER TRIGGERS
// =============================================================================

enum PocketButtonVariant { primary, secondary, warning, danger }

class PocketActionButton extends StatelessWidget {
  const PocketActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PocketButtonVariant.primary,
    this.icon,
    this.height = 44.0,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final PocketButtonVariant variant;
  final IconData? icon;
  final double height;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);

    final Color bg;
    final Color fg;
    switch (variant) {
      case PocketButtonVariant.primary:
        bg = tokens.ctaBg;
        fg = tokens.ctaFg;
        break;
      case PocketButtonVariant.secondary:
        bg = tokens.ctaSecondaryBg;
        fg = tokens.ctaSecondaryFg;
        break;
      case PocketButtonVariant.warning:
        bg = tokens.warning.withValues(alpha: 0.16);
        fg = tokens.isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
        break;
      case PocketButtonVariant.danger:
        bg = const Color(0xFFE11D48);
        fg = Colors.white;
        break;
    }

    return SizedBox(
      height: height,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: loading ? null : onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loading)
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                else if (icon != null)
                  Icon(icon, size: 16, color: fg),
                if (loading || icon != null) const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.6,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                      color: fg,
                    ),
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

/// Open, borderless input with clean top label and animated accent underline.
class PocketMinimalField extends StatefulWidget {
  const PocketMinimalField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.badgeText,
    this.helperText,
    this.minLines = 1,
    this.maxLines = 4,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? badgeText;
  final String? helperText;
  final int minLines;
  final int maxLines;

  @override
  State<PocketMinimalField> createState() => _PocketMinimalFieldState();
}

class _PocketMinimalFieldState extends State<PocketMinimalField> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final focused = _focus.hasFocus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 12.2,
                fontWeight: FontWeight.w600,
                color: tokens.textSecondary,
              ),
            ),
            if (widget.badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  widget.badgeText!,
                  style: TextStyle(
                    fontSize: 10.6,
                    fontWeight: FontWeight.w600,
                    color: tokens.accent,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: focused ? tokens.fieldFocusBg : tokens.fieldBg,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              bottom: BorderSide(
                color: focused ? tokens.accent : Colors.transparent,
                width: 1.6,
              ),
            ),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            style: TextStyle(
                fontSize: 14.2, height: 1.45, color: tokens.textStrong),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(color: tokens.textMuted),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ),
        if (widget.helperText != null) ...[
          const SizedBox(height: 5),
          Text(
            widget.helperText!,
            style: TextStyle(fontSize: 11.5, color: tokens.textMuted),
          ),
        ],
      ],
    );
  }
}

/// Frosted overlaid liquid-glass capsule designed to sit cleanly on top of
/// an outer [GlassPanel] without any Material tonal tint leak.
class _OverlaidGlassSurface extends StatelessWidget {
  const _OverlaidGlassSurface({
    this.width,
    this.height,
    required this.radius,
    this.padding,
    required this.child,
  });

  final double? width;
  final double? height;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(radius);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [
                  colors.onSurface.withValues(alpha: 0.14),
                  colors.onSurface.withValues(alpha: 0.06),
                ]
              : [
                  colors.surfaceContainerLowest.withValues(alpha: 0.90),
                  colors.surfaceContainerLowest.withValues(alpha: 0.56),
                ],
        ),
        border: Border.all(
          color: isDark
              ? colors.onSurface.withValues(alpha: 0.22)
              : colors.outlineVariant.withValues(alpha: 0.34),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.28 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: (height ?? 44) * 0.46,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        (isDark
                                ? colors.onSurface
                                : colors.surfaceContainerLowest)
                            .withValues(alpha: isDark ? 0.12 : 0.65),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (padding != null)
              Padding(padding: padding!, child: child)
            else
              child,
          ],
        ),
      ),
    );
  }
}

/// Clean trigger row replacing native Android dropdowns (pairs with `PocketGlassPickerSheet`).
class PocketGlassSelectRow extends StatelessWidget {
  const PocketGlassSelectRow({
    super.key,
    required this.value,
    required this.onTap,
    this.metaBadge,
    this.statusDotColor,
  });

  final String value;
  final VoidCallback onTap;
  final String? metaBadge;
  final Color? statusDotColor;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return _OverlaidGlassSurface(
      radius: 14,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                if (statusDotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusDotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: tokens.textStrong,
                    ),
                  ),
                ),
                if (metaBadge != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    metaBadge!,
                    style: TextStyle(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w600,
                      color: tokens.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Icon(Icons.keyboard_arrow_down_rounded,
                    size: 18, color: tokens.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
