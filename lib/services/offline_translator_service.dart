import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_ocr_service.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';
import '../core/widgets/ml_kit_consent.dart';

/// Metadata for an on-device ML Kit offline translation language pack.
class OfflineLanguage {
  final String code;
  final String name;
  final String nativeName;

  const OfflineLanguage(this.code, this.name, this.nativeName);
}

/// Thrown when an offline translation requires one or more language packs that
/// have not been downloaded to the device yet.
class TranslationPackMissingError implements Exception {
  final List<String> missingLanguageCodes;
  final String message;

  const TranslationPackMissingError(
    this.missingLanguageCodes, {
    required this.message,
  });

  @override
  String toString() => message;
}

class OfflineTranslationError implements Exception {
  final String message;
  const OfflineTranslationError(this.message);

  @override
  String toString() => message;
}

class OfflineTranslationResult {
  final String sourceText;
  final String translatedText;
  final String sourceLanguage;
  final String targetLanguage;
  final bool autoDetected;
  final Duration elapsed;

  const OfflineTranslationResult({
    required this.sourceText,
    required this.translatedText,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.autoDetected,
    required this.elapsed,
  });
}

abstract class OfflineTranslatorPlatform {
  Future<String?> identifyLanguage(String text);
  Future<List<String>> listDownloadedModels();
  Future<void> downloadModel(String languageCode, {bool wifiOnly = false});
  Future<void> deleteModel(String languageCode);
  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  });
}

class MethodChannelOfflineTranslatorPlatform
    implements OfflineTranslatorPlatform {
  static const _channel = MethodChannel('pocketllm_lite/translate');

  @override
  Future<String?> identifyLanguage(String text) async {
    await requireMlKitConsent();
    return _channel.invokeMethod<String>('identifyLanguage', {'text': text});
  }

  @override
  Future<List<String>> listDownloadedModels() async {
    // Opening a screen must not start ML Kit or interrupt with a question.
    if (!NetworkPolicyService().isMlKitAllowed) return const [];
    final result = await _channel.invokeListMethod<String>(
      'listDownloadedModels',
    );
    return result ?? const [];
  }

  @override
  Future<void> downloadModel(String languageCode,
      {bool wifiOnly = false}) async {
    await requireMlKitConsent();
    return _channel.invokeMethod<void>('downloadModel', {
      'language': languageCode,
      'wifiOnly': wifiOnly,
    });
  }

  @override
  Future<void> deleteModel(String languageCode) async {
    await requireMlKitConsent();
    return _channel.invokeMethod<void>('deleteModel', {
      'language': languageCode,
    });
  }

  @override
  Future<String> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    await requireMlKitConsent();
    final result = await _channel.invokeMethod<String>('translate', {
      'text': text,
      'source': sourceLanguage,
      'target': targetLanguage,
    });
    return result ?? '';
  }
}

/// On-device ML Kit offline translator + language detector + Camera OCR bridge.
///
/// Translation and language identification run 100% locally without unloading
/// the active LLM. Pack downloads (~30 MB each) are strictly gated behind
/// [NetworkPolicyService] so Strict Offline Mode is never violated.
class OfflineTranslatorService {
  static const String autoDetectCode = 'auto';

