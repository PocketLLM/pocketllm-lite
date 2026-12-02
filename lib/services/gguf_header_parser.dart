import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Architecture metadata parsed directly from a GGUF v2/v3 file header without
/// loading any tensor weights into memory.
class GgufHeaderMetadata {
  final int version;
  final int tensorCount;
  final int kvCount;
  final String? architecture;
  final String? modelName;
  final int? layerCount;
  final int? embeddingLength;
  final int? attentionHeadCount;
  final int? attentionHeadCountKv;
  final int? contextLength;
  final int? slidingWindow;
  final int? vocabSize;
  final int? headDimOverride;

  const GgufHeaderMetadata({
    required this.version,
    required this.tensorCount,
    required this.kvCount,
    this.architecture,
    this.modelName,
    this.layerCount,
    this.embeddingLength,
    this.attentionHeadCount,
    this.attentionHeadCountKv,
    this.contextLength,
    this.slidingWindow,
    this.vocabSize,
    this.headDimOverride,
  });

  /// Effective attention head dimension (`head_dim`).
  int? get headDim {
    if (headDimOverride != null && headDimOverride! > 0) {
      return headDimOverride;
    }
    if (embeddingLength != null &&
        attentionHeadCount != null &&
        attentionHeadCount! > 0) {
      return embeddingLength! ~/ attentionHeadCount!;
    }
    return null;
  }

  /// Effective KV head count (falls back to [attentionHeadCount] for MHA).
  int? get effectiveKvHeads => attentionHeadCountKv ?? attentionHeadCount;

  bool get hasKvGeometry =>
      layerCount != null &&
      layerCount! > 0 &&
      headDim != null &&
      headDim! > 0 &&
      effectiveKvHeads != null &&
      effectiveKvHeads! > 0;
}

/// Pure-Dart GGUF v2/v3 binary header reader.
///
/// Reads only the leading metadata header (capped at [maxHeaderBytes]) so a
/// multi-gigabyte model can be inspected in milliseconds before loading.
class GgufHeaderParser {
  static const int defaultMaxHeaderBytes = 2 * 1024 * 1024;
  static const int _maxStringBytes = 256 * 1024;
  static const int _maxKvEntries = 4096;

  // GGUF metadata value types (spec: ggml-org/ggml GGUF v2/v3).
  static const int _typeUint8 = 0;
  static const int _typeInt8 = 1;
  static const int _typeUint16 = 2;
  static const int _typeInt16 = 3;
  static const int _typeUint32 = 4;
  static const int _typeInt32 = 5;
  static const int _typeFloat32 = 6;
  static const int _typeBool = 7;
  static const int _typeString = 8;
  static const int _typeArray = 9;
  static const int _typeUint64 = 10;
  static const int _typeInt64 = 11;
  static const int _typeFloat64 = 12;

  const GgufHeaderParser();

  Future<GgufHeaderMetadata?> parseFile(
    File file, {
    int maxHeaderBytes = defaultMaxHeaderBytes,
  }) async {
    if (!await file.exists()) return null;
    RandomAccessFile? handle;
    try {
      handle = await file.open(mode: FileMode.read);
      final length = await handle.length();
      if (length < 24) return null;
      final readLen = length < maxHeaderBytes ? length : maxHeaderBytes;
      final bytes = await handle.read(readLen);
      return parseBytes(bytes);
    } catch (_) {
      return null;
    } finally {
      await handle?.close();
    }
  }

