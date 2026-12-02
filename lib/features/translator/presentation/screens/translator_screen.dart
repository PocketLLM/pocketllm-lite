import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/widgets/ml_kit_consent.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/local_ocr_service.dart';
import '../../../../services/network_gateway.dart';
import '../../../../services/offline_translator_service.dart';
import '../../../chat/presentation/providers/chat_provider.dart';

/// On-device ML Kit offline text & camera translator in the shared Liquid Glass
/// design system. Runs without unloading the active LLM.
class TranslatorScreen extends ConsumerStatefulWidget {
  const TranslatorScreen({super.key});

  @override
  ConsumerState<TranslatorScreen> createState() => _TranslatorScreenState();
}

class _TranslatorScreenState extends ConsumerState<TranslatorScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final FlutterTts _tts = FlutterTts();

  String _sourceLang = OfflineTranslatorService.autoDetectCode;
  String _targetLang = 'es';
  Set<String> _downloadedPacks = const {};
  bool _loadingPacks = true;
  bool _translating = false;
  bool _downloadingPack = false;
  bool _scanningImage = false;
  String _translatedText = '';
  String? _detectedSourceCode;
  Duration? _lastElapsed;
  List<String> _missingPacks = const [];
  String? _statusMessage;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  /// Everything on this screen runs on Google ML Kit, so ask before using it.
  Future<void> _start() async {
    if (!mounted) return;
    if (!await askMlKitConsent()) {
      if (mounted && context.canPop()) context.pop();
      return;
    }
    await _refreshPacks();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _inputController.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _refreshPacks() async {
    final service = ref.read(offlineTranslatorServiceProvider);
    final packs = await service.listDownloadedLanguages();
    if (!mounted) return;
    setState(() {
      _downloadedPacks = packs;
      _loadingPacks = false;
    });
  }

  void _onInputChanged(String _) {
    _debounce?.cancel();
    if (_inputController.text.trim().isEmpty) {
      setState(() {
        _translatedText = '';
        _detectedSourceCode = null;
        _lastElapsed = null;
        _missingPacks = const [];
        _statusMessage = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 320), _runTranslate);
  }

  Future<void> _runTranslate() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    final service = ref.read(offlineTranslatorServiceProvider);
    setState(() {
      _translating = true;
      _missingPacks = const [];
      _statusMessage = null;
    });
    try {
      final result = await service.translate(
        text: text,
        sourceLanguage: _sourceLang,
        targetLanguage: _targetLang,
      );
      if (!mounted) return;
      setState(() {
        _translatedText = result.translatedText;
        _detectedSourceCode =
            result.autoDetected ? result.sourceLanguage : null;
        _lastElapsed = result.elapsed;
        _translating = false;
      });
    } on TranslationPackMissingError catch (err) {
      if (!mounted) return;
      setState(() {
        _missingPacks = err.missingLanguageCodes;
        _statusMessage = err.message;
        _translating = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _statusMessage = err.toString();
        _translating = false;
      });
    }
  }

  Future<void> _scanAndTranslate(ImageSource source) async {
    HapticFeedback.selectionClick();
    final service = ref.read(offlineTranslatorServiceProvider);
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 2048,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _scanningImage = true;
        _statusMessage = null;
        _missingPacks = const [];
      });
      final bytes = await picked.readAsBytes();
      final result = await service.translateImageBytes(
        imageBytes: bytes,
        sourceLanguage: _sourceLang,
        targetLanguage: _targetLang,
      );
      if (!mounted) return;
      _inputController.text = result.sourceText;
      setState(() {
        _translatedText = result.translatedText;
        _detectedSourceCode =
            result.autoDetected ? result.sourceLanguage : null;
        _lastElapsed = result.elapsed;
        _scanningImage = false;
      });
    } on TranslationPackMissingError catch (err) {
      if (!mounted) return;
      setState(() {
        _missingPacks = err.missingLanguageCodes;
        _statusMessage = err.message;
        _scanningImage = false;
      });
    } on OcrError catch (err) {
      if (!mounted) return;
      setState(() {
        _statusMessage = err.message;
        _scanningImage = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _statusMessage = err.toString();
        _scanningImage = false;
      });
    }
  }

  Future<void> _downloadMissingPacks(List<String> codes) async {
    if (codes.isEmpty || _downloadingPack) return;
    final service = ref.read(offlineTranslatorServiceProvider);
    setState(() {
      _downloadingPack = true;
      _statusMessage =
          'Downloading ${codes.map(OfflineTranslatorService.displayNameFor).join(' & ')}…';
    });
    try {
      for (final code in codes) {
        await service.downloadLanguagePack(code);
      }
      await _refreshPacks();
      if (!mounted) return;
      setState(() {
        _downloadingPack = false;
        _missingPacks = const [];
        _statusMessage = null;
      });
      if (_inputController.text.trim().isNotEmpty) {
        await _runTranslate();
      }
    } on NetworkPolicyError catch (err) {
      if (!mounted) return;
      setState(() {
        _downloadingPack = false;
        _statusMessage =
            '${err.message}. Turn off Strict Offline Mode briefly to download language packs.';
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _downloadingPack = false;
        _statusMessage = err.toString();
      });
    }
  }

  void _swapLanguages() {
    if (_sourceLang == OfflineTranslatorService.autoDetectCode &&
        _detectedSourceCode == null) {
      return;
    }
    HapticFeedback.selectionClick();
    final effectiveSource =
        _sourceLang == OfflineTranslatorService.autoDetectCode
            ? _detectedSourceCode!
            : _sourceLang;
    final prevOutput = _translatedText;
    setState(() {
      _sourceLang = _targetLang;
      _targetLang = effectiveSource;
      _detectedSourceCode = null;
      if (prevOutput.isNotEmpty) {
        _inputController.text = prevOutput;
        _translatedText = '';
      }
    });
    if (_inputController.text.trim().isNotEmpty) {
      _runTranslate();
    }
  }

  Future<void> _openLanguagePicker({required bool isSource}) async {
    HapticFeedback.selectionClick();
    final selected = await showGlassSheet<String>(
      context: context,
      builder: (sheetCtx) => _LanguagePickerSheet(
        title: isSource ? 'Source language' : 'Target language',
        selectedCode: isSource ? _sourceLang : _targetLang,
        includeAutoDetect: isSource,
        downloadedPacks: _downloadedPacks,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isSource) {
        _sourceLang = selected;
        if (_sourceLang == _targetLang) {
          _targetLang = _sourceLang == 'en' ? 'es' : 'en';
        }
      } else {
        _targetLang = selected;
        if (_sourceLang == _targetLang) {
          _sourceLang = OfflineTranslatorService.autoDetectCode;
        }
      }
    });
    if (_inputController.text.trim().isNotEmpty) {
      _runTranslate();
    }
  }

  Future<void> _openPackManager() async {
    HapticFeedback.selectionClick();
    await showGlassSheet<void>(
      context: context,
      builder: (_) => _OfflinePackManagerSheet(
        initialDownloaded: _downloadedPacks,
        onChanged: _refreshPacks,
      ),
    );
  }

  Future<void> _speakTranslation() async {
    if (_translatedText.trim().isEmpty) return;
    HapticFeedback.selectionClick();
    await _tts.setLanguage(_targetLang);
    await _tts.speak(_translatedText);
  }

  void _sendToChat() {
    if (_translatedText.trim().isEmpty) return;
    HapticFeedback.selectionClick();
    final prompt =
        'Explain or refine this ${OfflineTranslatorService.displayNameFor(_targetLang)} translation:\n\n'
        'Original: ${_inputController.text.trim()}\n'
        'Translation: $_translatedText';
    ref.read(chatProvider.notifier).sendMessage(prompt);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/chat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final service = ref.watch(offlineTranslatorServiceProvider);
    final canSwap = _sourceLang != OfflineTranslatorService.autoDetectCode ||
        _detectedSourceCode != null;

    return AppPage(
      title: 'Translator',
      actions: [
        IconButton(
          tooltip: 'Offline language packs',
          icon: const Icon(LucideIcons.download),
          onPressed: _openPackManager,
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (!service.isSupported)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlassPanel(
                radius: 24,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.info,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'ML Kit offline packs run natively on Android devices. On desktop, use the Offline Translator persona preset.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Language selector bar (symmetric GlassPanel)
          GlassPanel(
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: _LanguagePillButton(
                      label:
                          OfflineTranslatorService.displayNameFor(_sourceLang),
                      subtitle: _detectedSourceCode != null
                          ? 'Detected ${OfflineTranslatorService.displayNameFor(_detectedSourceCode!)}'
                          : (_sourceLang ==
                                  OfflineTranslatorService.autoDetectCode
                              ? 'On-device'
                              : (_downloadedPacks.contains(_sourceLang)
                                  ? 'Offline ready'
                                  : 'Pack needed')),
                      onTap: () => _openLanguagePicker(isSource: true),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: IconButton(
                      tooltip: 'Swap languages',
                      onPressed: canSwap ? _swapLanguages : null,
                      icon: Icon(
                        LucideIcons.arrowLeftRight,
                        size: 18,
                        color: canSwap
                            ? colors.onSurface
                            : colors.onSurfaceVariant.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _LanguagePillButton(
                      label:
                          OfflineTranslatorService.displayNameFor(_targetLang),
                      subtitle: _downloadedPacks.contains(_targetLang)
                          ? 'Offline ready'
                          : 'Pack needed',
                      onTap: () => _openLanguagePicker(isSource: false),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Source input card + Camera / Photo OCR actions
          GlassPanel(
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'SOURCE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      if (_inputController.text.isNotEmpty)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Clear text',
                          icon: Icon(
                            LucideIcons.x,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          onPressed: () {
                            _inputController.clear();
                            _onInputChanged('');
                          },
                        ),
                    ],
                  ),
                  TextField(
                    controller: _inputController,
                    onChanged: _onInputChanged,
                    maxLines: 6,
                    minLines: 3,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _runTranslate(),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurface,
                      height: 1.4,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'Type, paste, or scan text to translate offline…',
                      hintStyle: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _CompactGlassAction(
                        icon: LucideIcons.camera,
                        label: _scanningImage ? 'Scanning…' : 'Camera',
                        onTap: _scanningImage
                            ? null
                            : () => _scanAndTranslate(ImageSource.camera),
                      ),
                      const SizedBox(width: 8),
                      _CompactGlassAction(
                        icon: LucideIcons.image,
                        label: 'Photo',
                        onTap: _scanningImage
                            ? null
                            : () => _scanAndTranslate(ImageSource.gallery),
                      ),
                      const Spacer(),
                      _CompactGlassAction(
                        icon: LucideIcons.languages,
                        label: _translating ? 'Working…' : 'Translate',
                        emphasized: true,
                        onTap: _translating ? null : _runTranslate,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Missing pack / status card
          if (_statusMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: GlassPanel(
                radius: 24,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _statusMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurface,
                          height: 1.4,
                        ),
                      ),
                      if (_missingPacks.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        LiquidGlassPrimaryButton(
                          label: _downloadingPack
                              ? 'Downloading pack…'
                              : 'Download offline pack',
                          icon: _downloadingPack ? null : LucideIcons.download,
                          onPressed: _downloadingPack
                              ? null
                              : () => _downloadMissingPacks(_missingPacks),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          // Output card
          GlassPanel(
            radius: 26,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        OfflineTranslatorService.displayNameFor(_targetLang)
                            .toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 0.7,
                          fontWeight: FontWeight.w700,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (_lastElapsed != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${_lastElapsed!.inMilliseconds} ms · offline',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (_translating || _scanningImage)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SelectableText(
                    _translatedText.isEmpty
                        ? 'Translation appears here instantly without unloading your active LLM.'
                        : _translatedText,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: _translatedText.isEmpty
                          ? colors.onSurfaceVariant.withValues(alpha: 0.7)
                          : colors.onSurface,
                      height: 1.45,
                    ),
                  ),
                  if (_translatedText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _CompactGlassAction(
                          icon: LucideIcons.copy,
                          label: 'Copy',
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: _translatedText),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Translation copied'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _CompactGlassAction(
                          icon: LucideIcons.volume2,
                          label: 'Speak',
                          onTap: _speakTranslation,
                        ),
                        const Spacer(),
                        _CompactGlassAction(
                          icon: LucideIcons.messageSquare,
                          label: 'Ask LLM',
                          onTap: _sendToChat,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Offline packs footer summary
          GlassPanel(
            radius: 24,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _openPackManager,
                child: Row(
                  children: [
                    const LiquidGlassIconBadge(
                      icon: LucideIcons.hardDriveDownload,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offline language packs',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),
                          Text(
                            _loadingPacks
                                ? 'Checking device storage…'
                                : '${_downloadedPacks.length} installed · ~30 MB each · 59 languages',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguagePillButton extends StatelessWidget {
  const _LanguagePillButton({
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  LucideIcons.chevronDown,
                  size: 14,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactGlassAction extends StatelessWidget {
  const _CompactGlassAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bg = emphasized
        ? colors.onSurface
        : colors.surfaceContainerHighest.withValues(alpha: 0.55);
    final fg = emphasized ? colors.surface : colors.onSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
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

class _LanguagePickerSheet extends StatefulWidget {
  const _LanguagePickerSheet({
    required this.title,
    required this.selectedCode,
    required this.includeAutoDetect,
    required this.downloadedPacks,
  });

  final String title;
  final String selectedCode;
  final bool includeAutoDetect;
  final Set<String> downloadedPacks;

  @override
  State<_LanguagePickerSheet> createState() => _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends State<_LanguagePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = OfflineTranslatorService.supportedLanguages.where((lang) {
      if (q.isEmpty) return true;
      return lang.name.toLowerCase().contains(q) ||
          lang.nativeName.toLowerCase().contains(q) ||
          lang.code.contains(q);
    }).toList(growable: false);

    return LiquidGlassSheetBody(
      title: widget.title,
      children: [
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Search 59 offline languages…',
            prefixIcon: const Icon(LucideIcons.search, size: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            isDense: true,
          ),
        ),
        const SizedBox(height: 12),
        if (widget.includeAutoDetect && q.isEmpty)
          LiquidGlassSheetTile(
            title: 'Auto-detect',
            icon: LucideIcons.sparkles,
            selected:
                widget.selectedCode == OfflineTranslatorService.autoDetectCode,
            onTap: () => Navigator.of(context)
                .pop(OfflineTranslatorService.autoDetectCode),
          ),
        for (final lang in filtered)
          LiquidGlassSheetTile(
            title: lang.name,
            subtitle: widget.downloadedPacks.contains(lang.code)
                ? '${lang.nativeName} · Installed'
                : lang.nativeName,
            icon: widget.downloadedPacks.contains(lang.code)
                ? LucideIcons.check
                : LucideIcons.languages,
            selected: widget.selectedCode == lang.code,
            onTap: () => Navigator.of(context).pop(lang.code),
          ),
      ],
    );
  }
}

class _OfflinePackManagerSheet extends ConsumerStatefulWidget {
  const _OfflinePackManagerSheet({
    required this.initialDownloaded,
    required this.onChanged,
  });

  final Set<String> initialDownloaded;
  final Future<void> Function() onChanged;

  @override
  ConsumerState<_OfflinePackManagerSheet> createState() =>
      _OfflinePackManagerSheetState();
}

class _OfflinePackManagerSheetState
    extends ConsumerState<_OfflinePackManagerSheet> {
  late Set<String> _downloaded;
  String? _busyCode;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _downloaded = Set.of(widget.initialDownloaded);
  }

  Future<void> _togglePack(OfflineLanguage lang) async {
    if (_busyCode != null) return;
    final service = ref.read(offlineTranslatorServiceProvider);
    final installed = _downloaded.contains(lang.code);
    setState(() {
      _busyCode = lang.code;
      _error = null;
    });
    try {
      if (installed) {
        await service.deleteLanguagePack(lang.code);
      } else {
        await service.downloadLanguagePack(lang.code);
      }
      final updated = await service.listDownloadedLanguages();
      await widget.onChanged();
      if (!mounted) return;
      setState(() {
        _downloaded = updated;
        _busyCode = null;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _busyCode = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final q = _query.trim().toLowerCase();
    final languages = OfflineTranslatorService.supportedLanguages.where((lang) {
      if (q.isEmpty) return true;
      return lang.name.toLowerCase().contains(q) ||
          lang.nativeName.toLowerCase().contains(q) ||
          lang.code.contains(q);
    }).toList(growable: false);

    return LiquidGlassSheetBody(
      title: 'Offline language packs',
      subtitle:
          '~30 MB each · ${OfflineTranslatorService.supportedLanguages.length} languages',
      children: [
        if (_error != null) ...[
          Text(
            _error!,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Filter languages…',
            prefixIcon: const Icon(LucideIcons.search, size: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            isDense: true,
          ),
        ),
        const SizedBox(height: 12),
        for (final lang in languages)
          LiquidGlassSheetTile(
            title: lang.name,
            subtitle: _downloaded.contains(lang.code)
                ? '${lang.nativeName} · Installed'
                : '${lang.nativeName} · Tap to download',
            icon: _busyCode == lang.code
                ? LucideIcons.loader
                : (_downloaded.contains(lang.code)
                    ? LucideIcons.trash2
                    : LucideIcons.download),
            selected: _downloaded.contains(lang.code),
            onTap: _busyCode == null ? () => _togglePack(lang) : null,
          ),
      ],
    );
  }
}