  static const List<OfflineLanguage> supportedLanguages = [
    OfflineLanguage('en', 'English', 'English'),
    OfflineLanguage('es', 'Spanish', 'Español'),
    OfflineLanguage('fr', 'French', 'Français'),
    OfflineLanguage('de', 'German', 'Deutsch'),
    OfflineLanguage('hi', 'Hindi', 'हिन्दी'),
    OfflineLanguage('zh', 'Chinese', '中文'),
    OfflineLanguage('ja', 'Japanese', '日本語'),
    OfflineLanguage('ko', 'Korean', '한국어'),
    OfflineLanguage('ar', 'Arabic', 'العربية'),
    OfflineLanguage('pt', 'Portuguese', 'Português'),
    OfflineLanguage('ru', 'Russian', 'Русский'),
    OfflineLanguage('it', 'Italian', 'Italiano'),
    OfflineLanguage('bn', 'Bengali', 'বাংলা'),
    OfflineLanguage('ur', 'Urdu', 'اردو'),
    OfflineLanguage('ta', 'Tamil', 'தமிழ்'),
    OfflineLanguage('te', 'Telugu', 'తెలుగు'),
    OfflineLanguage('mr', 'Marathi', 'मराठी'),
    OfflineLanguage('gu', 'Gujarati', 'ગુજરાતી'),
    OfflineLanguage('kn', 'Kannada', 'ಕನ್ನಡ'),
    OfflineLanguage('tr', 'Turkish', 'Türkçe'),
    OfflineLanguage('vi', 'Vietnamese', 'Tiếng Việt'),
    OfflineLanguage('th', 'Thai', 'ไทย'),
    OfflineLanguage('id', 'Indonesian', 'Bahasa Indonesia'),
    OfflineLanguage('ms', 'Malay', 'Bahasa Melayu'),
    OfflineLanguage('nl', 'Dutch', 'Nederlands'),
    OfflineLanguage('pl', 'Polish', 'Polski'),
    OfflineLanguage('uk', 'Ukrainian', 'Українська'),
    OfflineLanguage('sv', 'Swedish', 'Svenska'),
    OfflineLanguage('da', 'Danish', 'Dansk'),
    OfflineLanguage('no', 'Norwegian', 'Norsk'),
    OfflineLanguage('fi', 'Finnish', 'Suomi'),
    OfflineLanguage('cs', 'Czech', 'Čeština'),
    OfflineLanguage('el', 'Greek', 'Ελληνικά'),
    OfflineLanguage('he', 'Hebrew', 'עברית'),
    OfflineLanguage('fa', 'Persian', 'فارسی'),
    OfflineLanguage('ro', 'Romanian', 'Română'),
    OfflineLanguage('hu', 'Hungarian', 'Magyar'),
    OfflineLanguage('sk', 'Slovak', 'Slovenčina'),
    OfflineLanguage('bg', 'Bulgarian', 'Български'),
    OfflineLanguage('hr', 'Croatian', 'Hrvatski'),
    OfflineLanguage('ca', 'Catalan', 'Català'),
    OfflineLanguage('af', 'Afrikaans', 'Afrikaans'),
    OfflineLanguage('sw', 'Swahili', 'Kiswahili'),
    OfflineLanguage('tl', 'Tagalog', 'Tagalog'),
    OfflineLanguage('sq', 'Albanian', 'Shqip'),
    OfflineLanguage('be', 'Belarusian', 'Беларуская'),
    OfflineLanguage('cy', 'Welsh', 'Cymraeg'),
    OfflineLanguage('eo', 'Esperanto', 'Esperanto'),
    OfflineLanguage('et', 'Estonian', 'Eesti'),
    OfflineLanguage('ga', 'Irish', 'Gaeilge'),
    OfflineLanguage('gl', 'Galician', 'Galego'),
    OfflineLanguage('ht', 'Haitian Creole', 'Kreyòl Ayisyen'),
    OfflineLanguage('is', 'Icelandic', 'Íslenska'),
    OfflineLanguage('ka', 'Georgian', 'ქართული'),
    OfflineLanguage('lt', 'Lithuanian', 'Lietuvių'),
    OfflineLanguage('lv', 'Latvian', 'Latviešu'),
    OfflineLanguage('mk', 'Macedonian', 'Македонски'),
    OfflineLanguage('mt', 'Maltese', 'Malti'),
    OfflineLanguage('sl', 'Slovenian', 'Slovenščina'),
  ];

  static OfflineLanguage? languageForCode(String code) {
    final normalized = normalizeCode(code);
    for (final lang in supportedLanguages) {
      if (lang.code == normalized) return lang;
    }
    return null;
  }

  static String displayNameFor(String code) {
    if (code == autoDetectCode) return 'Auto-detect';
    return languageForCode(code)?.name ?? code.toUpperCase();
  }