  GgufHeaderMetadata? parseBytes(Uint8List bytes) {
    if (bytes.length < 24) return null;
    // Magic 'GGUF'
    if (bytes[0] != 0x47 ||
        bytes[1] != 0x47 ||
        bytes[2] != 0x55 ||
        bytes[3] != 0x46) {
      return null;
    }

    final reader = _ByteCursor(bytes);
    reader.skip(4);
    final version = reader.readUint32();
    if (version == null || version < 2 || version > 3) return null;

    final tensorCount = reader.readUint64();
    final kvCount = reader.readUint64();
    if (tensorCount == null || kvCount == null) return null;

    final kv = <String, Object?>{};
    final limit = kvCount < _maxKvEntries ? kvCount : _maxKvEntries;
    for (var i = 0; i < limit; i++) {
      final key = reader.readString(maxBytes: 512);
      if (key == null) break;
      final valueType = reader.readUint32();
      if (valueType == null) break;

      if (_isInterestingKey(key)) {
        final val = _readValue(reader, valueType, captureArrayLength: true);
        if (val == _eof) break;
        kv[key] = val;
      } else {
        if (!_skipValue(reader, valueType)) break;
      }
    }

    final arch = kv['general.architecture'] as String?;
    int? archInt(String suffix) {
      if (arch == null) return null;
      final raw = kv['$arch.$suffix'];
      return raw is int ? raw : null;
    }

    // Fallback: scan any key ending with the suffix if architecture wasn't first.
    int? findIntBySuffix(String suffix) {
      final direct = archInt(suffix);
      if (direct != null) return direct;
      for (final entry in kv.entries) {
        if (entry.key.endsWith('.$suffix') && entry.value is int) {
          return entry.value as int;
        }
      }
      return null;
    }

    final vocabSize = (kv['tokenizer.ggml.tokens_count'] as int?) ??
        (kv['tokenizer.ggml.tokens'] as int?) ??
        findIntBySuffix('vocab_size');

    return GgufHeaderMetadata(
      version: version,
      tensorCount: tensorCount,
      kvCount: kvCount,
      architecture: arch,
      modelName: kv['general.name'] as String?,
      layerCount: findIntBySuffix('block_count'),
      embeddingLength: findIntBySuffix('embedding_length'),
      attentionHeadCount: findIntBySuffix('attention.head_count'),
      attentionHeadCountKv: findIntBySuffix('attention.head_count_kv'),
      contextLength: findIntBySuffix('context_length'),
      slidingWindow: findIntBySuffix('attention.sliding_window'),
      vocabSize: vocabSize,
      headDimOverride: findIntBySuffix('attention.key_length') ??
          findIntBySuffix('attention.value_length'),
    );
  }

  static bool _isInterestingKey(String key) {
    return key == 'general.architecture' ||
        key == 'general.name' ||
        key == 'tokenizer.ggml.tokens' ||
        key == 'tokenizer.ggml.tokens_count' ||
        key.endsWith('.block_count') ||
        key.endsWith('.embedding_length') ||
        key.endsWith('.attention.head_count') ||
        key.endsWith('.attention.head_count_kv') ||
        key.endsWith('.attention.key_length') ||
        key.endsWith('.attention.value_length') ||
        key.endsWith('.attention.sliding_window') ||
        key.endsWith('.context_length') ||
        key.endsWith('.vocab_size');
  }

  static const Object _eof = Object();

  Object? _readValue(
    _ByteCursor reader,
    int valueType, {
    bool captureArrayLength = false,
  }) {
    switch (valueType) {
      case _typeUint8:
        return reader.readUint8() ?? _eof;
      case _typeInt8:
        return reader.readInt8() ?? _eof;
      case _typeUint16:
        return reader.readUint16() ?? _eof;
      case _typeInt16:
        return reader.readInt16() ?? _eof;
      case _typeUint32:
        return reader.readUint32() ?? _eof;
      case _typeInt32:
        return reader.readInt32() ?? _eof;
      case _typeFloat32:
        return reader.readFloat32() ?? _eof;
      case _typeBool:
        final b = reader.readUint8();
        return b == null ? _eof : b != 0;
      case _typeString:
        return reader.readString(maxBytes: _maxStringBytes) ?? _eof;
      case _typeUint64:
        return reader.readUint64() ?? _eof;
      case _typeInt64:
        return reader.readInt64() ?? _eof;
      case _typeFloat64:
        return reader.readFloat64() ?? _eof;
      case _typeArray:
        final elemType = reader.readUint32();
        final count = reader.readUint64();
        if (elemType == null || count == null) return _eof;
        if (!_skipArrayElements(reader, elemType, count)) {
          // Even if the array extends beyond our header window (e.g. vocab
          // tokens array), its declared element count is already known!
          return captureArrayLength ? count : _eof;
        }
        return captureArrayLength ? count : null;
      default:
        return _eof;
    }
  }

