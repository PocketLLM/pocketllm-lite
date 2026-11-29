import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'ascii_math_noise.dart';

/// Pre-baked 2x supersampled sprite atlas containing:
/// - `[0..28]`: `DENSITY_RAMP` monospace ASCII glyphs (`.,:;~!/|...W#@`)
/// - `[29..34]`: `WATER_GLYPHS` hydrodynamic droplets (`*`, `o`, `°`, `~`, `:`, `·`)
/// - `[35]`: Crisp solid white quad for Bayer-dithered ink blocks & voice tiles
/// - `[36]`: Soft radial Gaussian glow sprite for Ocean Dark phosphor bloom
///
/// Allows rendering the entire 8.2px ASCII/Bitmap grid + additive bloom in
/// 1–2 single `Canvas.drawRawAtlas` GPU batches with zero per-frame allocations!
class AsciiGlyphAtlas {
  AsciiGlyphAtlas._({
    required this.image,
    required this.tilePx,
    required this.densityGlyphCount,
    required this.waterGlyphOffset,
    required this.solidQuadIndex,
    required this.softGlowIndex,
  });

  final ui.Image image;
  final double tilePx;
  final int densityGlyphCount;
  final int waterGlyphOffset;
  final int solidQuadIndex;
  final int softGlowIndex;

  static AsciiGlyphAtlas? _cached;

  static AsciiGlyphAtlas ensureInitialized() {
    final existing = _cached;
    if (existing != null) return existing;

    const tile = 24.0;
    const ramp = AsciiEngineConstants.densityRamp;
    const water = AsciiEngineConstants.waterGlyphs;
    final totalTiles = ramp.length + water.length + 2;
    final width = (totalTiles * tile).round();
    final height = tile.round();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    );

    const glyphStyle = TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 16.0, // Supersampled ~2x for 8.2dp cell
      fontWeight: FontWeight.w700,
      fontFamily: 'monospace',
      height: 1.0,
    );

    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    void drawCenteredChar(String ch, int slot) {
      tp.text = TextSpan(text: ch, style: glyphStyle);
      tp.layout();
      final ox = slot * tile + (tile - tp.width) * 0.5;
      final oy = (tile - tp.height) * 0.5;
      tp.paint(canvas, Offset(ox, oy));
    }

    for (var i = 0; i < ramp.length; i++) {
      drawCenteredChar(ramp[i], i);
    }
    for (var j = 0; j < water.length; j++) {
      drawCenteredChar(water[j], ramp.length + j);
    }

    // Solid white square inset by 2px so linear sampling never bleeds neighbors.
    final solidSlot = ramp.length + water.length;
    canvas.drawRect(
      Rect.fromLTWH(solidSlot * tile + 2.0, 2.0, tile - 4.0, tile - 4.0),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    // Soft radial phosphor bloom sprite.
    final glowSlot = solidSlot + 1;
    final glowCenter = Offset(glowSlot * tile + tile * 0.5, tile * 0.5);
    final glowRadius = tile * 0.46;
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = ui.Gradient.radial(
          glowCenter,
          glowRadius,
          const <Color>[
            Color(0xFFFFFFFF),
            Color(0x66FFFFFF),
            Color(0x00FFFFFF),
          ],
          const <double>[0.0, 0.45, 1.0],
        ),
    );

    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();

    final created = AsciiGlyphAtlas._(
      image: image,
      tilePx: tile,
      densityGlyphCount: ramp.length,
      waterGlyphOffset: ramp.length,
      solidQuadIndex: solidSlot,
      softGlowIndex: glowSlot,
    );
    _cached = created;
    return created;
  }

  @pragma('vm:prefer-inline')
  void writeSourceRect(int spriteIdx, Float32List dst, int offset4,
      {bool insetQuad = false}) {
    final inset = insetQuad ? 3.0 : 0.5;
    final left = spriteIdx * tilePx + inset;
    final top = inset;
    final right = (spriteIdx + 1) * tilePx - inset;
    final bottom = tilePx - inset;
    dst[offset4] = left;
    dst[offset4 + 1] = top;
    dst[offset4 + 2] = right;
    dst[offset4 + 3] = bottom;
  }
}

