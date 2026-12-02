import 'package:flutter/material.dart';

/// Pure-Dart VT100/xterm ANSI color & cursor emulator buffer for interactive
/// Termux & AVF Linux shell sessions.
class AnsiTerminalBuffer {
  AnsiTerminalBuffer({this.maxLines = 1200});

  final int maxLines;
  final List<_TermLine> _lines = [_TermLine()];
  int _cursorCol = 0;

  Color? _fg;
  Color? _bg;
  bool _bold = false;
  bool _dim = false;
  bool _underline = false;

  String _pendingEsc = '';

  List<String> get plainLines => [for (final l in _lines) l.plainText];

  String get plainText => plainLines.join('\n');

  void clear() {
    _lines
      ..clear()
      ..add(_TermLine());
    _cursorCol = 0;
    _pendingEsc = '';
  }

  void write(String chunk) {
    final data = _pendingEsc.isEmpty ? chunk : '$_pendingEsc$chunk';
    _pendingEsc = '';

    var i = 0;
    while (i < data.length) {
      final code = data.codeUnitAt(i);

      // ESC sequence
      if (code == 0x1B) {
        if (i + 1 >= data.length) {
          _pendingEsc = data.substring(i);
          return;
        }
        final next = data.codeUnitAt(i + 1);
        if (next == 0x5B) {
          // CSI: ESC [ ... finalByte (0x40..0x7E)
          var j = i + 2;
          while (j < data.length &&
              (data.codeUnitAt(j) < 0x40 || data.codeUnitAt(j) > 0x7E)) {
            j++;
          }
          if (j >= data.length) {
            _pendingEsc = data.substring(i);
            return;
          }
          final params = data.substring(i + 2, j);
          final cmd = data[j];
          _handleCsi(params, cmd);
          i = j + 1;
          continue;
        } else if (next == 0x5D) {
          // OSC: ESC ] ... BEL or ESC \
          var j = i + 2;
          var found = false;
          while (j < data.length) {
            if (data.codeUnitAt(j) == 0x07) {
              j++;
              found = true;
              break;
            }
            if (data.codeUnitAt(j) == 0x1B &&
                j + 1 < data.length &&
                data.codeUnitAt(j + 1) == 0x5C) {
              j += 2;
              found = true;
              break;
            }
            j++;
          }
          if (!found) {
            _pendingEsc = data.substring(i);
            return;
          }
          i = j;
          continue;
        } else {
          // 2-byte escape sequence
          i += 2;
          continue;
        }
      }

      if (code == 0x0D) {
        // CR
        _cursorCol = 0;
        i++;
        continue;
      }
      if (code == 0x0A) {
        // LF
        _lines.add(_TermLine());
        if (_lines.length > maxLines) {
          _lines.removeRange(0, _lines.length - maxLines);
        }
        _cursorCol = 0;
        i++;
        continue;
      }
      if (code == 0x08 || code == 0x7F) {
        // BS / DEL
        if (_cursorCol > 0) {
          _cursorCol--;
          _lines.last.truncateAt(_cursorCol);
        }
        i++;
        continue;
      }
      if (code == 0x07) {
        // BEL
        i++;
        continue;
      }
      if (code == 0x09) {
        // TAB -> spaces to next 4-col stop
        final spaces = 4 - (_cursorCol % 4);
        for (var s = 0; s < spaces; s++) {
          _putChar(' ');
        }
        i++;
        continue;
      }
      if (code < 0x20) {
        i++;
        continue;
      }

      _putChar(data[i]);
      i++;
    }
  }

  void _putChar(String ch) {
    final line = _lines.last;
    line.put(
      _cursorCol,
      _TermCell(
        char: ch,
        fg: _fg,
        bg: _bg,
        bold: _bold,
        dim: _dim,
        underline: _underline,
      ),
    );
    _cursorCol++;
  }

  void _handleCsi(String params, String cmd) {
    switch (cmd) {
      case 'm':
        _applySgr(params);
      case 'J':
        final p = int.tryParse(params) ?? 0;
        if (p == 2 || p == 3) {
          clear();
        }
      case 'K':
        _lines.last.truncateAt(_cursorCol);
      case 'H':
      case 'f':
        _cursorCol = 0;
      case 'G':
        final col = (int.tryParse(params) ?? 1) - 1;
        _cursorCol = col < 0 ? 0 : col;
      case 'D':
        final n = int.tryParse(params) ?? 1;
        _cursorCol = (_cursorCol - n).clamp(0, 10000);
      case 'C':
        final n = int.tryParse(params) ?? 1;
        _cursorCol += n;
    }
  }