  bool _skipValue(_ByteCursor reader, int valueType) {
    final fixed = _fixedSize(valueType);
    if (fixed != null) return reader.skip(fixed);
    if (valueType == _typeString) {
      final len = reader.readUint64();
      if (len == null || len < 0) return false;
      return reader.skip(len);
    }
    if (valueType == _typeArray) {
      final elemType = reader.readUint32();
      final count = reader.readUint64();
      if (elemType == null || count == null || count < 0) return false;
      return _skipArrayElements(reader, elemType, count);
    }
    return false;
  }

  bool _skipArrayElements(_ByteCursor reader, int elemType, int count) {
    final fixed = _fixedSize(elemType);
    if (fixed != null) {
      return reader.skip(fixed * count);
    }
    for (var i = 0; i < count; i++) {
      if (!_skipValue(reader, elemType)) return false;
    }
    return true;
  }

  static int? _fixedSize(int type) => switch (type) {
        _typeUint8 || _typeInt8 || _typeBool => 1,
        _typeUint16 || _typeInt16 => 2,
        _typeUint32 || _typeInt32 || _typeFloat32 => 4,
        _typeUint64 || _typeInt64 || _typeFloat64 => 8,
        _ => null,
      };
}

class _ByteCursor {
  _ByteCursor(this._bytes)
      : _view = ByteData.sublistView(_bytes),
        _offset = 0;

  final Uint8List _bytes;
  final ByteData _view;
  int _offset;

  bool _has(int n) => n >= 0 && _offset + n <= _bytes.length;

  bool skip(int n) {
    if (!_has(n)) return false;
    _offset += n;
    return true;
  }

  int? readUint8() {
    if (!_has(1)) return null;
    final v = _view.getUint8(_offset);
    _offset += 1;
    return v;
  }

  int? readInt8() {
    if (!_has(1)) return null;
    final v = _view.getInt8(_offset);
    _offset += 1;
    return v;
  }

  int? readUint16() {
    if (!_has(2)) return null;
    final v = _view.getUint16(_offset, Endian.little);
    _offset += 2;
    return v;
  }

  int? readInt16() {
    if (!_has(2)) return null;
    final v = _view.getInt16(_offset, Endian.little);
    _offset += 2;
    return v;
  }

  int? readUint32() {
    if (!_has(4)) return null;
    final v = _view.getUint32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  int? readInt32() {
    if (!_has(4)) return null;
    final v = _view.getInt32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  int? readUint64() {
    if (!_has(8)) return null;
    final lo = _view.getUint32(_offset, Endian.little);
    final hi = _view.getUint32(_offset + 4, Endian.little);
    _offset += 8;
    if (hi > 0x1FFFFF) return null; // Avoid overflow beyond safe int range.
    return (hi << 32) | lo;
  }

  int? readInt64() {
    if (!_has(8)) return null;
    final v = _view.getInt64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  double? readFloat32() {
    if (!_has(4)) return null;
    final v = _view.getFloat32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  double? readFloat64() {
    if (!_has(8)) return null;
    final v = _view.getFloat64(_offset, Endian.little);
    _offset += 8;
    return v;
  }

  String? readString({required int maxBytes}) {
    final len = readUint64();
    if (len == null || len < 0 || !_has(len)) return null;
    if (len > maxBytes) {
      _offset += len;
      return '';
    }
    final text = utf8.decode(
      _bytes.sublist(_offset, _offset + len),
      allowMalformed: true,
    );
    _offset += len;
    return text;
  }
}
