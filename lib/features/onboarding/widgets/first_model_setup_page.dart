import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/gguf_starter_catalog.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../../../providers/model_manager_provider.dart';
import '../../../services/device_spec_service.dart';
import '../../../services/model_recommendation_engine.dart';
import '../../../services/network_policy_service.dart';
import '../../model_browser/providers/model_store_provider.dart';
import '../domain/first_model_ranking.dart';

enum _Phase { idle, loading, options, downloading, installed, failed }

/// Onboarding step that takes a first-time user from "no model" to "ready to
/// chat" without leaving the flow: device-aware choices, a real download with
/// progress and cancel, and clear alternatives (own server, local file, later).
class FirstModelSetupPage extends ConsumerStatefulWidget {
  /// Finishes onboarding and opens [route] (a settings screen for the chosen
  /// alternative). Supplied by the onboarding screen.
  final void Function(String route) onFinishTo;

  const FirstModelSetupPage({super.key, required this.onFinishTo});

  @override
  ConsumerState<FirstModelSetupPage> createState() =>
      _FirstModelSetupPageState();
}

class _FirstModelSetupPageState extends ConsumerState<FirstModelSetupPage> {
  _Phase _phase = _Phase.idle;
  DeviceHardwareProfile? _profile;
  List<FirstModelOption> _options = const [];
  FirstModelOption? _active;
  ModelDownloadProgressView? _progress;
  String? _taskId;
  String? _message;
  String? _installedName;
  CancelToken? _cancelToken;

  bool get _discoveryBlocked {
    final policy = NetworkPolicyService();
    return policy.isStrictOfflineMode || !policy.isOnlineModelBrowsingEnabled;
  }

  Future<void> _findModels() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _phase = _Phase.loading;
      _message = null;
    });
    try {
      final profile = await ref.read(deviceHardwareProfileProvider.future);
      // The curated list is built into the app, so listing it needs no
      // network and no catalog server. Only the download itself goes online.
      final catalog =
          ggufStarterStoreModels().where((m) => m.featured).toList();
      final options = rankFirstModels(catalog: catalog, profile: profile);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _options = options;
        _phase = _Phase.options;
        if (options.isEmpty) {
          _message = l10n.setupNoFitMessage;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _message = l10n.setupCatalogError('$error');
      });
    }
  }

  Future<void> _download(FirstModelOption option) async {
    final l10n = AppLocalizations.of(context);
    final model = option.model;
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (dialogContext) => GlassDialog.alert(
        title: Text(l10n.setupDownloadTitle(model.name)),
        content: Text(
          l10n.setupDownloadBody(
            model.sizeMb,
            model.license ?? l10n.setupLicenseNotSupplied,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.setupDownload),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _active = option;
      _phase = _Phase.downloading;
      _progress = null;
      _message = null;
    });
    try {
      final downloads = ref.read(modelDownloadServiceProvider);
      if (model.isGguf) {
        _cancelToken = CancelToken();
        await downloads.downloadGgufModel(
          model,
          cancelToken: _cancelToken,
          trigger: 'onboarding_first_model',
          onProgress: (progress) {
            if (!mounted) return;
            setState(() {
              _progress = ModelDownloadProgressView(
                fraction: progress.progress,
                downloadedMb: progress.downloadedBytes / (1024 * 1024),
                totalMb: progress.totalBytes / (1024 * 1024),
                phase: l10n.setupPhaseDownloading,
              );
            });
          },
        );
      } else {
        await downloads.downloadManagedBundle(
          modelId: model.id,
          modelName: model.name,
          url: model.downloadUrl,
          archiveFilename: model.archiveFilename,
          catalogSizeMb: model.sizeMb,
          onTaskCreated: (id) => _taskId = id,
          onProgress: (progress, phase) {
            if (!mounted) return;
            setState(() {
              _progress = ModelDownloadProgressView(
                fraction: progress.progress,
                downloadedMb: progress.downloadedBytes / (1024 * 1024),
                totalMb: progress.totalBytes / (1024 * 1024),
                phase: phase,
              );
            });
          },
        );
      }
      ref.invalidate(installedStoreModelIdsProvider);
      await ref.read(modelManagerProvider.notifier).scanLocalModels();
      await ref
          .read(storageServiceProvider)
          .saveSetting(AppConstants.defaultModelKey, model.id);
      if (!mounted) return;
      setState(() {
        _phase = _Phase.installed;
        _installedName = model.name;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.options;
        _message = l10n.setupDownloadFailed('$error');
      });
    }
  }

  Future<void> _cancel() async {
    _cancelToken?.cancel('User cancelled model download');
    final id = _taskId;
    if (id != null) {
      await ref.read(modelDownloadServiceProvider).cancelManagedDownload(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.setupTitle,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.setupIntro,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _buildBody(context),
          const SizedBox(height: 16),
          if (_phase != _Phase.downloading && _phase != _Phase.installed)
            _AlternativeActions(onFinishTo: widget.onFinishTo),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    switch (_phase) {
      case _Phase.idle:
        if (_discoveryBlocked) {
          return _InfoCard(
            icon: Icons.cloud_off_rounded,
            title: l10n.setupDiscoveryOffTitle,
            body: l10n.setupDiscoveryOffBody,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InfoCard(
              icon: Icons.memory_rounded,
              title: l10n.setupFindTitle,
              body: l10n.setupFindBody,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _findModels,
              icon: const AppIcon(AppIcons.searchRounded),
              label: Text(l10n.setupFindModels),
            ),
          ],
        );
      case _Phase.loading:
        return _LoadingCard(label: l10n.setupCheckingDevice);
      case _Phase.failed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _InfoCard(
              icon: Icons.error_outline_rounded,
              title: l10n.setupCouldNotLoad,
              body: _message ?? l10n.setupUnknownError,
              tone: colors.errorContainer,
              toneOn: colors.onErrorContainer,
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _findModels,
              icon: const AppIcon(AppIcons.refreshRounded),
              label: Text(l10n.setupTryAgain),
            ),
          ],
        );
      case _Phase.options:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_profile != null) _DeviceSummary(profile: _profile!),
            if (_message != null) ...[
              const SizedBox(height: 8),
              _InfoCard(
                icon: Icons.info_outline_rounded,
                title: l10n.setupHeadsUp,
                body: _message!,
              ),
            ],
            const SizedBox(height: 8),
            for (final option in _options)
              _ModelOptionTile(option: option, onDownload: _download),
          ],
        );
      case _Phase.downloading:
        final progress = _progress;
        final fraction =
            progress != null && progress.totalMb > 0 ? progress.fraction : null;
        return Card.outlined(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIcon(
                      AppIcons.download,
                      size: 24,
                      color: colors.primary,
                      loop: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                          l10n.setupDownloading(
                            _active?.model.name ?? l10n.setupModelGeneric,
                          ),
                          style: theme.textTheme.titleMedium),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(value: fraction),
                const SizedBox(height: 8),
                Text(
                  progress == null
                      ? l10n.setupProgressStarting
                      : l10n.setupProgress(
                          progress.phase,
                          (progress.fraction * 100)
                              .clamp(0, 100)
                              .toStringAsFixed(0),
                          progress.downloadedMb.toStringAsFixed(0),
                          progress.totalMb.toStringAsFixed(0),
                        ),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _cancel,
                  child: Text(l10n.setupCancelDownload),
                ),
              ],
            ),
          ),
        );
      case _Phase.installed:
        return _InfoCard(
          icon: Icons.check_circle_rounded,
          title: l10n.setupInstalled(
            _installedName ?? l10n.setupModelFallbackTitle,
          ),
          body: l10n.setupInstalledBody,
          tone: colors.primaryContainer,
          toneOn: colors.onPrimaryContainer,
        );
    }
  }
}

