import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../core/utils/url_validator.dart';
import '../../../../services/device_spec_service.dart';
import '../../../../services/gguf_starter_catalog.dart';
import '../../../../services/model_recommendation_engine.dart';
import '../../../../services/remote_provider_registry.dart';
import '../../../onboarding/domain/first_model_ranking.dart';
import '../providers/chat_provider.dart';
import '../providers/connection_status_provider.dart';
import '../providers/models_provider.dart';
import '../providers/quick_model_download_provider.dart';

enum _SetupSubPage { root, onDeviceStarter, ollamaHost, openAiServer }

/// Opens the de-boxed Liquid Glass 4-option `"Set up a model"` bottom sheet.
Future<void> showModelSetupSheet(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = PocketDesignTokens.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    elevation: 0,
    backgroundColor: colorScheme.surface.withValues(alpha: 0),
    barrierColor: tokens.modalScrim,
    builder: (sheetCtx) => const ModelSetupSheet(),
  );
}

class ModelSetupSheet extends ConsumerStatefulWidget {
  const ModelSetupSheet({super.key});

  @override
  ConsumerState<ModelSetupSheet> createState() => _ModelSetupSheetState();
}

class _ModelSetupSheetState extends ConsumerState<ModelSetupSheet> {
  _SetupSubPage _page = _SetupSubPage.root;

  // Starter models cache
  List<FirstModelOption>? _starterOptions;
  bool _loadingStarters = false;

  // Ollama host editor
  late final TextEditingController _ollamaUrlCtrl;
  String? _ollamaError;
  bool _savingOllama = false;

  // OpenAI-compatible server quick form
  final TextEditingController _oaNameCtrl =
      TextEditingController(text: 'LM Studio');
  final TextEditingController _oaUrlCtrl =
      TextEditingController(text: 'http://127.0.0.1:1234/v1');
  final TextEditingController _oaModelCtrl = TextEditingController();
  final TextEditingController _oaKeyCtrl = TextEditingController();
  String? _oaError;
  bool _savingOa = false;

  @override
  void initState() {
    super.initState();
    final storage = ref.read(storageServiceProvider);
    final rawUrl = storage.getSetting(
      AppConstants.ollamaBaseUrlKey,
      defaultValue: AppConstants.defaultOllamaBaseUrl,
    );
    _ollamaUrlCtrl = TextEditingController(
      text: rawUrl is String && rawUrl.trim().isNotEmpty
          ? rawUrl.trim()
          : AppConstants.defaultOllamaBaseUrl,
    );
  }

  @override
  void dispose() {
    _ollamaUrlCtrl.dispose();
    _oaNameCtrl.dispose();
    _oaUrlCtrl.dispose();
    _oaModelCtrl.dispose();
    _oaKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _openStarterList() async {
    HapticFeedback.selectionClick();
    setState(() {
      _page = _SetupSubPage.onDeviceStarter;
      _loadingStarters = _starterOptions == null;
    });
    if (_starterOptions != null) return;

    try {
      DeviceHardwareProfile? profile;
      try {
        profile = await ref.read(deviceHardwareProfileProvider.future);
      } catch (_) {}
      final catalog =
          ggufStarterStoreModels().where((m) => m.featured).toList();
      final ranked = profile != null
          ? rankFirstModels(catalog: catalog, profile: profile)
          : const <FirstModelOption>[];
      if (!mounted) return;
      setState(() {
        _starterOptions = ranked;
        _loadingStarters = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _starterOptions = const <FirstModelOption>[];
        _loadingStarters = false;
      });
    }
  }

  Future<void> _saveOllamaEndpoint() async {
    final url = _ollamaUrlCtrl.text.trim();
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      setState(() => _ollamaError = 'Enter a valid http:// or https:// URL.');
      return;
    }
    setState(() {
      _savingOllama = true;
      _ollamaError = null;
    });
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.ollamaBaseUrlKey, url);
    ref.invalidate(ollamaConnectionProvider);
    ref.invalidate(modelsProvider);
    ref.invalidate(unifiedModelsProvider);
    unawaited(ref.read(autoConnectionStatusProvider.notifier).refresh());

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Ollama endpoint set to $url'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveOpenAiServer() async {
    final name = _oaNameCtrl.text.trim();
    final url = _oaUrlCtrl.text.trim();
    final modelId = _oaModelCtrl.text.trim();
    final apiKey = _oaKeyCtrl.text.trim();

