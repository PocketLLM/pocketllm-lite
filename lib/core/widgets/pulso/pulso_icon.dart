import '../../../design_system/design_system.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';

import 'pulso_icon_data.g.dart';
import 'pulso_icon_model.dart';
import 'pulso_recipes.dart';

/// Lets a parent play an icon's motion from code (for example on tap).
class PulsoIconController {
  _PulsoIconState? _state;

  /// Plays the icon's motion once. Does nothing when the system asks for
  /// reduced motion.
  void play() => _state?._play();

  /// Returns the icon to its resting drawing immediately.
  void reset() => _state?._reset();
}

/// An animated icon from the PulsoIcon set (ISC licence, CityPulso).
///
/// Every icon has its own small motion. It rests as a clean 24 by 24 outline
/// icon, plays on hover (desktop), on [PulsoIconController.play], or once when
/// it appears if [playOnAppear] is true, and never moves when the system asks
/// for reduced motion.
class PulsoIcon extends StatefulWidget {
  const PulsoIcon(
    this.name, {
    super.key,
    this.size,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
    this.playOnHover = true,
    this.playOnAppear = false,
    this.loop = false,
    this.controller,
  });

  /// Icon key such as `send` or `message-circle`. See [PulsoIcons].
  final String name;
  final double? size;
  final Color? color;
  final double strokeWidth;

  /// Spoken by screen readers. When null the icon is treated as decoration.
  final String? semanticLabel;
  final bool playOnHover;
  final bool playOnAppear;

  /// Keeps replaying the motion (for progress indicators). Stops under
  /// reduced motion.
  final bool loop;
  final PulsoIconController? controller;

  /// Whether [name] is part of the bundled set.
  static bool exists(String name) => pulsoIconData.containsKey(name);

  @override
  State<PulsoIcon> createState() => _PulsoIconState();
}

class _PulsoIconState extends State<PulsoIcon>
    with SingleTickerProviderStateMixin {
  /// Created the first time the icon actually plays, so the many icons that
  /// never animate do not each hold a ticker.
  AnimationController? _controller;
  late _PreparedIcon? _icon;

  @override
  void initState() {
    super.initState();
    _prepare();
    widget.controller?._state = this;
    if (widget.playOnAppear || widget.loop) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _play());
    }
  }

  void _prepare() {
    _icon = _PreparedIcon.of(widget.name);
  }

  AnimationController _ensureController() {
    return _controller ??= AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds:
            (((_icon?.totalSeconds ?? 0.01) * 1000).ceil()).clamp(10, 4000),
      ),
    );
  }

  @override
  void didUpdateWidget(PulsoIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
    if (oldWidget.name != widget.name) {
      _controller?.dispose();
      _controller = null;
      _prepare();
    }
  }

  @override
  void dispose() {
    widget.controller?._state = null;
    _controller?.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  void _play() {
    if (!mounted || _icon == null || _reduceMotion) return;
    final controller = _ensureController();
    if (widget.loop) {
      controller.repeat();
    } else {
      controller.forward(from: 0);
    }
    // The painter was built without an animation until now.
    if (mounted) setState(() {});
  }

  void _reset() {
    if (!mounted) return;
    _controller?.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconTheme = IconTheme.of(context);
    final size = widget.size ?? iconTheme.size ?? 24;
    final color =
        widget.color ?? iconTheme.color ?? theme.colorScheme.onSurface;
    final icon = _icon;

    Widget child;
    if (icon == null) {
      assert(false, 'Unknown PulsoIcon "${widget.name}"');
      child = AppIcon(AppIcons.helpOutline, size: size, color: color);
    } else {
      child = SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _PulsoPainter(
            icon: icon,
            color: color,
            strokeWidth: widget.strokeWidth,
            animation: _controller ?? kAlwaysDismissedAnimation,
          ),
        ),
      );
    }

    if (widget.playOnHover) {
      child = MouseRegion(
        onEnter: (_) => _play(),
        onExit: (_) => _reset(),
        child: child,
      );
    }
    final label = widget.semanticLabel;
    return label == null
        ? ExcludeSemantics(child: child)
        : Semantics(label: label, image: true, child: child);
  }
}