/// Immutable view of download progress for the UI.
class ModelDownloadProgressView {
  final double fraction;
  final double downloadedMb;
  final double totalMb;
  final String phase;

  const ModelDownloadProgressView({
    required this.fraction,
    required this.downloadedMb,
    required this.totalMb,
    required this.phase,
  });
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color? tone;
  final Color? toneOn;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.body,
    this.tone,
    this.toneOn,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // The screen passes theme container colours; map them to a banner kind so
    // the look comes from the shared AppBanner.
    final kind = tone == colors.errorContainer
        ? AppBannerKind.error
        : tone == colors.primaryContainer
            ? AppBannerKind.success
            : AppBannerKind.info;
    return AppBanner(kind: kind, title: title, message: body);
  }
}

class _LoadingCard extends StatelessWidget {
  final String label;
  const _LoadingCard({required this.label});

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    );
  }
}

class _DeviceSummary extends StatelessWidget {
  final DeviceHardwareProfile profile;
  const _DeviceSummary({required this.profile});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String gib(double? value) => value == null
        ? l10n.setupUnknown
        : l10n.setupSizeGb(value.toStringAsFixed(1));
    return Text(
      l10n.setupDeviceSummary(
        gib(profile.totalRamGB),
        gib(profile.availableRamGB),
        gib(profile.availableStorageGB),
      ),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    );
  }
}

String _formatSize(int sizeMb, AppLocalizations l10n) => sizeMb >= 1024
    ? l10n.setupSizeGb((sizeMb / 1024).toStringAsFixed(1))
    : l10n.setupSizeMb('$sizeMb');

class _ModelOptionTile extends StatelessWidget {
  final FirstModelOption option;
  final Future<void> Function(FirstModelOption option) onDownload;

  const _ModelOptionTile({required this.option, required this.onDownload});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final model = option.model;
    final capabilities = model.capabilities.join(', ');
    return Card.outlined(
      margin: const EdgeInsets.only(top: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            child: AppIcon(
              AppIcons.chip,
              size: 22,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          title: Text(model.name),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (model.description != null) ...[
                Text(model.description!),
                const SizedBox(height: 4),
              ],
              Text(
                l10n.setupModelSubtitle(
                  _formatSize(model.sizeMb, l10n),
                  model.license ?? capabilities,
                  option.recommendation.badge.label,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          trailing: IconButton.filledTonal(
            tooltip: l10n.setupDownloadModelTooltip(model.name),
            onPressed: () => onDownload(option),
            icon: const AppIcon(AppIcons.downloadRounded),
          ),
          titleTextStyle: theme.textTheme.titleSmall,
        ),
      ),
    );
  }
}

class _AlternativeActions extends StatelessWidget {
  final void Function(String route) onFinishTo;
  const _AlternativeActions({required this.onFinishTo});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.setupOtherWays,
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(AppIcons.dnsRounded),
          title: Text(l10n.setupOwnServerTitle),
          subtitle: Text(l10n.setupOwnServerSubtitle),
          trailing: const AppIcon(AppIcons.chevronRight),
          onTap: () => onFinishTo('/settings/privacy-network'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(AppIcons.folderOpenRounded),
          title: Text(l10n.setupImportGguf),
          trailing: const AppIcon(AppIcons.chevronRight),
          onTap: () => onFinishTo('/settings/local-models'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(AppIcons.scheduleRounded),
          title: Text(l10n.setupDecideLater),
          subtitle: Text(l10n.setupDecideLaterSubtitle),
          onTap: () => onFinishTo('/chat'),
        ),
      ],
    );
  }
}
