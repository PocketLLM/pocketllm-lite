import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../model_browser/domain/model_store_model.dart';
import '../../../model_browser/providers/model_store_provider.dart';
import 'chat_provider.dart';
import 'models_provider.dart';

@immutable
class QuickModelDownloadState {
  const QuickModelDownloadState({
    this.isDownloading = false,
    this.modelId,
    this.modelName,
    this.progress = 0.0,
    this.downloadedMb = 0.0,
    this.totalMb = 0.0,
    this.error,
  });

  final bool isDownloading;
  final String? modelId;
  final String? modelName;
  final double progress;
  final double downloadedMb;
  final double totalMb;
  final String? error;
}

/// Drives lightweight background starter-model downloads initiated from the
/// 4-option Liquid Glass "Set up a model" sheet while surfacing live progress
/// over the swimming ASCII shark in the empty Chat stage.
class QuickModelDownloadNotifier extends Notifier<QuickModelDownloadState> {
  CancelToken? _cancelToken;

  @override
  QuickModelDownloadState build() => const QuickModelDownloadState();

  Future<void> startStarterDownload(ModelStoreModel model) async {
    if (state.isDownloading) return;
    _cancelToken = CancelToken();
    state = QuickModelDownloadState(
      isDownloading: true,
      modelId: model.id,
      modelName: model.name,
      progress: 0.0,
      downloadedMb: 0.0,
      totalMb: model.sizeMb.toDouble(),
    );

    try {
      final downloads = ref.read(modelDownloadServiceProvider);
      await downloads.downloadGgufModel(
        model,
        cancelToken: _cancelToken,
        trigger: 'chat_setup_sheet',
        onProgress: (p) {
          state = QuickModelDownloadState(
            isDownloading: true,
            modelId: model.id,
            modelName: model.name,
            progress: p.progress.clamp(0.0, 1.0),
            downloadedMb: p.downloadedBytes / (1024 * 1024),
            totalMb: p.totalBytes > 0
                ? p.totalBytes / (1024 * 1024)
                : model.sizeMb.toDouble(),
          );
        },
      );

      ref.invalidate(installedStoreModelIdsProvider);
      await ref.read(modelManagerProvider.notifier).scanLocalModels();
      await ref
          .read(storageServiceProvider)
          .saveSetting(AppConstants.defaultModelKey, model.id);
      ref.invalidate(unifiedModelsProvider);
      ref.read(chatProvider.notifier).setModel(model.id);

      state = const QuickModelDownloadState();
    } catch (e) {
      final cancelled = _cancelToken?.isCancelled ?? false;
      state = QuickModelDownloadState(
        isDownloading: false,
        error: cancelled ? null : '$e',
      );
    } finally {
      _cancelToken = null;
    }
  }

  void cancel() {
    _cancelToken?.cancel('Cancelled by user');
    state = const QuickModelDownloadState();
  }

  void clearError() {
    if (state.error != null) {
      state = const QuickModelDownloadState();
    }
  }
}

final quickModelDownloadProvider =
    NotifierProvider<QuickModelDownloadNotifier, QuickModelDownloadState>(
  QuickModelDownloadNotifier.new,
);