    if (name.isEmpty || url.isEmpty || modelId.isEmpty) {
      setState(
        () => _oaError = 'Provide a server name, base URL, and model ID.',
      );
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !UrlValidator.isHttpUrl(uri) || uri.host.isEmpty) {
      setState(
        () => _oaError = 'Enter a valid http:// or https:// base URL.',
      );
      return;
    }

    setState(() {
      _savingOa = true;
      _oaError = null;
    });

    final id = const Uuid().v4();
    final cfg = RemoteProviderConfig(
      id: id,
      name: name,
      baseUrl: url,
      modelId: modelId,
      apiKey: apiKey,
      streaming: true,
    );
    await ref.read(remoteProviderRegistryProvider).save(cfg);
    ref.invalidate(unifiedModelsProvider);
    final encoded = RemoteProviderConfig.encodeSelection(id, modelId);
    ref.read(chatProvider.notifier).setModel(encoded);

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Connected $name ($modelId)'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = tokens.isDark;
    final mq = MediaQuery.of(context);

    final sheetGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        tokens.surface1.withValues(alpha: isDark ? 0.95 : 0.96),
        tokens.canvasBg.withValues(alpha: isDark ? 0.98 : 0.94),
      ],
    );

    final sheetBorder = tokens.modalBorder;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
          child: Container(
            constraints: BoxConstraints(maxHeight: mq.size.height * 0.84),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              math.max(24.0, mq.padding.bottom + 14.0),
            ),
            decoration: BoxDecoration(
              gradient: sheetGradient,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(30)),
              border: Border(top: BorderSide(color: sheetBorder)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.44),
                  blurRadius: 56,
                  offset: Offset(0, -18),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: tokens.hairlineStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                _buildHeader(tokens),
                const SizedBox(height: 10),
                Flexible(
                  child: SingleChildScrollView(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: switch (_page) {
                        _SetupSubPage.root => _buildRootOptions(tokens),
                        _SetupSubPage.onDeviceStarter =>
                          _buildStarterOptions(tokens),
                        _SetupSubPage.ollamaHost => _buildOllamaForm(tokens),
                        _SetupSubPage.openAiServer => _buildOpenAiForm(tokens),
                      },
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

  Widget _buildHeader(PocketDesignTokens tokens) {
    final title = switch (_page) {
      _SetupSubPage.root => 'Set up a model',
      _SetupSubPage.onDeviceStarter => 'Download On-Device Model',
      _SetupSubPage.ollamaHost => 'Connect Local Ollama',
      _SetupSubPage.openAiServer => 'OpenAI-Compatible Server',
    };

    return Row(
      children: [
        if (_page != _SetupSubPage.root) ...[
          _CircleSheetButton(
            icon: LucideIcons.chevronLeft,
            tooltip: 'Back',
            tokens: tokens,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _page = _SetupSubPage.root);
            },
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.35,
                color: tokens.textStrong,
              ),
            ),
          ),
        ),
        _CircleSheetButton(
          icon: LucideIcons.x,
          tooltip: 'Close',
          tokens: tokens,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildRootOptions(PocketDesignTokens tokens) {
    final colorScheme = Theme.of(context).colorScheme;
    final cyanFg = colorScheme.primary;
    final cyanBg = colorScheme.primary.withValues(alpha: 0.14);

    final emeraldFg = tokens.success;
    final emeraldBg = tokens.success.withValues(alpha: 0.15);

    final amberFg = tokens.warning;
    final amberBg = tokens.warning.withValues(alpha: 0.15);

    return Column(
      key: const ValueKey('setup_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SetupOptionRow(
          icon: LucideIcons.download,
          iconColor: cyanFg,
          iconBg: cyanBg,
          title: 'Download On-Device Model',
          badge: 'llama.cpp',
          badgeColor: emeraldFg,
          badgeBg: emeraldBg,
          subtitle: 'Qwen3 / Gemma 3 verified weights · runs on this phone',
          tokens: tokens,
          onTap: _openStarterList,
        ),
        _SetupOptionRow(
          icon: LucideIcons.server,
          iconColor: emeraldFg,
          iconBg: emeraldBg,
          title: 'Connect Local Ollama',
          subtitle: 'Termux 127.0.0.1:11434 or LAN desktop',
          tokens: tokens,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _page = _SetupSubPage.ollamaHost);
          },
        ),
        _SetupOptionRow(
          icon: LucideIcons.globe,
          iconColor: amberFg,
          iconBg: amberBg,
          title: 'OpenAI-Compatible Server',
          subtitle: 'LM Studio, vLLM, or custom endpoint',
          tokens: tokens,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _page = _SetupSubPage.openAiServer);
          },
        ),
        _SetupOptionRow(
          icon: LucideIcons.folderOpen,
          iconColor: tokens.textStrong,
          iconBg: tokens.surface2,
          title: 'Import Local .gguf File',
          subtitle: 'Pick weights directly from phone storage',
          tokens: tokens,
          onTap: () {
            HapticFeedback.selectionClick();
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/settings/local-models');
          },
        ),
      ],
    );
  }

  Widget _buildStarterOptions(PocketDesignTokens tokens) {
    final options = _starterOptions ?? const <FirstModelOption>[];
    final fallbackCatalog =
        ggufStarterStoreModels().where((m) => m.featured).take(4).toList();

    return Column(
      key: const ValueKey('setup_starter'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'SHA-256 verified GGUF weights tuned for mobile RAM. Downloads continue smoothly in the chat screen.',
          style: TextStyle(
            fontSize: 12.4,
            height: 1.42,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        if (_loadingStarters)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          )
        else if (options.isNotEmpty)
          for (final opt in options.take(4))
            _StarterModelTile(
              title: opt.model.name,
              subtitle:
                  '${opt.model.sizeMb >= 1024 ? '${(opt.model.sizeMb / 1024).toStringAsFixed(1)} GB' : '${opt.model.sizeMb} MB'} · ${opt.recommendation.badge.label}',
              tokens: tokens,
              onDownload: () {
                HapticFeedback.lightImpact();
                unawaited(
                  ref
                      .read(quickModelDownloadProvider.notifier)
                      .startStarterDownload(opt.model),
                );
                Navigator.of(context).pop();
              },
            )
        else
          for (final model in fallbackCatalog)
            _StarterModelTile(
              title: model.name,
              subtitle:
                  '${model.sizeMb >= 1024 ? '${(model.sizeMb / 1024).toStringAsFixed(1)} GB' : '${model.sizeMb} MB'} · ${model.license ?? 'GGUF'}',
              tokens: tokens,
              onDownload: () {
                HapticFeedback.lightImpact();
                unawaited(
                  ref
                      .read(quickModelDownloadProvider.notifier)
                      .startStarterDownload(model),
                );
                Navigator.of(context).pop();
              },
            ),
        const SizedBox(height: 10),
        PocketActionButton(
          label: 'Browse Full Model Store',
          variant: PocketButtonVariant.secondary,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/settings/model-catalog');
          },
        ),
      ],
    );
  }

  Widget _buildOllamaForm(PocketDesignTokens tokens) {
    return Column(
      key: const ValueKey('setup_ollama'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Point PocketLLM Lite at Ollama running in Termux (`127.0.0.1:11434`) or on your local Wi-Fi desktop.',
          style: TextStyle(
            fontSize: 12.4,
            height: 1.42,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ollamaUrlCtrl,
          keyboardType: TextInputType.url,
          autocorrect: false,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 13.2,
            color: tokens.textStrong,
          ),
          decoration: InputDecoration(
            labelText: 'Ollama Host URL',
            hintText: 'http://127.0.0.1:11434',
            errorText: _ollamaError,
            filled: true,
            fillColor: tokens.surface2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: tokens.hairlineStrong),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PocketActionButton(
                label: 'Network Settings',
                variant: PocketButtonVariant.secondary,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/settings/privacy-network');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PocketActionButton(
                label: _savingOllama ? 'Saving...' : 'Save & Connect',
                variant: PocketButtonVariant.primary,
                onPressed: _savingOllama ? null : _saveOllamaEndpoint,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOpenAiForm(PocketDesignTokens tokens) {
    return Column(
      key: const ValueKey('setup_openai'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Connect LM Studio, vLLM, llama-server, or any OpenAI-compatible `/v1` endpoint.',
          style: TextStyle(
            fontSize: 12.4,
            height: 1.42,
            color: tokens.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        _CompactSheetField(
          controller: _oaNameCtrl,
          label: 'Display Name',
          hint: 'LM Studio',
          tokens: tokens,
        ),
        const SizedBox(height: 8),
        _CompactSheetField(
          controller: _oaUrlCtrl,
          label: 'Base URL',
          hint: 'http://192.168.1.10:1234/v1',
          monospace: true,
          tokens: tokens,
        ),
        const SizedBox(height: 8),
        _CompactSheetField(
          controller: _oaModelCtrl,
          label: 'Model ID',
          hint: 'qwen2.5-7b-instruct',
          monospace: true,
          tokens: tokens,
        ),
        const SizedBox(height: 8),
        _CompactSheetField(
          controller: _oaKeyCtrl,
          label: 'API Key (optional)',
          hint: 'sk-...',
          obscure: true,
          monospace: true,
          tokens: tokens,
        ),
        if (_oaError != null) ...[
          const SizedBox(height: 8),
          Text(
            _oaError!,
            style: TextStyle(fontSize: 12.0, color: tokens.danger),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PocketActionButton(
                label: 'All Providers',
                variant: PocketButtonVariant.secondary,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/settings/privacy-network');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PocketActionButton(
                label: _savingOa ? 'Linking...' : 'Link Server',
                variant: PocketButtonVariant.primary,
                onPressed: _savingOa ? null : _saveOpenAiServer,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SetupOptionRow extends StatelessWidget {
  const _SetupOptionRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.tokens,
    required this.onTap,
    this.badge,
    this.badgeColor,
    this.badgeBg,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final PocketDesignTokens tokens;
  final VoidCallback onTap;
  final String? badge;
  final Color? badgeColor;
  final Color? badgeBg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 19, color: iconColor),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.4,
                                fontWeight: FontWeight.w600,
                                color: tokens.textStrong,
                              ),
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                badge!,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.0,
                          height: 1.36,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: tokens.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StarterModelTile extends StatelessWidget {
  const _StarterModelTile({
    required this.title,
    required this.subtitle,
    required this.tokens,
    required this.onDownload,
  });

  final String title;
  final String subtitle;
  final PocketDesignTokens tokens;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: tokens.surface2.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onDownload,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.8,
                          fontWeight: FontWeight.w600,
                          color: tokens.textStrong,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.6,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: tokens.ctaBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.download, size: 14, color: tokens.ctaFg),
                      const SizedBox(width: 5),
                      Text(
                        'Get',
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: tokens.ctaFg,
                        ),
                      ),
                    ],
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

class _CompactSheetField extends StatelessWidget {
  const _CompactSheetField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.tokens,
    this.monospace = false,
    this.obscure = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final PocketDesignTokens tokens;
  final bool monospace;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      autocorrect: false,
      style: TextStyle(
        fontFamily: monospace ? 'monospace' : null,
        fontSize: 13.0,
        color: tokens.textStrong,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: tokens.surface2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: tokens.hairlineStrong),
        ),
      ),
    );
  }
}

class _CircleSheetButton extends StatelessWidget {
  const _CircleSheetButton({
    required this.icon,
    required this.tooltip,
    required this.tokens,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final PocketDesignTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.surface2,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 16, color: tokens.textSecondary),
          ),
        ),
      ),
    );
  }
}