/// Reusable zero-allocation grid & sprite batch compositor for the 8.2px
/// ASCII / Bayer-halftone Bitmap field.
class AsciiFieldCompositor {
  int gridCols = 0;
  int gridRows = 0;
  Float32List field = Float32List(0);
  Float32List _dotPoints = Float32List(0);
  int _dotCoordCount = 0;

  // Main sprite batch buffers (glyphs + squares + water particles)
  static const int _initialCap = 4096;
  Float32List _rst = Float32List(_initialCap * 4);
  Float32List _rects = Float32List(_initialCap * 4);
  Int32List _colors = Int32List(_initialCap);
  int _spriteCount = 0;

  // Additive Ocean Dark bloom sprite batch buffers
  Float32List _bloomRst = Float32List(_initialCap * 4);
  Float32List _bloomRects = Float32List(_initialCap * 4);
  Int32List _bloomColors = Int32List(_initialCap);
  int _bloomCount = 0;

  final Paint _dotPaint = Paint()
    ..strokeWidth = 1.3
    ..strokeCap = StrokeCap.square;

  final Paint _atlasPaint = Paint()..filterQuality = FilterQuality.low;

  void ensureGrid(double width, double height) {
    const cell = AsciiEngineConstants.cell;
    final cols = math.max(4, (width / cell).ceil());
    final rows = math.max(4, (height / cell).ceil());
    if (cols == gridCols && rows == gridRows) return;

    gridCols = cols;
    gridRows = rows;
    field = Float32List(cols * rows);

    // Precompute micro-dot coordinates (every 2nd row/col).
    final dotCols = (cols - 1 + 1) ~/ 2;
    final dotRows = (rows - 1 + 1) ~/ 2;
    _dotPoints = Float32List(math.max(0, dotCols * dotRows * 2));
    var idx = 0;
    for (var r = 1; r < rows; r += 2) {
      final py = r * cell + cell * 0.5;
      for (var c = 1; c < cols; c += 2) {
        if (idx + 1 < _dotPoints.length) {
          _dotPoints[idx++] = c * cell + cell * 0.5;
          _dotPoints[idx++] = py;
        }
      }
    }
    _dotCoordCount = idx;
  }

  void clearField() {
    field.fillRange(0, field.length, 0.0);
  }

  void drawMicroDotGrid(
    Canvas canvas, {
    required bool isDark,
    required int rCol,
    required int gCol,
    required int bCol,
    required double alphaScale,
  }) {
    if (_dotCoordCount <= 0) return;
    if (isDark) {
      final a = (0.16 * alphaScale * 255.0).round().clamp(0, 255);
      _dotPaint.color = Color.fromARGB(a, rCol, gCol, bCol);
    } else {
      final a = (0.11 * alphaScale * 255.0).round().clamp(0, 255);
      _dotPaint.color = Color.fromARGB(a, 17, 19, 24);
    }
    canvas.drawRawPoints(
      ui.PointMode.points,
      Float32List.sublistView(_dotPoints, 0, _dotCoordCount),
      _dotPaint,
    );
  }

  void _ensureMainCapacity(int needed) {
    if (needed <= _colors.length) return;
    final nextCap = math.max(needed, _colors.length * 2);
    final nextRst = Float32List(nextCap * 4)..setRange(0, _rst.length, _rst);
    final nextRects = Float32List(nextCap * 4)
      ..setRange(0, _rects.length, _rects);
    final nextColors = Int32List(nextCap)..setRange(0, _colors.length, _colors);
    _rst = nextRst;
    _rects = nextRects;
    _colors = nextColors;
  }

