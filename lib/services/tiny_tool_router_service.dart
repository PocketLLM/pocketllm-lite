import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/providers.dart';
import 'inference_service.dart';
import 'storage_service.dart';
import 'tool_calling_service.dart';

/// Dedicated tiny function-calling sidecar router (e.g., FunctionGemma 270M
/// GGUF or `.litertlm`) that handles reliable first-pass tool selection before
/// the main chat model writes the natural-language answer.
class TinyToolRouterService {
  static const String recommendedModelHint =
      'FunctionGemma 270M (GGUF or .litertlm) or any fast <1B tool model';

  static const String _routerSystemPrompt =
      'You are a fast tool-routing classifier. Inspect the user message and '
      'the available tools. If a tool is needed, emit ONLY the tool call with '
      'exact arguments. If no tool is needed, reply ONLY with "NO_TOOL".';

  final StorageService? _storage;

  const TinyToolRouterService({StorageService? storage}) : _storage = storage;

  String? get configuredModelId {
    final raw = _storage?.getSetting(AppConstants.toolRouterModelIdKey);
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  Future<void> setConfiguredModelId(String? modelId) async {
    final storage = _storage;
    if (storage == null) return;
    await storage.saveSetting(
      AppConstants.toolRouterModelIdKey,
      modelId?.trim() ?? '',
    );
  }

  /// Runs a fast, deterministic (`temperature: 0.0`, `enableThinking: false`)
  /// single-turn tool-routing pass against [routerModelId].
  ///
  /// Returns any parsed [ParsedToolCall]s, or an empty list if no tool is
  /// needed or the router fails (caller then falls back cleanly to the main
  /// model's own pass).
  Future<List<ParsedToolCall>> routeTools({
    required String routerModelId,
    required InferenceService routerService,
    required ToolCallingService toolService,
    required List<ChatRequestMessage> conversationMessages,
    required List<ToolSchema> tools,
    Set<String>? allowedTools,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (tools.isEmpty || conversationMessages.isEmpty) return const [];
    final recentTail = conversationMessages.length <= 4
        ? conversationMessages
        : conversationMessages.sublist(conversationMessages.length - 4);
    final instructionSuffix =
        toolService.getToolSystemInstructions(allowedTools: allowedTools);
    final req = ChatRequest(
      modelId: routerModelId,
      messages: recentTail,
      systemPrompt: '$_routerSystemPrompt\n\n$instructionSuffix',
      temperature: 0.0,
      topP: 1.0,
      topK: 1,
      maxTokens: 192,
      tools: tools,
      enableThinking: false,
      requireToolCall: false,
    );
    try {
      final buffer = StringBuffer();
      await for (final token
          in routerService.chatStream(req).timeout(timeout)) {
        buffer.write(token.text);
      }
      final raw = buffer.toString().trim();
      if (raw.isEmpty || raw.toUpperCase() == 'NO_TOOL') {
        return const [];
      }
      final parsed = toolService.parseToolCalls(raw);
      return parsed
          .where(
            (call) => allowedTools == null || allowedTools.contains(call.name),
          )
          .toList(growable: false);
    } catch (_) {
      // Never block the user's chat if the optional tiny router is unavailable.
      return const [];
    }
  }
}

final tinyToolRouterServiceProvider = Provider<TinyToolRouterService>((ref) {
  return TinyToolRouterService(storage: ref.watch(storageServiceProvider));
});
