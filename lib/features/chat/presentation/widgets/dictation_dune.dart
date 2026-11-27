import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Dictation Dune, after the web component by Louis Studios.
///
/// While someone dictates, the voice level is a mound of monospace grains at
/// the bottom edge. Every recognised word is carried out of the mound by a
/// stream of grains that lands on the word's own letters, which then sharpen
/// from a smear into text. Drawn on one canvas with one ticker.
class DictationDune extends StatefulWidget {
  const DictationDune({
    super.key,
    required this.text,
    required this.level,
    required this.listening,
    this.height = 132,
    this.placeholder = 'Go ahead…',
  });

  /// Words recognised so far in this dictation.
  final String text;

  /// Live input level, 0 to 1.
  final ValueListenable<double> level;
  final bool listening;
  final double height;
  final String placeholder;

  @override
  State<DictationDune> createState() => _DictationDuneState();
}

const String _ramp = r"/|()1?jtfrxnuvczYUJCLQ0OZmwqpdbkhao*#MW&8%B@$";
const String _dust = ";:+~=-'";
const int _maxGrains = 440;
const int _grainsPerWord = 110;

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);
double _smooth(double a, double b, double v) {
  final t = _clamp01((v - a) / (b - a));
  return t * t * (3 - 2 * t);
}

final Float32List _noiseTable = () {
  final t = Float32List(512);
  var s = 1234567;
  for (var i = 0; i < 512; i++) {
    s = (s * 1664525 + 1013904223) & 0xFFFFFFFF;
    t[i] = s / 4294967296;
  }
  return t;
}();
double _nh(int i, int j, int k) =>
    _noiseTable[(i * 73 + j * 151 + k * 211) & 511];
double _noise3(double x, double y, double z) {
  final xi = x.floor(), yi = y.floor(), zi = z.floor();
  var fx = x - xi, fy = y - yi, fz = z - zi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  fz = fz * fz * (3 - 2 * fz);
  final a = _nh(xi, yi, zi) + (_nh(xi + 1, yi, zi) - _nh(xi, yi, zi)) * fx;
  final b = _nh(xi, yi + 1, zi) +
      (_nh(xi + 1, yi + 1, zi) - _nh(xi, yi + 1, zi)) * fx;
  final c = _nh(xi, yi, zi + 1) +
      (_nh(xi + 1, yi, zi + 1) - _nh(xi, yi, zi + 1)) * fx;
  final d = _nh(xi, yi + 1, zi + 1) +
      (_nh(xi + 1, yi + 1, zi + 1) - _nh(xi, yi + 1, zi + 1)) * fx;
  final e = a + (b - a) * fy, f = c + (d - c) * fy;
  return e + (f - e) * fz;
}

class _Word {
  _Word(this.id, this.text, this.fly);
  final int id;
  final String text;
  final bool fly;
  Rect box = Rect.zero;
  double born = double.infinity; // engine time the flight starts
  bool launched = false;
}

class _Grain {
  _Grain(this.sx, this.sy, this.cx, this.cy, this.tx, this.ty, this.t0,
      this.dur, this.jx, this.jy, this.w);
  final double sx, sy, cx, cy, tx, ty, t0, dur, jx, jy, w;
}

class _Flight {
  _Flight(this.word, this.born, this.grains);
  final _Word word;
  final double born;
  final List<_Grain> grains;
}