  void _ensureBloomCapacity(int needed) {
    if (needed <= _bloomColors.length) return;
    final nextCap = math.max(needed, _bloomColors.length * 2);
    final nextRst = Float32List(nextCap * 4)
      ..setRange(0, _bloomRst.length, _bloomRst);
    final nextRects = Float32List(nextCap * 4)
      ..setRange(0, _bloomRects.length, _bloomRects);
    final nextColors = Int32List(nextCap)
      ..setRange(0, _bloomColors.length, _bloomColors);
    _bloomRst = nextRst;
    _bloomRects = nextRects;
    _bloomColors = nextColors;
  }

  @pragma('vm:prefer-inline')
  static int _packArgb(int a, int r, int g, int b) =>
      ((a & 0xFF) << 24) | ((r & 0xFF) << 16) | ((g & 0xFF) << 8) | (b & 0xFF);

  void _pushMainSprite(
    AsciiGlyphAtlas atlas, {
    required int spriteIdx,
    required double cx,
    required double cy,
    required double targetSize,
    required int argb,
    bool insetQuad = false,
  }) {
    final i = _spriteCount++;
    _ensureMainCapacity(_spriteCount);
    final srcSpan = atlas.tilePx - (insetQuad ? 6.0 : 1.0);
    final scos = targetSize / srcSpan;
    final halfSrc = srcSpan * 0.5;
    final i4 = i * 4;
    _rst[i4] = scos;
    _rst[i4 + 1] = 0.0;
    _rst[i4 + 2] = cx - scos * halfSrc;
    _rst[i4 + 3] = cy - scos * halfSrc;
    atlas.writeSourceRect(spriteIdx, _rects, i4, insetQuad: insetQuad);
    _colors[i] = argb;
  }

  void _pushBloomSprite(
    AsciiGlyphAtlas atlas, {
    required double cx,
    required double cy,
    required double glowDiameter,
    required int argb,
  }) {
    final i = _bloomCount++;
    _ensureBloomCapacity(_bloomCount);
    final srcSpan = atlas.tilePx - 1.0;
    final scos = glowDiameter / srcSpan;
    final halfSrc = srcSpan * 0.5;
    final i4 = i * 4;
    _bloomRst[i4] = scos;
    _bloomRst[i4 + 1] = 0.0;
    _bloomRst[i4 + 2] = cx - scos * halfSrc;
    _bloomRst[i4 + 3] = cy - scos * halfSrc;
    atlas.writeSourceRect(atlas.softGlowIndex, _bloomRects, i4);
    _bloomColors[i] = argb;
  }

  /// Appends an arbitrary hydrodynamic water droplet / ripple glyph (`*`, `o`, `·`, etc.).
  void addWaterGlyph({
    required int waterGlyphIndex,
    required double x,
    required double y,
    required double size,
    required Color color,
  }) {
    final atlas = AsciiGlyphAtlas.ensureInitialized();
    final idx = atlas.waterGlyphOffset +
        (waterGlyphIndex % AsciiEngineConstants.waterGlyphs.length);
    _pushMainSprite(
      atlas,
      spriteIdx: idx,
      cx: x,
      cy: y,
      targetSize: size,
      argb: color.toARGB32(),
    );
  }

  /// Resets batch counters so caller can composite the field, add any water
  /// particles, and flush in a single GPU pass.
  void beginBatch() {
    _spriteCount = 0;
    _bloomCount = 0;
  }

