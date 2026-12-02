import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../design_system/design_system.dart';
import '../../services/external_navigation_service.dart';
import '../../services/update_service.dart';
import 'download_progress_button.dart';

/// Dialog to show GitHub release notes, permission prompts, inline download
/// progress, SHA-256 verification status, and native Android installation.
class UpdateDialog extends StatefulWidget {
  final AppRelease release;
  final VoidCallback? onDismissed;
  final VoidCallback? onSkipVersion;
  final UpdateService? updateService;

  const UpdateDialog({
    super.key,
    required this.release,
    this.onDismissed,
    this.onSkipVersion,
    this.updateService,
  });

  /// Show the update dialog.
  static Future<void> show(
    BuildContext context,
    AppRelease release, {
    VoidCallback? onDismissed,
    UpdateService? updateService,
  }) async {
    return showGlassDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => UpdateDialog(
        release: release,
        onDismissed: onDismissed,
        updateService: updateService,
      ),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final UpdateService _updateService;
  bool _isDownloading = false;
  bool _isCheckingPermission = false;
  bool _canCancelDownload = false;
  bool _needsInstallPermission = false;
  bool _awaitingInstallPermission = false;
  double? _downloadProgress;
  int? _downloadedBytes;
  int? _totalBytes;
  String? _verifiedApkPath;
  String _status = '';
  String? _error;

  StreamSubscription<UpdateInstallEvent>? _subscription;
  UpdateCancelToken? _cancelToken;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _updateService = widget.updateService ?? UpdateService();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelToken?.cancel();
    unawaited(_subscription?.cancel());
    _pulseController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingInstallPermission) {
      unawaited(_resumeAfterPermissionCheck());
    }
  }

  Future<void> _resumeAfterPermissionCheck() async {
    final granted = await _updateService.canRequestPackageInstalls();
    if (!mounted) return;
    if (!granted) {
      setState(() {
        _needsInstallPermission = true;
        _isCheckingPermission = false;
      });
      return;
    }

    setState(() {
      _awaitingInstallPermission = false;
      _needsInstallPermission = false;
      _error = null;
    });

    if (_verifiedApkPath != null) {
      await _installCachedApk();
    } else {
      await _startDownload();
    }
  }

  Future<void> _openInstallSettings() async {
    if (!mounted) return;
    setState(() {
      _needsInstallPermission = true;
      _awaitingInstallPermission = true;
      _isDownloading = false;
      _isCheckingPermission = false;
      _status =
          'Allow "Install unknown apps" in Android Settings, then return here — installation will continue automatically.';
    });
    await _updateService.openInstallUnknownAppsSettings();
  }

  Future<void> _handlePrimaryAction() async {
    if (_isDownloading || _isCheckingPermission) return;
    if (widget.release.apkDownloadUrl == null ||
        widget.release.apkSha256 == null) {
      setState(() {
        _error =
            'Direct installation requires an APK and a published SHA-256 checksum.';
      });
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _isCheckingPermission = true;
      _error = null;
      _status = 'Checking install permission…';
    });

    final granted = await _updateService.canRequestPackageInstalls();
    if (!mounted) return;

    if (!granted) {
      await _openInstallSettings();
      return;
    }

    setState(() {
      _isCheckingPermission = false;
      _needsInstallPermission = false;
      _awaitingInstallPermission = false;
    });

    if (_verifiedApkPath != null) {
      await _installCachedApk();
    } else {
      await _startDownload();
    }
  }

  Future<void> _installCachedApk() async {
    final apkPath = _verifiedApkPath;
    final expectedSha = widget.release.apkSha256;
    if (apkPath == null || expectedSha == null) {
      await _startDownload();
      return;
    }

    setState(() {
      _isDownloading = true;
      _canCancelDownload = false;
      _downloadProgress = 1.0;
      _status = 'Opening Android installer…';
      _error = null;
    });

    final result = await _updateService.installVerifiedApk(
      apkPath,
      expectedSha256: expectedSha,
    );
    if (!mounted) return;

    switch (result.status) {
      case UpdateInstallStatus.installed:
        setState(() {
          _isDownloading = false;
          _status = 'Installation complete!';
        });
        Navigator.of(context).pop();
        break;
      case UpdateInstallStatus.permissionRequired:
        setState(() {
          _isDownloading = false;
        });
        await _openInstallSettings();
        break;
      case UpdateInstallStatus.canceled:
        setState(() {
          _isDownloading = false;
          _status = '';
          _error =
              'Installation was canceled. Tap Install Update to try again.';
        });
        break;
      case UpdateInstallStatus.checksumError:
      case UpdateInstallStatus.downloadError:
        setState(() {
          _verifiedApkPath = null;
          _isDownloading = false;
          _error = result.message ?? 'Could not read downloaded APK.';
        });
        break;
      default:
        setState(() {
          _isDownloading = false;
          _error = result.message ?? 'Installation failed. Please try again.';
        });
        break;
    }
  }

  Future<void> _startDownload() async {
    if (widget.release.apkDownloadUrl == null ||
        widget.release.apkSha256 == null) {
      return;
    }

    await _subscription?.cancel();
    _cancelToken = UpdateCancelToken();

    setState(() {
      _isDownloading = true;
      _isCheckingPermission = false;
      _canCancelDownload = true;
      _downloadProgress = 0.0;
      _downloadedBytes = 0;
      _totalBytes = null;
      _status = 'Starting download…';
      _error = null;
    });

    try {
      _subscription = _updateService
          .downloadAndInstallUpdate(
        widget.release.apkDownloadUrl!,
        sha256: widget.release.apkSha256,
        filename: widget.release.apkFilename,
        cancelToken: _cancelToken,
      )
          .listen(
        (event) {
          if (!mounted) return;
          switch (event.status) {
            case UpdateInstallStatus.checkingPermission:
              setState(() {
                _canCancelDownload = false;
                _status = event.message ?? 'Checking permissions…';
              });
              break;
            case UpdateInstallStatus.permissionRequired:
              setState(() {
                _verifiedApkPath = event.apkPath ?? _verifiedApkPath;
                _isDownloading = false;
                _canCancelDownload = false;
                _downloadProgress = 1.0;
              });
              unawaited(_openInstallSettings());
              break;
            case UpdateInstallStatus.downloading:
              setState(() {
                _canCancelDownload = true;
                _downloadProgress = event.progress;
                _downloadedBytes = event.downloadedBytes;
                _totalBytes = event.totalBytes;
                _status = _formatDownloadingLabel(
                  event.downloadedBytes,
                  event.totalBytes,
                  event.message,
                );
              });
              break;
            case UpdateInstallStatus.verifying:
              setState(() {
                _canCancelDownload = false;
                _downloadProgress = 1.0;
                _verifiedApkPath = event.apkPath ?? _verifiedApkPath;
                _status = event.message ?? 'Verifying SHA-256 signature…';
              });
              break;
            case UpdateInstallStatus.installing:
              setState(() {
                _canCancelDownload = false;
                _downloadProgress = 1.0;
                _verifiedApkPath = event.apkPath ?? _verifiedApkPath;
                _status = event.message ?? 'Opening Android installer…';
              });
              break;
            case UpdateInstallStatus.installed:
              setState(() {
                _isDownloading = false;
                _canCancelDownload = false;
                _status = 'Installation complete!';
              });
              Navigator.of(context).pop();
              break;
            case UpdateInstallStatus.canceled:
              final hasCachedApk =
                  event.apkPath != null || _verifiedApkPath != null;
              setState(() {
                _verifiedApkPath = event.apkPath ?? _verifiedApkPath;
                _isDownloading = false;
                _canCancelDownload = false;
                _error = hasCachedApk
                    ? 'Installation was canceled. Tap Install Update to try again.'
                    : 'Download was canceled.';
              });
              break;
            case UpdateInstallStatus.downloadError:
            case UpdateInstallStatus.checksumError:
            case UpdateInstallStatus.installationError:
              setState(() {
                _verifiedApkPath =
                    event.status == UpdateInstallStatus.installationError
                        ? (event.apkPath ?? _verifiedApkPath)
                        : null;
                _isDownloading = false;
                _canCancelDownload = false;
                _error = event.message ?? 'Update failed. Please try again.';
              });
              break;
          }
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _isDownloading = false;
            _canCancelDownload = false;
            _error = 'Error: $error';
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to start download: $e';
        _isDownloading = false;
        _canCancelDownload = false;
      });
    }
  }

  void _cancelDownload() {
    HapticFeedback.selectionClick();
    _cancelToken?.cancel();
    setState(() {
      _isDownloading = false;
      _canCancelDownload = false;
      _downloadProgress = null;
      _status = '';
      _error = 'Download was canceled.';
    });
  }

  String _formatDownloadingLabel(
    int? downloaded,
    int? total,
    String? fallback,
  ) {
    if (downloaded != null && downloaded > 0) {
      final dlMb = (downloaded / (1024 * 1024)).toStringAsFixed(1);
      if (total != null && total > 0) {
        final totalMb = (total / (1024 * 1024)).toStringAsFixed(1);
        return '$dlMb / $totalMb MB';
      }
      return 'Downloading… $dlMb MB';
    }
    return fallback ?? 'Starting download…';
  }

  Future<void> _openReleasePage() async {
    final url = Uri.parse(_updateService.getLatestReleaseUrl());
    HapticFeedback.lightImpact();
    try {
      await ExternalNavigationService().openHttpUrl(
        url,
        trigger: 'update_dialog_release_page',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  void _dismissUpdate() {
    HapticFeedback.lightImpact();
    widget.onDismissed?.call();
    Navigator.of(context).pop();
  }

  Future<void> _skipThisVersion() async {
    HapticFeedback.mediumImpact();
    await _updateService.setDismissedVersion(widget.release.version);
    widget.onSkipVersion?.call();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final busy = _isDownloading || _isCheckingPermission;

    final String idleLabel;
    if (_verifiedApkPath != null) {
      idleLabel = 'Install Update';
    } else if (_needsInstallPermission) {
      idleLabel = 'Allow Install Permission';
    } else {
      idleLabel = 'Download & Install';
    }

    final liveLabel = _status.isNotEmpty
        ? _status
        : _formatDownloadingLabel(_downloadedBytes, _totalBytes, null);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 620),
          child: GlassPanel(
            radius: 28,
            density: GlassDensity.regular,
            shadow: true,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Neutral Liquid Glass Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
                    child: Row(
                      children: [
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: 1.0 + (_pulseController.value * 0.06),
                              child: child,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: colors.onSurface.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: colors.outlineVariant
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: AppIcon(
                              AppIcons.systemUpdate,
                              color: colors.onSurface,
                              size: 24,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Update Available!',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      colors.onSurface.withValues(alpha: 0.09),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'v${widget.release.version}',
                                  style: TextStyle(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!busy)
                          GlassCloseCircleButton(
                            size: 34,
                            onTap: _dismissUpdate,
                          ),
                      ],
                    ),
                  ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.release.body.isNotEmpty) ...[
                      Text(
                        "What's New",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colors.outline.withValues(alpha: 0.3),
                          ),
                        ),
                        child: MarkdownBody(
                          data: widget.release.body,
                          styleSheet:
                              MarkdownStyleSheet.fromTheme(theme).copyWith(
                            p: theme.textTheme.bodyMedium,
                            listBullet: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ),
                    ],
                    if (_needsInstallPermission) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.onSurface.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: colors.outlineVariant.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.security_update_good_rounded,
                                  size: 20,
                                  color: colors.onSurface,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Allow app install permission',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: colors.onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Enable "Allow from this source" for Blorple in Android Settings, then come back — the update will continue automatically.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _openInstallSettings,
                              style: TextButton.styleFrom(
                                foregroundColor: colors.onSurface,
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: const Text('Open Install Settings'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (widget.release.apkDownloadUrl == null ||
                        widget.release.apkSha256 == null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              colors.tertiaryContainer.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.infoOutline,
                              color: colors.onTertiaryContainer,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.release.apkDownloadUrl == null
                                    ? 'No APK is attached. Open GitHub Releases for available assets.'
                                    : 'The release has no matching SHA-256 asset, so direct installation is disabled.',
                                style: TextStyle(
                                  color: colors.onTertiaryContainer,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            AppIcon(
                              AppIcons.errorOutline,
                              color: colors.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: colors.error,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.3),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (widget.release.apkDownloadUrl != null &&
                          widget.release.apkSha256 != null)
                        Expanded(
                          child: DownloadProgressButton(
                            isDownloading: busy,
                            progress: _downloadProgress,
                            idleLabel: idleLabel,
                            downloadingLabel: liveLabel,
                            onPressed: _handlePrimaryAction,
                            onCancel:
                                _canCancelDownload ? _cancelDownload : null,
                            height: 50,
                            borderRadius: 12,
                          ),
                        )
                      else
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _openReleasePage,
                            icon: const AppIcon(AppIcons.openInNew),
                            label: const Text('Open GitHub Releases'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colors.onSurface,
                              foregroundColor: colors.surface,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!busy) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _dismissUpdate,
                            child: const Text('Later'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextButton(
                            onPressed: _skipThisVersion,
                            child: const Text('Skip This Version'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  ),
  ),
  );
  }
}

/// A premium, mathematically flowing audio-like waveform loader
class WaveformLoader extends StatefulWidget {
  final Color? color;
  final double maxHeight;
  final double minHeight;
  final double barWidth;
  final int barCount;

  const WaveformLoader({
    super.key,
    this.color,
    this.maxHeight = 48.0,
    this.minHeight = 12.0,
    this.barWidth = 5.0,
    this.barCount = 9,
  });

  @override
  State<WaveformLoader> createState() => _WaveformLoaderState();
}

class _WaveformLoaderState extends State<WaveformLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = widget.color ?? theme.colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.barCount, (index) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double phase = (index * 2 * math.pi / widget.barCount);
            final double angle = (_controller.value * 2 * math.pi) - phase;
            final double value = (math.sin(angle) + 1.0) / 2.0;

            final double height = widget.minHeight +
                (widget.maxHeight - widget.minHeight) * value;

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: widget.barWidth,
              height: height,
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.3 + (value * 0.7)),
                borderRadius: BorderRadius.circular(widget.barWidth / 2),
                boxShadow: [
                  BoxShadow(
                    color: activeColor.withValues(alpha: value * 0.3),
                    blurRadius: 6,
                    spreadRadius: 0,
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
