import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../core/utils/url_validator.dart';
import '../../../../design_system/design_system.dart';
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

/// Opens the floating Liquid Glass 4-option `"Set up a model"` bottom sheet.
Future<void> showModelSetupSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.regular,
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
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.80,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: switch (_page) {
                    _SetupSubPage.root => _buildRootOptions(context),
                    _SetupSubPage.onDeviceStarter =>
                      _buildStarterOptions(context),
                    _SetupSubPage.ollamaHost => _buildOllamaForm(context),
                    _SetupSubPage.openAiServer => _buildOpenAiForm(context),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = switch (_page) {
      _SetupSubPage.root => 'Set up a model',
      _SetupSubPage.onDeviceStarter => 'Download On-Device Model',
      _SetupSubPage.ollamaHost => 'Connect Local Ollama',
      _SetupSubPage.openAiServer => 'OpenAI-Compatible Server',
    };
    final subtitle = _page == _SetupSubPage.root
        ? 'Run on-device or connect a local server.'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          if (_page != _SetupSubPage.root) ...[
            LiquidGlassBackCircle(
              tooltip: 'Back',
              onTap: () {
                setState(() => _page = _SetupSubPage.root);
              },
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.35,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          GlassCloseCircleButton(
            tooltip: 'Close',
            size: 38,
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildRootOptions(BuildContext context) {
    return Column(
      key: const ValueKey('setup_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiquidGlassSheetTile(
          icon: LucideIcons.sparkles,
          iconTone: GlassIconTone.primary,
          title: 'Download On-Device Model',
          badge: 'llama.cpp',
          badgeTone: GlassIconTone.tertiary,
          subtitle: 'Qwen3 / Gemma 3 · runs on this phone',
          onTap: _openStarterList,
        ),
        LiquidGlassSheetTile(
          icon: LucideIcons.server,
          iconTone: GlassIconTone.secondary,
          title: 'Connect Local Ollama',
          subtitle: 'Termux 127.0.0.1:11434 or LAN desktop',
          onTap: () {
            setState(() => _page = _SetupSubPage.ollamaHost);
          },
        ),
        LiquidGlassSheetTile(
          icon: LucideIcons.globe,
          iconTone: GlassIconTone.tertiary,
          title: 'OpenAI-Compatible Server',
          subtitle: 'LM Studio, vLLM, or custom endpoint',
          onTap: () {
            setState(() => _page = _SetupSubPage.openAiServer);
          },
        ),
        LiquidGlassSheetTile(
          icon: LucideIcons.folderOpen,
          iconTone: GlassIconTone.neutral,
          title: 'Import Local .gguf File',
          subtitle: 'Pick weights directly from phone storage',
          onTap: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/settings/local-models');
          },
        ),
      ],
    );
  }

  Widget _buildStarterOptions(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final options = _starterOptions ?? const <FirstModelOption>[];
    final fallbackCatalog =
        ggufStarterStoreModels().where((m) => m.featured).take(4).toList();

    return Column(
      key: const ValueKey('setup_starter'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'SHA-256 verified GGUF weights tuned for mobile RAM. Downloads continue smoothly in the chat screen.',
            style: theme.textTheme.bodySmall?.copyWith(
              height: 1.4,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 6),
        LiquidGlassPrimaryButton(
          label: 'Browse Full Model Store',
          icon: LucideIcons.store,
          secondary: true,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/settings/model-catalog');
          },
        ),
      ],
    );
  }

  InputDecoration _glassFieldDecoration(
    BuildContext context, {
    required String label,
    required String hint,
    String? errorText,
    bool isDense = false,
    double radius = 16,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(radius);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      isDense: isDense,
      filled: true,
      fillColor: isDark
          ? colors.surfaceBright.withValues(alpha: 0.08)
          : colors.surfaceBright.withValues(alpha: 0.72),
      contentPadding: contentPadding,
      border: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.28 : 0.34),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.28 : 0.34),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(
          color: colors.primary.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(
          color: colors.error.withValues(alpha: 0.75),
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(
          color: colors.error,
          width: 1.4,
        ),
      ),
    );
  }

  Widget _buildOllamaForm(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      key: const ValueKey('setup_ollama'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Point PocketLLM Lite at Ollama running in Termux (127.0.0.1:11434) or on your local Wi-Fi desktop.',
            style: theme.textTheme.bodySmall?.copyWith(
              height: 1.4,
              color: colors.onSurfaceVariant,
            ),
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
            color: colors.onSurface,
          ),
          decoration: _glassFieldDecoration(
            context,
            label: 'Ollama Host URL',
            hint: 'http://127.0.0.1:11434',
            errorText: _ollamaError,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: 'Network Settings',
                secondary: true,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/settings/privacy-network');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: _savingOllama ? 'Saving...' : 'Save & Connect',
                onPressed: _savingOllama ? null : _saveOllamaEndpoint,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOpenAiForm(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      key: const ValueKey('setup_openai'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            'Connect LM Studio, vLLM, llama-server, or any OpenAI-compatible /v1 endpoint.',
            style: theme.textTheme.bodySmall?.copyWith(
              height: 1.4,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _CompactSheetField(
          controller: _oaNameCtrl,
          label: 'Display Name',
          hint: 'LM Studio',
          decorationBuilder: (ctx, label, hint) => _glassFieldDecoration(
            ctx,
            label: label,
            hint: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _CompactSheetField(
          controller: _oaUrlCtrl,
          label: 'Base URL',
          hint: 'http://192.168.1.10:1234/v1',
          monospace: true,
          decorationBuilder: (ctx, label, hint) => _glassFieldDecoration(
            ctx,
            label: label,
            hint: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _CompactSheetField(
          controller: _oaModelCtrl,
          label: 'Model ID',
          hint: 'qwen2.5-7b-instruct',
          monospace: true,
          decorationBuilder: (ctx, label, hint) => _glassFieldDecoration(
            ctx,
            label: label,
            hint: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _CompactSheetField(
          controller: _oaKeyCtrl,
          label: 'API Key (optional)',
          hint: 'sk-...',
          obscure: true,
          monospace: true,
          decorationBuilder: (ctx, label, hint) => _glassFieldDecoration(
            ctx,
            label: label,
            hint: hint,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        if (_oaError != null) ...[
          const SizedBox(height: 8),
          Text(
            _oaError!,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: 'All Providers',
                secondary: true,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/settings/privacy-network');
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: _savingOa ? 'Linking...' : 'Link Server',
                onPressed: _savingOa ? null : _saveOpenAiServer,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StarterModelTile extends StatelessWidget {
  const _StarterModelTile({
    required this.title,
    required this.subtitle,
    required this.onDownload,
  });

  final String title;
  final String subtitle;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LiquidGlassSheetTile(
      icon: LucideIcons.cpu,
      iconTone: GlassIconTone.primary,
      title: title,
      subtitle: subtitle,
      showChevron: false,
      onTap: onDownload,
      trailing: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: colors.onSurface,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.download, size: 14, color: colors.surface),
            const SizedBox(width: 5),
            Text(
              'Get',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.surface,
              ),
            ),
          ],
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
    required this.decorationBuilder,
    this.monospace = false,
    this.obscure = false,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final InputDecoration Function(
    BuildContext context,
    String label,
    String hint,
  ) decorationBuilder;
  final bool monospace;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      obscureText: obscure,
      autocorrect: false,
      style: TextStyle(
        fontFamily: monospace ? 'monospace' : null,
        fontSize: 13.0,
        color: colors.onSurface,
      ),
      decoration: decorationBuilder(context, label, hint),
    );
  }
}