  void buildFieldSprites({
    required bool isDark,
    required int rCol,
    required int gCol,
    required int bCol,
    required double timeSec,
    required double morphScramble,
    required double globalFade,
    required double voiceColorMix,
    required VoiceSpectrumPalette? voicePalette,
    required double stageCX,
    required double stageCY,
    required double stageScale,
  }) {
    final atlas = AsciiGlyphAtlas.ensureInitialized();
    const cell = AsciiEngineConstants.cell;
    final stepTick = (timeSec * 9.0).floor();
    final rampLen = atlas.densityGlyphCount;
    final hasVoiceColor = voiceColorMix > 0.01 && voicePalette != null;
    final invScale = 1.0 / math.max(1.0, stageScale);
    final glyphDrawSize = cell * 1.36;

    for (var r = 0; r < gridRows; r++) {
      final py = r * cell + cell * 0.5;
      final rowOff = r * gridCols;
      final bayerRow = AsciiEngineConstants.bayer4[r & 3];

      for (var c = 0; c < gridCols; c++) {
        final rawD = field[rowOff + c];
        if (rawD < 0.09) continue;

        final density = asciiClamp(rawD / 1.32, 0.0, 1.0);
        final shimmer = morphScramble > 0.1
            ? (((c * 7 + r * 13 + stepTick) % 5) - 2) * 0.06 * morphScramble
            : 0.0;
        final charIdx =
            (asciiClamp(density + shimmer, 0.0, 0.999) * rampLen).floor();
        final px = c * cell + cell * 0.5;

        int vR = 0, vG = 0, vB = 0;
        if (hasVoiceColor) {
          final packed = voicePalette.sampleCellPackedRgb(
            (px - stageCX) * invScale,
            (py - stageCY) * invScale,
            density,
            timeSec,
            isDark,
          );
          vR = (packed >> 16) & 0xFF;
          vG = (packed >> 8) & 0xFF;
          vB = packed & 0xFF;
        }

        if (!isDark) {
          // Bitmap Light: 4x4 Bayer ordered-dithered dark ink squares + ASCII edges
          final thresh = (bayerRow[c & 3] + 0.5) / 16.0;
          final drawSq = hasVoiceColor
              ? (density > 0.34 && density > thresh * 0.80)
              : (density > 0.52 && density > thresh);

          if (drawSq) {
            final sq = cell * asciiClamp(0.42 + density * 0.50, 0.42, 0.90);
            final baseR = density > 0.78
                ? 17
                : asciiLerp(17, rCol.toDouble(), 0.28).round();
            final baseG = density > 0.78
                ? 19
                : asciiLerp(19, gCol.toDouble(), 0.28).round();
            final baseB = density > 0.78
                ? 24
                : asciiLerp(24, bCol.toDouble(), 0.28).round();
            final fr = hasVoiceColor
                ? asciiLerp(baseR.toDouble(), vR.toDouble(), voiceColorMix)
                    .round()
                : baseR;
            final fg = hasVoiceColor
                ? asciiLerp(baseG.toDouble(), vG.toDouble(), voiceColorMix)
                    .round()
                : baseG;
            final fb = hasVoiceColor
                ? asciiLerp(baseB.toDouble(), vB.toDouble(), voiceColorMix)
                    .round()
                : baseB;
            final sqA = ((density > 0.76 ? 0.96 : 0.90) * globalFade * 255.0)
                .round()
                .clamp(0, 255);

            _pushMainSprite(
              atlas,
              spriteIdx: atlas.solidQuadIndex,
              cx: px,
              cy: py,
              targetSize: sq,
              argb: _packArgb(sqA, fr, fg, fb),
              insetQuad: true,
            );
          } else {
            final gBaseR = density > 0.38
                ? 17
                : asciiLerp(17, rCol.toDouble(), 0.44).round();
            final gBaseG = density > 0.38
                ? 19
                : asciiLerp(19, gCol.toDouble(), 0.44).round();
            final gBaseB = density > 0.38
                ? 24
                : asciiLerp(24, bCol.toDouble(), 0.44).round();
            final gr = hasVoiceColor
                ? asciiLerp(gBaseR.toDouble(), vR.toDouble(), voiceColorMix)
                    .round()
                : gBaseR;
            final gg = hasVoiceColor
                ? asciiLerp(gBaseG.toDouble(), vG.toDouble(), voiceColorMix)
                    .round()
                : gBaseG;
            final gb = hasVoiceColor
                ? asciiLerp(gBaseB.toDouble(), vB.toDouble(), voiceColorMix)
                    .round()
                : gBaseB;
            final gA = ((density > 0.38 ? 0.88 : (0.36 + density * 0.54)) *
                    globalFade *
                    255.0)
                .round()
                .clamp(0, 255);

            _pushMainSprite(
              atlas,
              spriteIdx: charIdx,
              cx: px,
              cy: py,
              targetSize: glyphDrawSize,
              argb: _packArgb(gA, gr, gg, gb),
            );
          }
        } else {
          // Ocean Dark: 4-tier luminous phosphor ASCII + soft additive bloom
          int dBaseR, dBaseG, dBaseB;
          double dA;
          if (density > 0.76) {
            dBaseR = 244;
            dBaseG = 249;
            dBaseB = 255;
            dA = 0.98;
          } else if (density > 0.48) {
            dBaseR = math.min(255, rCol + 95);
            dBaseG = math.min(255, gCol + 80);
            dBaseB = math.min(255, bCol + 65);
            dA = 0.94;
          } else if (density > 0.22) {
            dBaseR = rCol;
            dBaseG = gCol;
            dBaseB = bCol;
            dA = 0.84;
          } else {
            dBaseR = rCol;
            dBaseG = gCol;
            dBaseB = bCol;
            dA = 0.30 + density * 0.65;
          }

          final dr = hasVoiceColor
              ? asciiLerp(dBaseR.toDouble(), vR.toDouble(), voiceColorMix)
                  .round()
              : dBaseR;
          final dg = hasVoiceColor
              ? asciiLerp(dBaseG.toDouble(), vG.toDouble(), voiceColorMix)
                  .round()
              : dBaseG;
          final db = hasVoiceColor
              ? asciiLerp(dBaseB.toDouble(), vB.toDouble(), voiceColorMix)
                  .round()
              : dBaseB;

          if (hasVoiceColor && density > 0.46) {
            final tileSz = cell * asciiClamp(0.45 + density * 0.42, 0.45, 0.86);
            final tileA = (0.34 * voiceColorMix * globalFade * 255.0)
                .round()
                .clamp(0, 255);
            _pushMainSprite(
              atlas,
              spriteIdx: atlas.solidQuadIndex,
              cx: px,
              cy: py,
              targetSize: tileSz,
              argb: _packArgb(tileA, dr, dg, db),
              insetQuad: true,
            );
          }

          final mainA = (dA * globalFade * 255.0).round().clamp(0, 255);
          _pushMainSprite(
            atlas,
            spriteIdx: charIdx,
            cx: px,
            cy: py,
            targetSize: glyphDrawSize,
            argb: _packArgb(mainA, dr, dg, db),
          );

          // Soft phosphor halo for medium-to-high density cells
          if (density > 0.30) {
            final bloomStrength =
                hasVoiceColor ? asciiLerp(0.20, 0.30, voiceColorMix) : 0.20;
            final bloomA = (density * bloomStrength * globalFade * 255.0)
                .round()
                .clamp(0, 255);
            _pushBloomSprite(
              atlas,
              cx: px,
              cy: py,
              glowDiameter: cell * 3.1,
              argb: _packArgb(bloomA, dr, dg, db),
            );
          }
        }
      }
    }
  }

  void flushToCanvas(Canvas canvas, Size size) {
    final atlas = AsciiGlyphAtlas.ensureInitialized();
    final cull = Offset.zero & size;

    if (_bloomCount > 0) {
      canvas.drawRawAtlas(
        atlas.image,
        Float32List.sublistView(_bloomRst, 0, _bloomCount * 4),
        Float32List.sublistView(_bloomRects, 0, _bloomCount * 4),
        Int32List.sublistView(_bloomColors, 0, _bloomCount),
        BlendMode.modulate,
        cull,
        _atlasPaint,
      );
    }

    if (_spriteCount > 0) {
      canvas.drawRawAtlas(
        atlas.image,
        Float32List.sublistView(_rst, 0, _spriteCount * 4),
        Float32List.sublistView(_rects, 0, _spriteCount * 4),
        Int32List.sublistView(_colors, 0, _spriteCount),
        BlendMode.modulate,
        cull,
        _atlasPaint,
      );
    }
  }
}