  void _applySgr(String params) {
    if (params.isEmpty) {
      _resetStyle();
      return;
    }
    final codes = params.split(';').map((s) => int.tryParse(s) ?? 0).toList();
    for (var i = 0; i < codes.length; i++) {
      final c = codes[i];
      if (c == 0) {
        _resetStyle();
      } else if (c == 1) {
        _bold = true;
      } else if (c == 2) {
        _dim = true;
      } else if (c == 4) {
        _underline = true;
      } else if (c == 22) {
        _bold = false;
        _dim = false;
      } else if (c == 24) {
        _underline = false;
      } else if (c == 39) {
        _fg = null;
      } else if (c == 49) {
        _bg = null;
      } else if (c >= 30 && c <= 37) {
        _fg = _ansi16[c - 30];
      } else if (c >= 90 && c <= 97) {
        _fg = _ansi16[8 + (c - 90)];
      } else if (c >= 40 && c <= 47) {
        _bg = _ansi16[c - 40];
      } else if (c >= 100 && c <= 107) {
        _bg = _ansi16[8 + (c - 100)];
      } else if ((c == 38 || c == 48) && i + 2 < codes.length) {
        final isFg = c == 38;
        if (codes[i + 1] == 5) {
          final color = _xterm256(codes[i + 2]);
          if (isFg) {
            _fg = color;
          } else {
            _bg = color;
          }
          i += 2;
        } else if (codes[i + 1] == 2 && i + 4 < codes.length) {
          final color = Color.fromARGB(
            255,
            codes[i + 2].clamp(0, 255),
            codes[i + 3].clamp(0, 255),
            codes[i + 4].clamp(0, 255),
          );
          if (isFg) {
            _fg = color;
          } else {
            _bg = color;
          }
          i += 4;
        }
      }
    }
  }

  void _resetStyle() {
    _fg = null;
    _bg = null;
    _bold = false;
    _dim = false;
    _underline = false;
  }

  List<TextSpan> buildLineSpans(TextStyle baseStyle) {
    return [
      for (final line in _lines) line.toTextSpan(baseStyle),
    ];
  }

  static const List<Color> _ansi16 = [
    Color(0xFF282A36), // black
    Color(0xFFFF5555), // red
    Color(0xFF50FA7B), // green
    Color(0xFFF1FA8C), // yellow
    Color(0xFF6272A4), // blue
    Color(0xFFFF79C6), // magenta
    Color(0xFF8BE9FD), // cyan
    Color(0xFFF8F8F2), // white
    Color(0xFF6272A4), // bright black
    Color(0xFFFF6E6E), // bright red
    Color(0xFF69FF94), // bright green
    Color(0xFFFFFFA5), // bright yellow
    Color(0xFF8EA8FF), // bright blue
    Color(0xFFFF92DF), // bright magenta
    Color(0xFFA4FFFF), // bright cyan
    Color(0xFFFFFFFF), // bright white
  ];

  static Color _xterm256(int idx) {
    if (idx < 0) return _ansi16[7];
    if (idx < 16) return _ansi16[idx];
    if (idx >= 232) {
      final v = (8 + (idx - 232) * 10).clamp(0, 255);
      return Color.fromARGB(255, v, v, v);
    }
    final n = idx - 16;
    final r = (n ~/ 36) * 51;
    final g = ((n % 36) ~/ 6) * 51;
    final b = (n % 6) * 51;
    return Color.fromARGB(255, r, g, b);
  }
}

class _TermCell {
  final String char;
  final Color? fg;
  final Color? bg;
  final bool bold;
  final bool dim;
  final bool underline;

  const _TermCell({
    required this.char,
    this.fg,
    this.bg,
    this.bold = false,
    this.dim = false,
    this.underline = false,
  });

  bool sameStyle(_TermCell other) =>
      fg == other.fg &&
      bg == other.bg &&
      bold == other.bold &&
      dim == other.dim &&
      underline == other.underline;
}

class _TermLine {
  final List<_TermCell> cells = [];

  void put(int col, _TermCell cell) {
    while (cells.length < col) {
      cells.add(const _TermCell(char: ' '));
    }
    if (col == cells.length) {
      cells.add(cell);
    } else {
      cells[col] = cell;
    }
  }

  void truncateAt(int col) {
    if (col < cells.length) {
      cells.removeRange(col, cells.length);
    }
  }

  String get plainText => cells.map((c) => c.char).join();

  TextSpan toTextSpan(TextStyle baseStyle) {
    if (cells.isEmpty) {
      return TextSpan(text: ' ', style: baseStyle);
    }
    final children = <TextSpan>[];
    var runStart = 0;
    while (runStart < cells.length) {
      final first = cells[runStart];
      final sb = StringBuffer(first.char);
      var runEnd = runStart + 1;
      while (runEnd < cells.length && first.sameStyle(cells[runEnd])) {
        sb.write(cells[runEnd].char);
        runEnd++;
      }
      final fgColor = first.fg ?? baseStyle.color;
      children.add(
        TextSpan(
          text: sb.toString(),
          style: baseStyle.copyWith(
            color: first.dim ? fgColor?.withValues(alpha: 0.6) : fgColor,
            backgroundColor: first.bg,
            fontWeight: first.bold ? FontWeight.w700 : baseStyle.fontWeight,
            decoration: first.underline ? TextDecoration.underline : null,
          ),
        ),
      );
      runStart = runEnd;
    }
    return TextSpan(children: children);
  }
}
