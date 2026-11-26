import 'dart:io';

import 'package:flutter/services.dart';

import 'local_ocr_service.dart';

/// Renders PDF pages to images. Android implementation uses `PdfRenderer`.
abstract class PdfPageRenderPlatform {
  Future<int> pageCount(String pdfPath);

  /// Renders [page] (0-based) about [width] pixels wide and returns the path of
  /// a PNG file. The caller deletes the file.
  Future<String> renderPage(String pdfPath, int page, int width);
}

class MethodChannelPdfPageRenderPlatform implements PdfPageRenderPlatform {
  static const _channel = MethodChannel('pocketllm_lite/pdf');

  @override
  Future<int> pageCount(String pdfPath) async =>
      (await _channel.invokeMethod<int>('pageCount', {'path': pdfPath})) ?? 0;

  @override
  Future<String> renderPage(String pdfPath, int page, int width) async {
    final path = await _channel.invokeMethod<String>('renderPage', {
      'path': pdfPath,
      'page': page,
      'width': width,
    });
    if (path == null || path.isEmpty) {
      throw const OcrError('The PDF page could not be rendered.');
    }
    return path;
  }
}

/// Reads the text of a scanned PDF by rendering each page and running the
/// on-device OCR on it. Used only when a PDF has no selectable text.
///
/// Everything stays on the phone. Pages are rendered one at a time and each
/// temporary image is deleted right after it is read.
class ScannedPdfReader {
  ScannedPdfReader({
    PdfPageRenderPlatform? renderer,
    OcrPlatform? ocr,
    bool Function()? isSupported,
    this.maxPages = 60,
    this.renderWidth = 1600,
  })  : _renderer = renderer ?? MethodChannelPdfPageRenderPlatform(),
        _ocr = ocr ?? MethodChannelOcrPlatform(),
        _isSupported = isSupported ?? (() => Platform.isAndroid);

  final PdfPageRenderPlatform _renderer;
  final OcrPlatform _ocr;
  final bool Function() _isSupported;

  /// Upper bound on pages read, so a huge scan cannot run for many minutes.
  final int maxPages;
  final int renderWidth;

  bool get isSupported => _isSupported();

  /// Returns the text of each page in order. A page with no recognizable text
  /// is an empty string. [onProgress] receives (pagesDone, pagesTotal).
  Future<List<String>> readPages(
    String pdfPath, {
    void Function(int done, int total)? onProgress,
  }) async {
    if (!_isSupported()) {
      throw const OcrError(
        'Reading scanned PDFs is currently available on Android only.',
      );
    }
    try {
      final total = await _renderer.pageCount(pdfPath);
      if (total <= 0) throw const OcrError('The PDF has no pages.');
      final pages = total > maxPages ? maxPages : total;
      final texts = <String>[];
      for (var page = 0; page < pages; page++) {
        final imagePath =
            await _renderer.renderPage(pdfPath, page, renderWidth);
        try {
          final result = await _ocr.recognize(imagePath);
          texts.add((result['text'] as String? ?? '').trim());
        } finally {
          final file = File(imagePath);
          if (await file.exists()) await file.delete();
        }
        onProgress?.call(page + 1, pages);
      }
      return texts;
    } on PlatformException catch (error) {
      throw OcrError(error.message ?? 'Reading the scanned PDF failed.');
    }
  }
}