/// An icon button whose icon plays its motion when pressed. Meets the 48 dp
/// touch target requirement through [IconButton].
class PulsoIconButton extends StatefulWidget {
  const PulsoIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size,
    this.color,
    this.filled = false,
  });

  final String icon;
  final VoidCallback? onPressed;

  /// Required: it is both the tooltip and the screen reader label.
  final String tooltip;
  final double? size;
  final Color? color;

  /// Uses a filled tonal style instead of a plain icon button.
  final bool filled;

  @override
  State<PulsoIconButton> createState() => _PulsoIconButtonState();
}

class _PulsoIconButtonState extends State<PulsoIconButton> {
  final _controller = PulsoIconController();

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final child = PulsoIcon(
      widget.icon,
      size: widget.size ?? 24,
      color: widget.color,
      controller: _controller,
    );
    void handle() {
      _controller.play();
      onPressed?.call();
    }

    final callback = onPressed == null ? null : handle;
    return widget.filled
        ? IconButton.filledTonal(
            onPressed: callback,
            tooltip: widget.tooltip,
            icon: child,
          )
        : IconButton(
            onPressed: callback,
            tooltip: widget.tooltip,
            icon: child,
          );
  }
}

class _PreparedNode {
  _PreparedNode(this.node, this.path, this.state, this.fill);

  final PulsoNode node;
  final Path path;
  final PulsoRecipeState? state;
  final bool fill;
  double? _length;

  double get length {
    return _length ??= path
        .computeMetrics()
        .fold<double>(0, (sum, metric) => sum + metric.length);
  }
}

/// Parsed geometry and recipes for one icon, cached for the app's lifetime.
class _PreparedIcon {
  _PreparedIcon(this.nodes, this.svgState, this.svgMotion, this.totalSeconds);

  final List<_PreparedNode> nodes;
  final PulsoRecipeState? svgState;
  final PulsoMotion? svgMotion;
  final double totalSeconds;

  static final Map<String, _PreparedIcon?> _cache = {};

  static _PreparedIcon? of(String name) {
    return _cache.putIfAbsent(name, () {
      final data = pulsoIconData[name];
      if (data == null) return null;
      var total = 0.0;
      final nodes = <_PreparedNode>[];
      for (final node in data.nodes) {
        final state = node.motion == null ? null : pulsoRecipeFor(node.motion!);
        if (state != null) total = math.max(total, state.totalSeconds);
        final fill = node.attrs['fill'];
        nodes.add(
          _PreparedNode(
            node,
            buildShapePath(node),
            state,
            fill != null && fill != 'none',
          ),
        );
      }
      final svgState = data.svg == null ? null : pulsoRecipeFor(data.svg!);
      if (svgState != null) total = math.max(total, svgState.totalSeconds);
      return _PreparedIcon(nodes, svgState, data.svg, total);
    });
  }
}