class _DictationDuneState extends State<DictationDune>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_frame);
  final ValueNotifier<int> _repaint = ValueNotifier(0);
  final math.Random _rnd = math.Random(99);

  // Engine state, as in the original.
  double _t = 0;
  Duration _last = Duration.zero;
  double _rise = 0, _floorW = 0, _l = 0, _lv = 0, _spout = 0, _lean = 0;
  bool _reduced = false;
  int _grainCount = 0;
  final List<_Flight> _flights = [];
  double _listenAt = 0;

  // Words.
  final List<_Word> _words = [];
  int _nextId = 1;
  bool _mounted = false;
  Size _size = Size.zero;
  TextStyle? _style;

  // Glyph atlas for the mound.
  ui.Image? _atlas;
  String _atlasKey = '';
  double _acw = 0, _ach = 0;

  double _gauss() =>
      (_rnd.nextDouble() + _rnd.nextDouble() + _rnd.nextDouble() - 1.5) / 1.5;

  @override
  void initState() {
    super.initState();
    _syncWords(widget.text);
    _mounted = true;
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void didUpdateWidget(DictationDune oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _syncWords(widget.text);
    if (widget.listening && !oldWidget.listening) _listenAt = _t;
    if (!_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    _atlas?.dispose();
    super.dispose();
  }

  /// Keeps words that did not change; new trailing words fly in.
  void _syncWords(String text) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    final list = tokens.toList();
    var k = 0;
    while (k < _words.length && k < list.length && _words[k].text == list[k]) {
      k++;
    }
    _words.removeRange(k, _words.length);
    for (var i = k; i < list.length; i++) {
      final word = _Word(
        _nextId++,
        list[i],
        _mounted && !_reduced && list.length - i <= 8,
      );
      word.born = _t + (i - k) * 0.09;
      _words.add(word);
    }
  }

  void _frame(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : ((elapsed - _last).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _last = elapsed;
    _t += dt;

    // A gentle swell while listening so the dune breathes in a quiet room.
    final idle = 0.14 + 0.07 * math.sin(_t * 2.3);
    final target =
        widget.listening ? math.max(idle, _clamp01(widget.level.value)) : 0.0;
    final want = widget.listening ? 1.0 : 0.0;
    if (_reduced) {
      _rise = want;
      _floorW = want;
      _l += (target - _l) * math.min(1, dt * 3);
      _spout = 0;
    } else {
      _rise += (want - _rise) * (1 - math.exp(-dt * (want > 0 ? 5 : 4.2)));
      if (want > 0) _floorW += (1 - _floorW) * (1 - math.exp(-dt * 6));
      _lv += (240 * (target - _l) - 20 * _lv) * dt;
      _l += _lv * dt;
      _spout *= math.exp(-dt * 3.4);
      _lean *= math.exp(-dt * 2.5);
    }

    for (final word in _words) {
      if (word.fly &&
          !word.launched &&
          _t >= word.born - 0.09 &&
          word.box != Rect.zero) {
        word.launched = true;
        unawaited(_launch(word));
      }
    }
    for (var i = _flights.length - 1; i >= 0; i--) {
      if (_t - _flights[i].born > 1.16) {
        _grainCount -= _flights[i].grains.length;
        _flights.removeAt(i);
      }
    }

    _repaint.value++;
    final busy = widget.listening ||
        _rise > 0.004 ||
        _flights.isNotEmpty ||
        _words.any((w) => w.fly && _t - w.born < 1.2);
    if (!busy) _ticker.stop();
  }

  ({double hm, double wm, double cx}) _moundParams() {
    final w = _size.width, h = _size.height;
    return (
      hm: h * _rise * (0.085 + 0.43 * _clamp01(_l)),
      wm: w * (0.225 + 0.03 * _clamp01(_l)),
      cx: w / 2 + _lean * w,
    );
  }

  double _heightAt(double x, ({double hm, double wm, double cx}) m) {
    final u = (x - m.cx) / m.wm;
    final au = u.abs();
    final sp = math.min(1.0, _spout);
    final tm = _reduced ? 0.0 : _t;
    final tri = au < 1
        ? math.min(1.0, 1.09 * math.pow(1 - au, 1 + 0.3 * sp).toDouble())
        : 0.0;
    final wob = 1 + 0.26 * (_noise3(x * 0.022, tm * 1.25, 3.7) - 0.5);
    final lumpAt = 0.46 * math.sin(tm * 0.83 + 1.3);
    final lump = 0.2 *
        math.exp(-((u - lumpAt) * (u - lumpAt)) / 0.07) *
        (0.5 + 0.5 * math.sin(tm * 1.9));
    final spt = 0.34 * sp * math.exp(-(u * u) / 0.035);
    return m.hm * (tri * wob + lump * (au < 1 ? 1 : 0) + spt);
  }

  /// Samples the word's letters and sends a stream of grains to them.
  Future<void> _launch(_Word word) async {
    final style = _style;
    if (style == null) return;
    const g = 2.15;
    final box = word.box;
    final sw = (box.width / g).ceil() + 2, sh = (box.height / g).ceil() + 2;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(1 / g);
    final painter = TextPainter(
      text: TextSpan(
        text: word.text,
        style: style.copyWith(color: const Color(0xFF000000)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(g, g));
    painter.dispose();
    final image = recorder.endRecording().toImageSync(sw, sh);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    if (!mounted || data == null) return;

    var pts = <Offset>[];
    for (var py = 0; py < sh; py++) {
      for (var px = 0; px < sw; px++) {
        if (data.getUint8((py * sw + px) * 4 + 3) > 78) {
          pts.add(Offset(box.left + (px - 1) * g, box.top + (py - 1) * g));
        }
      }
    }
    final room =
        math.max(12, math.min(_grainsPerWord, _maxGrains - _grainCount));
    if (pts.length > room) {
      final n = pts.length;
      pts = [
        for (var k = 0; k < room; k++)
          pts[(((k + _rnd.nextDouble()) / room) * n).floor().clamp(0, n - 1)],
      ];
    }
    final m = _moundParams();
    final born = _t;
    final grains = <_Grain>[];
    for (final p in pts) {
      final sx = m.cx + _gauss() * _size.width * 0.06;
      final hh = math.max(3.0, _heightAt(sx, m));
      final sy = _size.height - 4 - hh * (0.5 + 0.5 * _rnd.nextDouble());
      final lead = (p.dx - box.left) / math.max(1, box.width);
      final dist = (p - Offset(sx, sy)).distance;
      grains.add(
        _Grain(
          sx,
          sy,
          sx + (p.dx - sx) * (0.2 + 0.24 * _rnd.nextDouble()) + _gauss() * 5,
          p.dy + (sy - p.dy) * (0.02 + 0.12 * _rnd.nextDouble()) + _gauss() * 5,
          p.dx,
          p.dy,
          born + lead * 0.12 + _rnd.nextDouble() * 0.26,
          0.21 + (dist / _size.width) * 0.13 + _rnd.nextDouble() * 0.08,
          _gauss() * 4.5,
          _gauss() * 2.2,
          0.85 + _rnd.nextDouble() * 0.3,
        ),
      );
    }
    _grainCount += grains.length;
    _flights.add(_Flight(word, born, grains));
    _spout = math.min(1.3, _spout + 0.55);
    _lean += (_clamp01((box.center.dx - _size.width / 2) / _size.width + 0.5) -
            0.5) *
        0.03;
    word.born = born;
    if (!_ticker.isActive) _ticker.start();
  }

  void _ensureAtlas(Color color, double cw, double ch, double dpr) {
    final key = '${color.toARGB32()}|$cw|$ch|$dpr';
    if (key == _atlasKey && _atlas != null) return;
    const chars = _ramp + _dust;
    final pw = (cw * dpr).ceil() + 2.0, ph = (ch * dpr).ceil() + 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (var i = 0; i < chars.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: chars[i],
          style: TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w600,
            fontSize: ch * dpr * 0.98,
            height: 1,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(i * pw + (pw - tp.width) / 2, (ph - tp.height) / 2),
      );
      tp.dispose();
    }
    _atlas?.dispose();
    _atlas = recorder
        .endRecording()
        .toImageSync((pw * chars.length).ceil(), ph.ceil());
    _atlasKey = key;
    _acw = pw;
    _ach = ph;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    _style = theme.textTheme.bodyMedium?.copyWith(
      fontSize: 16,
      height: 1.28,
      color: colors.onSurface,
    );
    if (!_ticker.isActive && (widget.listening || _rise > 0)) _ticker.start();

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _size = Size(constraints.maxWidth, widget.height);
          return Semantics(
            liveRegion: true,
            label: widget.text.isEmpty ? 'Listening' : widget.text,
            child: CustomPaint(
              size: _size,
              painter: _DunePainter(
                state: this,
                repaint: _repaint,
                ink: colors.onSurface,
                muted: colors.onSurfaceVariant,
                dpr: MediaQuery.devicePixelRatioOf(context),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DunePainter extends CustomPainter {
  _DunePainter({
    required this.state,
    required Listenable repaint,
    required this.ink,
    required this.muted,
    required this.dpr,
  }) : super(repaint: repaint);

  final _DictationDuneState state;
  final Color ink;
  final Color muted;
  final double dpr;

  static const double _textLeft = 6, _textTop = 6, _textRight = 64;

  @override
  void paint(Canvas canvas, Size size) {
    final s = state;
    final style = s._style;
    if (style == null || size.isEmpty) return;
    canvas.clipRect(Offset.zero & size);

    _paintStatus(canvas, size, style);
    _layoutWords(size, style);
    final scroll = _paintWords(canvas, size, style);
    _paintMound(canvas, size);
    _paintGrains(canvas, scroll);
  }

  void _paintStatus(Canvas canvas, Size size, TextStyle style) {
    final s = state;
    if (!state.widget.listening) return;
    final secs = (s._t - s._listenAt).floor().clamp(0, 5999);
    final label = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: style.copyWith(
          fontSize: 11,
          color: muted,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final x = size.width - 8 - tp.width;
    tp.paint(canvas, Offset(x, _textTop + 4));
    final dot = 2.1 * (s._reduced ? 1 : 1 + 0.3 * _clamp01(s._l));
    canvas.drawCircle(
      Offset(x - 8, _textTop + 4 + tp.height / 2),
      dot,
      Paint()..color = ink,
    );
    tp.dispose();
  }

  void _layoutWords(Size size, TextStyle style) {
    final words = state._words;
    if (words.isEmpty) return;
    final text = words.map((w) => w.text).join(' ');
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - _textLeft - _textRight);
    var offset = 0;
    for (final word in words) {
      final boxes = tp.getBoxesForSelection(
        TextSelection(
            baseOffset: offset, extentOffset: offset + word.text.length),
      );
      if (boxes.isNotEmpty) {
        final r = boxes.first.toRect();
        word.box = r.shift(const Offset(_textLeft, _textTop));
      }
      offset += word.text.length + 1;
    }
    tp.dispose();
  }

  /// Paints the words; returns how far the text scrolled up to keep the
  /// newest line in view.
  double _paintWords(Canvas canvas, Size size, TextStyle style) {
    final s = state;
    final words = s._words;
    if (words.isEmpty) {
      if (state.widget.listening) {
        final fade = _smooth(0.5, 0.82, s._t - s._listenAt);
        final tp = TextPainter(
          text: TextSpan(
            text: state.widget.placeholder,
            style: style.copyWith(color: muted.withValues(alpha: 0.7 * fade)),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, const Offset(_textLeft, _textTop));
        tp.dispose();
      }
      return 0;
    }
    final bottomLimit = size.height * 0.52;
    final lastBottom = words.last.box.bottom;
    final scroll = math.max(0.0, lastBottom - bottomLimit);
    canvas.save();
    canvas.translate(0, -scroll);
    for (final word in words) {
      double opacity = 1, blur = 0;
      if (word.fly) {
        final a = s._t - word.born;
        if (!word.launched || a < 0) {
          opacity = 0;
        } else {
          opacity = _smooth(0.78, 0.97, a);
          blur = 2.9 * (1 - _smooth(0.9, 1.14, a));
        }
      }
      if (opacity <= 0.003) continue;
      final paint = Paint()
        ..color = (style.color ?? ink).withValues(alpha: opacity);
      if (blur > 0.05) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      }
      final tp = TextPainter(
        text: TextSpan(
          text: word.text,
          style: style.copyWith(color: null, foreground: paint),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, word.box.topLeft);
      tp.dispose();
    }
    canvas.restore();
    return scroll;
  }

  void _paintMound(Canvas canvas, Size size) {
    final s = state;
    if (s._rise < 0.004) return;
    const cw = 5.08, ch = 8.5;
    final w = size.width, h = size.height;
    final cols = (w / cw / 2).floor() * 2 + 1;
    final rowsMax = ((h * 0.74) / ch).ceil();
    final x0 = w / 2 - ((cols - 1) / 2) * cw;
    final yb = h - 5.6;
    s._ensureAtlas(ink, cw, ch, dpr);
    final atlas = s._atlas;
    if (atlas == null) return;

    final m = s._moundParams();
    final fade = state.widget.listening
        ? _smooth(0, 0.8, s._rise)
        : _smooth(0, 0.3, s._rise);
    final floorHalf = w * 0.375 * s._floorW;
    final tz = s._reduced ? 0.0 : s._t * 1.5;
    const n = _ramp.length;

    final transforms = <RSTransform>[];
    final rects = <Rect>[];
    final tints = <Color>[];
    final scale = 1 / dpr;
    void place(int index, double x, double y, double alpha) {
      if (alpha <= 0.01) return;
      rects.add(Rect.fromLTWH(index * s._acw, 0, s._acw, s._ach));
      transforms.add(
        RSTransform.fromComponents(
          rotation: 0,
          scale: scale,
          anchorX: s._acw / 2,
          anchorY: s._ach / 2,
          translateX: x,
          translateY: y,
        ),
      );
      tints.add(Color.fromRGBO(255, 255, 255, _clamp01(alpha)));
    }

    for (var i = 0; i < cols; i++) {
      final x = x0 + i * cw;
      final hr = (s._heightAt(x, m) +
              (_noise3(i * 0.9, tz * 1.4, 9.1) - 0.5) * ch * 0.7) /
          ch;
      final fu = floorHalf > 1 ? (x - w / 2).abs() / floorHalf : 9.0;
      final top = math.min(rowsMax - 1, hr.ceil() + 3);
      for (var j = 0; j <= top; j++) {
        var v = -1.0;
        if (hr > j - 0.12 && (j > 0 || hr > 0.5)) {
          v = _clamp01((hr - j + 0.45) / 1.6);
        }
        if (j == 0 && fu < 1) {
          final fd = 0.84 * (1 - math.pow(fu, 5));
          if (fd > v) v = fd.toDouble();
        }
        final nz =
            _clamp01((_noise3(i * 1.73, j * 1.37 + 20, tz) - 0.5) * 1.7 + 0.5);
        final y = yb - j * ch;
        if (v < 0) {
          final over = j - hr;
          if (j == 0 || over > 2.6 || hr < 0.55) continue;
          if (_nh(i, j, (tz * 2.2).floor()) > 0.972) {
            place(n + ((i * 7 + j * 3) % _dust.length), x, y, 0.32 * fade);
          }
          continue;
        }
        final idx = math.min(n - 1, ((v * 0.79 + nz * 0.21) * n).floor());
        place(idx, x, y, (0.24 + 0.76 * math.pow(v, 1.35)) * fade);
      }
    }
    if (rects.isEmpty) return;
    canvas.drawAtlas(
      atlas,
      transforms,
      rects,
      tints,
      BlendMode.modulate,
      null,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _paintGrains(Canvas canvas, double scroll) {
    final s = state;
    if (s._flights.isEmpty) return;
    final t = s._t;
    final fill = Paint()..color = ink;
    final stroke = Paint()
      ..color = ink
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    Offset pos(_Grain g, double time, [List<int>? state]) {
      final u = (time - g.t0) / g.dur;
      if (u >= 1) {
        final k = 1 - math.exp(-(time - g.t0 - g.dur) * 13);
        state?.add(2);
        return Offset(g.tx + g.jx * (1 - k), g.ty + g.jy * (1 - k) - scroll);
      }
      if (u <= 0) {
        state?.add(0);
        return Offset(g.sx, g.sy);
      }
      state?.add(1);
      final e = 1 - math.pow(1 - math.pow(u, 1.4), 2.3);
      final a = (1 - e) * (1 - e), b = 2 * (1 - e) * e, c = e * e;
      // The landing spot moves with the text scroll.
      final ty = g.ty + g.jy - scroll;
      return Offset(
        a * g.sx + b * g.cx + c * (g.tx + g.jx),
        a * g.sy + b * (g.cy - scroll * e) + c * ty,
      );
    }

    for (final flight in s._flights) {
      final age = t - flight.born;
      final dotFade = 1 - _smooth(0.8, 0.98, age);
      for (final g in flight.grains) {
        final phase = <int>[];
        final p = pos(g, t, phase);
        if (phase.first == 0) continue;
        if (phase.first == 1) {
          final prev = pos(g, t - 0.012);
          final speed = (p - prev).distance;
          if (speed > 1.5) {
            stroke.color =
                ink.withValues(alpha: math.min(0.4, 0.1 + speed / 24));
            canvas.drawLine(prev, p, stroke);
          }
          final z = 2.5 * g.w;
          fill.color = ink.withValues(alpha: 0.07);
          canvas.drawCircle(p, z * 1.3, fill);
          fill.color = ink;
          canvas.drawRect(
              Rect.fromCenter(center: p, width: z, height: z), fill);
        } else {
          const z = 1.3;
          fill.color = ink.withValues(alpha: 0.13 * dotFade);
          canvas.drawCircle(p, z * 1.5, fill);
          fill.color = ink.withValues(alpha: _clamp01(dotFade));
          canvas.drawRect(
              Rect.fromCenter(center: p, width: z, height: z), fill);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DunePainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.muted != muted;
}
