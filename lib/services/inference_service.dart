typedef ProgressCallback = void Function(InferenceProgress progress);

enum InferenceBackend { local, ollama, remote }

class InferenceProgress {
  final double? progress;
  final String status;
  final bool isError;

  const InferenceProgress({
    required this.status,
    this.progress,
    this.isError = false,
  });
}

class LLMModel {
  final String id;
  final String name;
  final InferenceBackend backend;
  final int? sizeBytes;
  final bool isDownloaded;
  final bool supportsVision;
  final bool supportsAudio;
  final bool supportsToolCalling;
  final int? quantizationBits;

  const LLMModel({
    required this.id,
    required this.name,
    required this.backend,
    this.sizeBytes,
    this.isDownloaded = false,
    this.supportsVision = false,
    this.supportsAudio = false,
    this.supportsToolCalling = false,
    this.quantizationBits,
  });
}

class ChatRequestMessage {
  final String role;
  final String content;
  final List<String>? images;
  final List<String>? audioPaths;

  const ChatRequestMessage({
    required this.role,
    required this.content,
    this.images,
    this.audioPaths,
  });

  Map<String, dynamic> toOllamaJson() {
    return {
      'role': role,
      'content': content,
      if (images != null && images!.isNotEmpty) 'images': images,
    };
  }
}

/// A tool the model may call, described by a JSON schema. Runtimes that
/// support structured tool calling use it to constrain the model's output.
class ToolSchema {
  final String name;
  final String description;
  final Map<String, dynamic> parameters;

  const ToolSchema({
    required this.name,
    required this.description,
    required this.parameters,
  });
}

class ChatRequest {
  final String modelId;
  final List<ChatRequestMessage> messages;

  /// Tools the model may call. Empty for a plain chat.
  final List<ToolSchema> tools;
  final String? systemPrompt;
  final double temperature;
  final double topP;
  final int topK;
  final int maxTokens;

  /// Ask the model provider to search the web itself (native grounding),
  /// when the remote runtime supports it. Ignored by local runtimes.
  final bool webGrounding;

  /// Two-letter country hint for [webGrounding].
  final String? groundingRegion;

  /// Whether a reasoning model may "think" before answering. Off for simple
  /// turns so small models answer straight away.
  final bool enableThinking;

  /// Most tokens a reasoning block may use before the runtime closes it and
  /// makes the model answer. Null means no cap beyond [maxTokens].
  final int? thinkingBudgetTokens;

  /// The model must call one of [tools] instead of answering in text. Used
  /// for the first step of a request that clearly needs a tool.
  final bool requireToolCall;

  const ChatRequest({
    required this.modelId,
    required this.messages,
    this.systemPrompt,
    this.temperature = 0.7,
    this.topP = 0.9,
    this.topK = 40,
    this.maxTokens = 512,
    this.tools = const [],
    this.webGrounding = false,
    this.groundingRegion,
    this.enableThinking = true,
    this.thinkingBudgetTokens,
    this.requireToolCall = false,
  });

  /// This request with [requireToolCall] set to [value].
  ChatRequest withToolRequirement(bool value) => ChatRequest(
        modelId: modelId,
        messages: messages,
        systemPrompt: systemPrompt,
        temperature: temperature,
        topP: topP,
        topK: topK,
        maxTokens: maxTokens,
        tools: tools,
        webGrounding: webGrounding,
        groundingRegion: groundingRegion,
        enableThinking: enableThinking,
        thinkingBudgetTokens: thinkingBudgetTokens,
        requireToolCall: value,
      );
}

class ChatToken {
  final String text;
  final bool isThinking;

  const ChatToken({required this.text, this.isThinking = false});
}

class InferenceMetrics {
  final double tokensPerSecond;
  final double millisecondsPerToken;
  final Duration totalTime;
  final int promptTokens;
  final int completionTokens;
  final bool tokenCountsEstimated;

  const InferenceMetrics({
    this.tokensPerSecond = 0,
    this.millisecondsPerToken = 0,
    this.totalTime = Duration.zero,
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.tokenCountsEstimated = false,
  });
}

abstract class InferenceService {
  Future<bool> isAvailable();
  Future<List<LLMModel>> listModels();
  Future<void> loadModel(String modelId, {ProgressCallback? onProgress});
  Future<void> unloadModel(String modelId);
  Stream<ChatToken> chatStream(ChatRequest request);
  Future<List<double>> generateEmbeddings(String text, String modelId);
  Future<InferenceMetrics> getMetrics();
}

class InferenceException implements Exception {
  final String message;
  final Object? cause;

  const InferenceException(this.message, [this.cause]);

  @override
  String toString() => cause == null ? message : '$message: $cause';
}

class InsufficientMemoryError extends InferenceException {
  const InsufficientMemoryError(super.message, [super.cause]);
}

/// The model on disk is a format this runtime cannot load (for example a
/// GGUF file given to the Cactus runtime). Carries user-facing guidance.
class ModelFormatUnsupportedError extends InferenceException {
  const ModelFormatUnsupportedError(super.message, [super.cause]);
}

class ModelCorruptedError extends InferenceException {
  const ModelCorruptedError(super.message, [super.cause]);
}

class InferenceError extends InferenceException {
  const InferenceError(super.message, [super.cause]);
}

/// Thrown when inference hits the active context window limit (including
/// truncated tool-call JSON arguments). Preserves any [partialOutput] already
/// generated so the UI can keep the partial reply and offer a one-tap
/// "Raise context & reload" flow.
class ContextExhaustedError extends InferenceException {
  final String partialOutput;
  final int? currentContextSize;
  final bool truncatedToolCall;
  final String? truncatedToolName;

  const ContextExhaustedError(
    String message, {
    this.partialOutput = '',
    this.currentContextSize,
    this.truncatedToolCall = false,
    this.truncatedToolName,
    Object? cause,
  }) : super(message, cause);
}
