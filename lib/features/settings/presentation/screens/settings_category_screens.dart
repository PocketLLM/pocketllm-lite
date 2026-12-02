// ignore_for_file: deprecated_member_use

import '../../../../core/build_config.dart';
import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../core/widgets/update_dialog.dart';
import '../../../../services/update_service.dart';
import '../../../chat/presentation/providers/models_provider.dart';
import '../../../chat/presentation/providers/prompt_enhancer_provider.dart';
import '../widgets/export_dialog.dart';
import '../widgets/import_dialog.dart';
import '../widgets/model_settings_dialog.dart';

export 'customization_screen.dart' show AppearanceThemesSettingsScreen;

// ==========================================
// 1. PROMPTS & TEMPLATES SETTINGS SCREEN
// ==========================================
class PromptsTemplatesSettingsScreen extends ConsumerWidget {
  const PromptsTemplatesSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final modelsAsync = ref.watch(unifiedModelsProvider);
    final enhancerState = ref.watch(promptEnhancerProvider);
    final selectedModel = enhancerState.selectedModelId;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Prompts & Templates',
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: 'Manage AI Personas',
                icon: AppIcons.faceRetouchingNatural,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/personas');
                },
              ),
              _GlassSettingsTile(
                title: 'Manage Agent Skills',
                icon: AppIcons.extensionRounded,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/skills');
                },
              ),
              _GlassSettingsTile(
                title: 'Manage System Prompts',
                icon: AppIcons.editNote,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/prompts');
                },
              ),
              _GlassSettingsTile(
                title: 'Message Templates',
                icon: AppIcons.bolt,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/templates');
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Text(
              'Prompt Enhancer',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          GlassPanel(
            radius: 26,
            density: GlassDensity.regular,
            shadow: true,
            child: Material(
              type: MaterialType.transparency,
              child: Theme(
                data: theme.copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  initiallyExpanded: false,
                  title: const Text(
                    'Enhancer Model',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    selectedModel ?? 'None',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  leading: AppIcon(
                    AppIcons.autoAwesome,
                    color: theme.colorScheme.onSurface,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: OutlinedButton.icon(
                        onPressed: () => _showEditEnhancerPromptDialog(context),
                        icon: const AppIcon(AppIcons.edit, size: 18),
                        label: const Text('View Enhancer Prompt'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurface,
                          shape: const StadiumBorder(),
                          minimumSize: const Size(double.infinity, 42),
                        ),
                      ),
                    ),
                    modelsAsync.when(
                      data: (models) {
                        if (models.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'No verified local, Ollama, or configured remote models are available.',
                            ),
                          );
                        }
                        return Column(
                          children: [
                            RadioListTile<String?>(
                              title: const Text('None (Disabled)'),
                              value: null,
                              groupValue: selectedModel,
                              onChanged: (val) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(promptEnhancerProvider.notifier)
                                    .setSelectedModel(null);
                              },
                            ),
                            ...models.map(
                              (m) => RadioListTile<String>(
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        m.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${(m.size / 1024 / 1024 / 1024).toStringAsFixed(1)} GB',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                value: m.id,
                                groupValue: selectedModel,
                                onChanged: (val) {
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(promptEnhancerProvider.notifier)
                                      .setSelectedModel(val);
                                },
                              ),
                            ),
                          ],
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Error: $e',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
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

  void _showEditEnhancerPromptDialog(BuildContext context) {
    final controller =
        TextEditingController(text: AppConstants.promptEnhancerSystemPrompt);

    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: const Text('Enhancer System Prompt'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This prompt instructs the AI how to enhance your prompts:',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 10,
                readOnly: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.3),
                ),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .tertiaryContainer
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    AppIcon(AppIcons.infoOutline,
                        size: 16,
                        color: Theme.of(context).colorScheme.tertiary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This prompt is optimized for best results. Editing is disabled to ensure consistent enhancement quality.',
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 2. MODELS & INFERENCE SETTINGS SCREEN
// ==========================================
class ModelsInferenceSettingsScreen extends ConsumerStatefulWidget {
  const ModelsInferenceSettingsScreen({super.key});

  @override
  ConsumerState<ModelsInferenceSettingsScreen> createState() =>
      _ModelsInferenceSettingsScreenState();
}

class _ModelsInferenceSettingsScreenState
    extends ConsumerState<ModelsInferenceSettingsScreen> {
  bool _isRefreshing = false;

  Future<void> _refreshModels() async {
    setState(() => _isRefreshing = true);
    ref.invalidate(ollamaConnectionProvider);
    ref.invalidate(modelsProvider);
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connectionAsync = ref.watch(ollamaConnectionProvider);
    final storage = ref.watch(storageServiceProvider);
    final defaultModel = storage.getSetting(AppConstants.defaultModelKey) ?? '';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Models & Inference',
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 16,
          16,
          16,
        ),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ollama Models',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassPanel(
                    radius: 999,
                    density: GlassDensity.thin,
                    shadow: false,
                    child: IconButton(
                      icon: const AppIcon(AppIcons.add, size: 20),
                      tooltip: 'Browse Model Store',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.push('/settings/model-catalog');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassPanel(
                    radius: 999,
                    density: GlassDensity.thin,
                    shadow: false,
                    child: IconButton(
                      icon: _isRefreshing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const AppIcon(AppIcons.refresh, size: 20),
                      onPressed: _isRefreshing ? null : _refreshModels,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          connectionAsync.when(
            data: (connection) {
              if (!connection.isConnected) {
                return GlassPanel(
                  radius: 26,
                  density: GlassDensity.regular,
                  shadow: true,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ollama disconnected',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          connection.message ?? 'Endpoint unreachable.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          connection.endpoint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 14),
                        LiquidGlassPrimaryButton(
                          label: 'Retry connection',
                          icon: Icons.refresh_rounded,
                          height: 44,
                          onPressed: _refreshModels,
                        ),
                      ],
                    ),
                  ),
                );
              }
              final models = connection.models;
              if (models.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No Ollama models found.'),
                  ),
                );
              }
              return _GlassSettingsGroup(
                children: [
                  for (final model in models)
                    ListTile(
                      title: Text(
                        model.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${(model.size / 1024 / 1024 / 1024).toStringAsFixed(1)} GB',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Radio<String>(
                            value: model.name,
                            groupValue: defaultModel,
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              storage.saveSetting(
                                  AppConstants.defaultModelKey, val);
                              setState(() {});
                            },
                            activeColor: theme.colorScheme.onSurface,
                          ),
                          IconButton(
                            icon: const AppIcon(AppIcons.edit, size: 20),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              showGlassDialog(
                                context: context,
                                builder: (context) =>
                                    ModelSettingsDialog(modelName: model.name),
                              );
                            },
                          ),
                          IconButton(
                            icon: AppIcon(AppIcons.deleteOutline,
                                color: theme.colorScheme.error),
                            onPressed: () async {
                              HapticFeedback.mediumImpact();
                              await ref
                                  .read(ollamaServiceProvider)
                                  .deleteModel(model.name);
                              _refreshModels();
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                  child: Text('Error: $e',
                      style: TextStyle(color: theme.colorScheme.error))),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. KNOWLEDGE & SEARCH SETTINGS SCREEN
// ==========================================
class KnowledgeSearchSettingsScreen extends ConsumerStatefulWidget {
  const KnowledgeSearchSettingsScreen({super.key});

  @override
  ConsumerState<KnowledgeSearchSettingsScreen> createState() =>
      _KnowledgeSearchSettingsScreenState();
}

class _KnowledgeSearchSettingsScreenState
    extends ConsumerState<KnowledgeSearchSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Knowledge & Search',
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: 'Knowledge Base',
                icon: AppIcons.libraryBooks,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/document-manager');
                },
              ),
              _GlassSettingsTile(
                title: 'Web Search Providers',
                icon: AppIcons.searchRounded,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/tool-permissions');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 4. CHATS & DATA MANAGEMENT SCREEN
// ==========================================
class ChatsDataSettingsScreen extends ConsumerStatefulWidget {
  const ChatsDataSettingsScreen({super.key});

  @override
  ConsumerState<ChatsDataSettingsScreen> createState() =>
      _ChatsDataSettingsScreenState();
}

class _ChatsDataSettingsScreenState
    extends ConsumerState<ChatsDataSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final autoSave =
        storage.getSetting(AppConstants.autoSaveChatsKey, defaultValue: true);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Chats & Data',
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              LiquidGlassToggleListTile(
                title: const Text('Auto-save chats'),
                value: autoSave,
                onChanged: (val) async {
                  HapticFeedback.lightImpact();
                  await storage.saveSetting(AppConstants.autoSaveChatsKey, val);
                  setState(() {});
                },
              ),
              _GlassSettingsTile(
                title: 'Export Data',
                icon: AppIcons.download,
                onTap: () {
                  HapticFeedback.lightImpact();
                  showGlassDialog(
                    context: context,
                    builder: (context) => const ExportDialog(),
                  );
                },
              ),
              _GlassSettingsTile(
                title: 'Import Data',
                icon: AppIcons.upload,
                onTap: () {
                  HapticFeedback.lightImpact();
                  showGlassDialog(
                    context: context,
                    builder: (context) => const ImportDialog(),
                  );
                },
              ),
              _GlassSettingsTile(
                title: 'Starred Messages',
                icon: AppIcons.starOutline,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/starred-messages');
                },
              ),
              _GlassSettingsTile(
                title: 'Media Gallery',
                icon: AppIcons.photoLibraryOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/media-gallery');
                },
              ),
              _GlassSettingsTile(
                title: 'Tag Management',
                icon: AppIcons.labelOutline,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/tags');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: 'Clear All History',
                icon: AppIcons.deleteSweepRounded,
                destructive: true,
                onTap: () async {
                  HapticFeedback.mediumImpact();
                  final confirm = await showGlassConfirmDialog(
                    context: context,
                    title: 'Clear All History?',
                    message:
                        'All local chats will be permanently deleted. This cannot be undone.',
                    confirmLabel: 'Clear permanently',
                    destructive: true,
                  );
                  if (confirm) {
                    await storage.clearAllChats();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('History cleared'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 6. SYSTEM TOOLS & DIAGNOSTICS SCREEN
// ==========================================
class SystemToolsSettingsScreen extends ConsumerStatefulWidget {
  const SystemToolsSettingsScreen({super.key});

  @override
  ConsumerState<SystemToolsSettingsScreen> createState() =>
      _SystemToolsSettingsScreenState();
}

class _SystemToolsSettingsScreenState
    extends ConsumerState<SystemToolsSettingsScreen> {
  final UpdateService _updateService = UpdateService();
  bool _autoUpdateEnabled = true;
  bool _isCheckingForUpdates = false;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadUpdateSettings();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _version = 'v${info.version} (${info.buildNumber})');
    }
  }

  Future<void> _loadUpdateSettings() async {
    final enabled = await _updateService.isAutoUpdateEnabled();
    if (mounted) setState(() => _autoUpdateEnabled = enabled);
  }

  Future<void> _toggleAutoUpdate(bool value) async {
    HapticFeedback.selectionClick();
    if (!value) {
      final confirmed = await showGlassConfirmDialog(
        context: context,
        title: 'Turn Off Automatic Updates?',
        message:
            'Blorple will stop automatically detecting new GitHub updates. You will need to check for updates manually.',
        confirmLabel: 'Turn Off',
        cancelLabel: 'Keep On',
        destructive: true,
      );
      if (!confirmed) return;
    }
    await _updateService.setAutoUpdateEnabled(value);
    if (mounted) setState(() => _autoUpdateEnabled = value);
  }

  Future<void> _checkForUpdatesManually() async {
    HapticFeedback.mediumImpact();
    setState(() => _isCheckingForUpdates = true);

    try {
      await _updateService.clearDismissedVersion();
      final result = await _updateService.checkForUpdates(force: true);

      if (!mounted) return;

      if (result.updateAvailable && result.release != null) {
        await UpdateDialog.show(context, result.release!);
      } else if (result.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error checking for updates: ${result.error}'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are on the latest version.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCheckingForUpdates = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'System & Updates',
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: 'Inference Benchmark',
                icon: AppIcons.rocketLaunchOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/benchmark');
                },
              ),
              _GlassSettingsTile(
                title: 'User Display Profile',
                icon: AppIcons.personOutline,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/profile');
                },
              ),
              _GlassSettingsTile(
                title: 'Activity History Log',
                icon: AppIcons.history,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/activity-log');
                },
              ),
              _GlassSettingsTile(
                title: 'Usage Statistics',
                icon: AppIcons.barChartOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/statistics');
                },
              ),
              _GlassSettingsTile(
                title: 'Debug Error Log',
                icon: AppIcons.bugReportOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/error-log');
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Row(
              children: [
                Text(
                  'Updates',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                if (_version.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    _version,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _GlassSettingsGroup(
            children: [
              LiquidGlassToggleListTile(
                title: const Text('Auto-check for Updates'),
                value: _autoUpdateEnabled,
                onChanged: _toggleAutoUpdate,
                secondary: AppIcon(
                  AppIcons.update,
                  color: colors.onSurface,
                ),
              ),
              if (BuildConfig.updaterAvailable)
                ListTile(
                  title: const Text('Check for Updates Now'),
                  leading: _isCheckingForUpdates
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : AppIcon(AppIcons.refresh, color: colors.onSurface),
                  trailing: _isCheckingForUpdates
                      ? null
                      : const AppIcon(AppIcons.chevronRight),
                  onTap:
                      _isCheckingForUpdates ? null : _checkForUpdatesManually,
                ),
              _GlassSettingsTile(
                title: 'View Releases on GitHub',
                icon: AppIcons.openInNew,
                onTap: () async {
                  HapticFeedback.lightImpact();
                  final url = Uri.parse(_updateService.getReleasesPageUrl());
                  try {
                    await ref
                        .read(externalNavigationServiceProvider)
                        .openHttpUrl(url, trigger: 'settings_releases_page');
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassSettingsGroup extends StatelessWidget {
  const _GlassSettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 26,
      density: GlassDensity.regular,
      shadow: true,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _GlassSettingsTile extends StatelessWidget {
  const _GlassSettingsTile({
    required this.title,
    required this.icon,
    required this.onTap,
    this.destructive = false,
  });

  final String title;
  final AppIconSpec icon;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg = destructive ? colors.error : colors.onSurface;
    return ListTile(
      leading: AppIcon(icon, color: fg),
      title: Text(
        title,
        style: TextStyle(
          color: fg,
          fontWeight: destructive ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      trailing: AppIcon(
        AppIcons.chevronRight,
        color: colors.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