/// Builds the outline of one SVG-like shape in the 24 by 24 viewBox.
Path buildShapePath(PulsoNode node) {
  double n(String key, [double fallback = 0]) =>
      double.tryParse(node.attrs[key] ?? '') ?? fallback;
  switch (node.tag) {
    case 'path':
      return parseSvgPathData(node.attrs['d'] ?? '');
    case 'line':
      return Path()
        ..moveTo(n('x1'), n('y1'))
        ..lineTo(n('x2'), n('y2'));
    case 'circle':
      return Path()
        ..addOval(
            Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')));
    case 'ellipse':
      return Path()
        ..addOval(
          Rect.fromCenter(
            center: Offset(n('cx'), n('cy')),
            width: n('rx') * 2,
            height: n('ry') * 2,
          ),
        );
    case 'rect':
      final rect = Rect.fromLTWH(n('x'), n('y'), n('width'), n('height'));
      final rx = n('rx', n('ry'));
      final ry = n('ry', rx);
      return rx > 0 || ry > 0
          ? (Path()..addRRect(RRect.fromRectXY(rect, rx, ry)))
          : (Path()..addRect(rect));
    case 'polyline':
    case 'polygon':
      final numbers = RegExp(r'-?\d*\.?\d+')
          .allMatches(node.attrs['points'] ?? '')
          .map((m) => double.parse(m.group(0)!))
          .toList();
      final path = Path();
      for (var i = 0; i + 1 < numbers.length; i += 2) {
        i == 0
            ? path.moveTo(numbers[i], numbers[i + 1])
            : path.lineTo(numbers[i], numbers[i + 1]);
      }
      if (node.tag == 'polygon') path.close();
      return path;
    default:
      return Path();
  }
}

/// The part of [path] between the [start] and [end] fractions of its total
/// length, across all of its sub-paths.
Path extractFraction(Path path, double total, double start, double end) {
  final from = (start * total).clamp(0.0, total);
  final to = (end * total).clamp(0.0, total);
  final result = Path();
  if (to <= from) return result;
  var offset = 0.0;
  for (final metric in path.computeMetrics()) {
    final contourStart = offset;
    final contourEnd = offset + metric.length;
    offset = contourEnd;
    if (contourEnd < from || contourStart > to) continue;
    result.addPath(
      metric.extractPath(
        math.max(from - contourStart, 0),
        math.min(to - contourStart, metric.length),
      ),
      Offset.zero,
    );
  }
  return result;
}

class _PulsoPainter extends CustomPainter {
  _PulsoPainter({
    required this.icon,
    required this.color,
    required this.strokeWidth,
    required this.animation,
  }) : super(repaint: animation);

  final _PreparedIcon icon;
  final Color color;
  final double strokeWidth;
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = animation.value * icon.totalSeconds;
    final playing = animation.value > 0 && animation.value < 1;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final svgState = icon.svgState;
    final svgMotion = icon.svgMotion;
    var svgOpacity = 1.0;
    if (playing && svgState != null && svgMotion != null) {
      _applyTransform(canvas, svgState, svgMotion, seconds);
      svgOpacity = svgState.sample(PulsoProp.opacity, seconds);
    }
    for (final prepared in icon.nodes) {
      final state = prepared.state;
      final motion = prepared.node.motion;
      var opacity = svgOpacity;
      var path = prepared.path;
      canvas.save();
      if (playing && state != null && motion != null) {
        _applyTransform(canvas, state, motion, seconds);
        opacity *= state.sample(PulsoProp.opacity, seconds);
        final drawn = state.sample(PulsoProp.pathLength, seconds);
        final offset = state.sample(PulsoProp.pathOffset, seconds);
        if (drawn < 1 || offset != 0) {
          path = extractFraction(path, prepared.length, offset, offset + drawn);
        }
      }
      if (opacity > 0.004) {
        final tint = color.withValues(alpha: color.a * opacity.clamp(0.0, 1.0));
        if (prepared.fill) {
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.fill
              ..color = tint,
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = tint,
        );
      }
      canvas.restore();
    }
    canvas.restore();
  }

  void _applyTransform(
    Canvas canvas,
    PulsoRecipeState state,
    PulsoMotion motion,
    double seconds,
  ) {
    final x = state.sample(PulsoProp.x, seconds);
    final y = state.sample(PulsoProp.y, seconds);
    final rotate = state.sample(PulsoProp.rotate, seconds);
    final scale = state.sample(PulsoProp.scale, seconds);
    final scaleX = state.sample(PulsoProp.scaleX, seconds) * scale;
    final scaleY = state.sample(PulsoProp.scaleY, seconds) * scale;
    final skewY = state.sample(PulsoProp.skewY, seconds);
    if (x == 0 &&
        y == 0 &&
        rotate == 0 &&
        scaleX == 1 &&
        scaleY == 1 &&
        skewY == 0) {
      return;
    }
    final matrix = Matrix4.identity()
      ..translateByDouble(motion.ox + x, motion.oy + y, 0, 1)
      ..rotateZ(rotate * math.pi / 180)
      ..scaleByDouble(scaleX, scaleY, 1, 1);
    if (skewY != 0) {
      matrix.multiply(
          Matrix4.identity()..setEntry(1, 0, math.tan(skewY * math.pi / 180)));
    }
    matrix.translateByDouble(-motion.ox, -motion.oy, 0, 1);
    canvas.transform(matrix.storage);
  }

  @override
  bool shouldRepaint(_PulsoPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}