  static String normalizeCode(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) return '';
    // Map BCP-47 region tags (e.g. zh-Hans, pt-BR, en-US) to ML Kit base codes.
    final base = trimmed.split(RegExp(r'[-_]')).first;
    if (base == 'fil') return 'tl';
    if (base == 'nb' || base == 'nn') return 'no';
    if (base == 'iw') return 'he';
    return base;
  }

  final OfflineTranslatorPlatform _platform;
  final LocalOcrService _ocrService;
  final NetworkPolicyService _networkPolicy;
  final bool Function() _isSupported;

  OfflineTranslatorService({
    OfflineTranslatorPlatform? platform,
    LocalOcrService? ocrService,
    NetworkPolicyService? networkPolicy,
    bool Function()? isSupported,
  })  : _platform = platform ?? MethodChannelOfflineTranslatorPlatform(),
        _ocrService = ocrService ?? LocalOcrService(),
        _networkPolicy = networkPolicy ?? NetworkPolicyService(),
        _isSupported = isSupported ?? (() => Platform.isAndroid);

  bool get isSupported => _isSupported();

  void _requireSupported() {
    if (!_isSupported()) {
      throw const OfflineTranslationError(
        'On-device ML Kit offline translation is currently available on Android.',
      );
    }
  }

  /// Identifies the language of [text] completely on-device.
  Future<String?> identifyLanguage(String text) async {
    _requireSupported();
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    try {
      final raw = await _platform.identifyLanguage(trimmed);
      if (raw == null || raw.trim().isEmpty) return null;
      final normalized = normalizeCode(raw);
      return languageForCode(normalized)?.code;
    } on PlatformException catch (error) {
      throw OfflineTranslationError(
        error.message ?? 'Could not identify the source language.',
      );
    }
  }

  /// Lists language codes whose ~30 MB offline packs are already installed.
  Future<Set<String>> listDownloadedLanguages() async {
    if (!_isSupported()) return const {};
    try {
      final codes = await _platform.listDownloadedModels();
      return codes.map(normalizeCode).where((c) => c.isNotEmpty).toSet();
    } on PlatformException {
      return const {};
    }
  }

  /// Downloads one offline language pack (~30 MB) after verifying
  /// [NetworkPolicyService] (respects Strict Offline Mode and records audit).
  Future<void> downloadLanguagePack(
    String languageCode, {
    bool wifiOnly = false,
  }) async {
    _requireSupported();
    final code = normalizeCode(languageCode);
    if (languageForCode(code) == null) {
      throw OfflineTranslationError('Unsupported language: $languageCode');
    }
    final decision = _networkPolicy.evaluateConnection(
      uri: Uri.https('dl.google.com', '/translate/offline/$code'),
      purpose: ConnectionPurpose.modelDownload,
      trigger: 'mlkit_translate_pack_download',
      infoSent: 'Offline translation language pack code ($code)',
    );
    if (!decision.allowed) {
      throw NetworkPolicyError(
        decision.reason ??
            'Offline translation pack download blocked by network policy.',
      );
    }
    try {
      await _platform.downloadModel(code, wifiOnly: wifiOnly);
    } on PlatformException catch (error) {
      throw OfflineTranslationError(
        error.message ?? 'Failed to download ${displayNameFor(code)} pack.',
      );
    }
  }

  /// Removes a downloaded offline language pack to reclaim storage.
  Future<void> deleteLanguagePack(String languageCode) async {
    _requireSupported();
    final code = normalizeCode(languageCode);
    try {
      await _platform.deleteModel(code);
    } on PlatformException catch (error) {
      throw OfflineTranslationError(
        error.message ?? 'Failed to delete ${displayNameFor(code)} pack.',
      );
    }
  }

  /// Translates [text] 100% offline. Throws [TranslationPackMissingError] when
  /// either the source or target pack has not been downloaded yet.
  Future<OfflineTranslationResult> translate({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    _requireSupported();
    final trimmed = text.trim();
    final target = normalizeCode(targetLanguage);
    if (languageForCode(target) == null) {
      throw OfflineTranslationError(
        'Unsupported target language: $targetLanguage',
      );
    }
    final sw = Stopwatch()..start();
    var autoDetected = false;
    var resolvedSource =
        sourceLanguage == autoDetectCode ? '' : normalizeCode(sourceLanguage);

    if (trimmed.isEmpty) {
      return OfflineTranslationResult(
        sourceText: text,
        translatedText: '',
        sourceLanguage: resolvedSource.isEmpty ? 'en' : resolvedSource,
        targetLanguage: target,
        autoDetected: false,
        elapsed: sw.elapsed,
      );
    }

    if (sourceLanguage == autoDetectCode) {
      autoDetected = true;
      final detected = await identifyLanguage(trimmed);
      resolvedSource = detected ?? 'en';
    }

    if (languageForCode(resolvedSource) == null) {
      throw OfflineTranslationError(
        'Unsupported source language: $resolvedSource',
      );
    }

    if (resolvedSource == target) {
      return OfflineTranslationResult(
        sourceText: text,
        translatedText: text,
        sourceLanguage: resolvedSource,
        targetLanguage: target,
        autoDetected: autoDetected,
        elapsed: sw.elapsed,
      );
    }

    try {
      final translated = await _platform.translate(
        text: trimmed,
        sourceLanguage: resolvedSource,
        targetLanguage: target,
      );
      return OfflineTranslationResult(
        sourceText: trimmed,
        translatedText: translated,
        sourceLanguage: resolvedSource,
        targetLanguage: target,
        autoDetected: autoDetected,
        elapsed: sw.elapsed,
      );
    } on PlatformException catch (error) {
      if (error.code == 'PACK_MISSING') {
        final rawDetails = error.details;
        final missing = rawDetails is List
            ? rawDetails.map((e) => normalizeCode(e.toString())).toList()
            : <String>[resolvedSource, target];
        final names = missing.map(displayNameFor).join(' & ');
        throw TranslationPackMissingError(
          missing,
          message: 'Download offline packs for $names (~30 MB each) first.',
        );
      }
      throw OfflineTranslationError(
        error.message ?? 'Offline translation failed.',
      );
    }
  }

  /// Extracts text from an image on-device via [LocalOcrService] and translates
  /// it offline into [targetLanguage].
  Future<OfflineTranslationResult> translateImageBytes({
    required Uint8List imageBytes,
    required String targetLanguage,
    String sourceLanguage = autoDetectCode,
  }) async {
    final ocr = await _ocrService.processImageBytes(imageBytes);
    return translate(
      text: ocr.rawText,
      sourceLanguage: sourceLanguage,
      targetLanguage: targetLanguage,
    );
  }
}

final offlineTranslatorServiceProvider = Provider<OfflineTranslatorService>(
  (ref) => OfflineTranslatorService(),
);
