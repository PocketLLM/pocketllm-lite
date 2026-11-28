import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../models/local_model.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../services/generation_pipeline.dart';
import '../../../../services/inference_service.dart';
import '../../../../services/network_policy_service.dart';

class PromptEnhancerState {
  static const _unset = Object();
  final String? selectedModelId;
  final bool isLoading;

  PromptEnhancerState({this.selectedModelId, this.isLoading = false});

  PromptEnhancerState copyWith({
    Object? selectedModelId = _unset,
    bool? isLoading,
  }) {
    return PromptEnhancerState(
      selectedModelId: identical(selectedModelId, _unset)
          ? this.selectedModelId
          : selectedModelId as String?,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class PromptEnhancerNotifier extends Notifier<PromptEnhancerState> {
  @override
  PromptEnhancerState build() {
    final storage = ref.read(storageServiceProvider);
    final savedModelId = storage.getSetting(
      AppConstants.promptEnhancerModelKey,
      defaultValue: null,
    );
    return PromptEnhancerState(selectedModelId: savedModelId);
  }

  Future<void> setSelectedModel(String? modelId) async {
    state = state.copyWith(selectedModelId: modelId);
    final storage = ref.read(storageServiceProvider);
    await storage.saveSetting(AppConstants.promptEnhancerModelKey, modelId);
  }

  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }

  Future<String> enhancePrompt(
    String input, {
    String? fallbackModelId,
  }) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return input;

    final localState = ref.read(modelManagerProvider);
    final isStrictOffline = NetworkPolicyService().isStrictOfflineMode;

    bool isDownloadedLocal(String? id) {
      if (id == null || id.isEmpty) return false;
      return localState.models[id]?.status == DownloadStatus.downloaded;
    }

    String? resolvedModelId = state.selectedModelId;
    if (resolvedModelId == null || resolvedModelId.isEmpty) {
      resolvedModelId = fallbackModelId;
    }

    // In Strict Offline Mode, never route enhancement to a non-local model.
    if (isStrictOffline && !isDownloadedLocal(resolvedModelId)) {
      resolvedModelId = isDownloadedLocal(localState.activeLoadedId)
          ? localState.activeLoadedId
          : localState.models.values
              .where((m) => m.status == DownloadStatus.downloaded)
              .map((m) => m.id)
              .firstOrNull;
    }

    if (resolvedModelId == null || resolvedModelId.isEmpty) {
      return _deterministicLocalEnhance(trimmed);
    }

    state = state.copyWith(isLoading: true);
    try {
      final result = await ref.read(generationPipelineProvider).complete(
            ChatRequest(
              modelId: resolvedModelId,
              messages: [ChatRequestMessage(role: 'user', content: trimmed)],
              systemPrompt: AppConstants.promptEnhancerSystemPrompt,
              temperature: 0.2,
              topP: 0.8,
              maxTokens: 768,
            ),
            options: const GenerationOptions(
              enableMemory: false,
              enableTools: false,
            ),
          );
      final enhanced = result.text.trim();
      return enhanced.isNotEmpty
          ? enhanced
          : _deterministicLocalEnhance(trimmed);
    } catch (_) {
      // Fall back cleanly to on-device deterministic structuring so the user
      // never hits a dead-end error when local inference is busy or unloaded.
      return _deterministicLocalEnhance(trimmed);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Zero-network deterministic prompt structuring fallback when no local or
  /// reachable model can be invoked right now.
  String _deterministicLocalEnhance(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length < 12) {
      return 'Task:\n$cleaned\n\nRequirements:\n- Be direct and accurate.\n- Verify assumptions briefly.';
    }
    final capitalized = cleaned[0].toUpperCase() + cleaned.substring(1);
    return 'Task:\n$capitalized\n\nRequirements:\n- Provide a clear, structured response.\n- State any key edge cases or assumptions concisely.';
  }
}

final promptEnhancerProvider =
    NotifierProvider<PromptEnhancerNotifier, PromptEnhancerState>(
  PromptEnhancerNotifier.new,
);
