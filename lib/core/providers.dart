import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/error_log_service.dart';
import '../services/inference_service_factory.dart';
import '../services/inference_service.dart';
import '../services/ollama_service.dart';
import '../services/storage_service.dart';
import '../services/huggingface_service.dart';
import '../services/tool_calling_service.dart';
import '../services/generation_pipeline.dart';
import '../services/storage_rolling_summary_repository.dart';
import '../services/remote_provider_registry.dart';
import '../services/openai_server_service.dart';
import '../services/openai_compatible_inference_service.dart';
import '../services/app_secret_service.dart';
import '../services/device_tool_action_service.dart';
import '../services/device_spec_service.dart';
import '../services/device_telemetry_service.dart';
import '../services/external_navigation_service.dart';
import '../services/local_app_connector_service.dart';
import '../services/mcp_client_service.dart';
import '../services/rag_service.dart';
import '../services/tool_permission_store.dart';
import '../services/background_task_service.dart';
import '../services/audio_recording_service.dart';
import '../services/audio_transcription_service.dart';
import '../services/model_download_service.dart';
import '../services/model_store_service.dart';
import '../services/network_gateway.dart';
import '../services/network_policy_service.dart';
import '../services/search/search_module.dart';
import '../features/code/providers/code_providers.dart';
import '../features/code/services/code_bridge_tools.dart';
import 'constants/app_constants.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('StorageService must be initialized in main.dart');
});

final backgroundTaskServiceProvider = Provider<BackgroundTaskService>((ref) {
  throw UnimplementedError(
    'BackgroundTaskService must be initialized in main.dart',
  );
});

final audioRecordingServiceProvider = Provider<AudioRecordingService>((ref) {
  final service = AudioRecordingService();
  ref.onDispose(service.dispose);
  return service;
});

final audioTranscriptionServiceProvider = Provider<AudioTranscriptionService>((
  ref,
) {
  return AudioTranscriptionService(
    tasks: ref.watch(backgroundTaskServiceProvider),
  );
});

final modelDownloadServiceProvider = Provider<ModelDownloadService>((ref) {
  return ModelDownloadService(
    tasks: ref.watch(backgroundTaskServiceProvider),
  );
});

final modelStoreServiceProvider = Provider<ModelStoreService>((ref) {
  return ModelStoreService();
});

final appSecretServiceProvider = Provider<AppSecretService>((ref) {
  return const AppSecretService();
});

/// Web search settings, keys and MCP servers (see lib/services/search/).
final searchConfigSourceProvider = Provider<AppSearchConfigSource>((ref) {
  return AppSearchConfigSource(
    storage: ref.watch(storageServiceProvider),
    secrets: ref.watch(appSecretServiceProvider),
    webSearchAllowed: () => NetworkPolicyService().isTavilySearchEnabled,
  );
});

/// The multi-provider search router shared by tools and Settings.
final searchRouterProvider = Provider<SearchRouter>((ref) {
  final router = buildSearchRouter(
    gateway: NetworkGateway(),
    configSource: ref.watch(searchConfigSourceProvider),
  );
  ref.onDispose(router.dispose);
  return router;
});

final externalNavigationServiceProvider = Provider<ExternalNavigationService>((
  ref,
) {
  return ExternalNavigationService();
});

final deviceSpecServiceProvider = Provider<DeviceSpecService>((ref) {
  return DeviceSpecService();
});

final deviceTelemetryServiceProvider = Provider<DeviceTelemetryService>((ref) {
  return DeviceTelemetryService();
});

final localAppConnectorServiceProvider = Provider<LocalAppConnectorService>((
  ref,
) {
  final service = LocalAppConnectorService();
  ref.onDispose(service.dispose);
  return service;
});

final toolPermissionStoreProvider = Provider<ToolPermissionStore>((ref) {
  return ToolPermissionStore(ref.watch(storageServiceProvider));
});

final deviceHardwareProfileProvider = FutureProvider<DeviceHardwareProfile>((
  ref,
) {
  return ref.watch(deviceSpecServiceProvider).getHardwareProfile();
});

final ollamaServiceProvider = Provider<OllamaService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final savedUrl = storage.getSetting(
    AppConstants.ollamaBaseUrlKey,
    defaultValue: AppConstants.defaultOllamaBaseUrl,
  );
  return OllamaService(
    baseUrl: savedUrl is String ? savedUrl : AppConstants.defaultOllamaBaseUrl,
  );
});

final errorLogServiceProvider = Provider<ErrorLogService>((ref) {
  throw UnimplementedError('ErrorLogService must be initialized in main.dart');
});

final remoteProviderRegistryProvider = Provider<RemoteProviderRegistry>((ref) {
  return const RemoteProviderRegistry();
});

final inferenceServiceFactoryProvider = Provider<InferenceServiceFactory>((
  ref,
) {
  return InferenceServiceFactory(
    ollamaService: ref.watch(ollamaServiceProvider),
    errorLogService: ref.watch(errorLogServiceProvider),
    remoteProviderRegistry: ref.watch(remoteProviderRegistryProvider),
  );
});

final huggingFaceServiceProvider = Provider<HuggingFaceService>((ref) {
  return HuggingFaceService();
});

final mcpToolRegistryProvider = Provider<McpToolRegistry>((ref) {
  return McpToolRegistry(
    storage: ref.watch(storageServiceProvider),
    secrets: ref.watch(appSecretServiceProvider),
  );
});

final toolCallingServiceProvider = Provider<ToolCallingService>((ref) {
  final storage = ref.watch(storageServiceProvider);
  final rag = ref.watch(ragServiceProvider);
  final mcpRegistry = ref.watch(mcpToolRegistryProvider);
  final service = ToolCallingService(
    secrets: ref.watch(appSecretServiceProvider),
    searchRouter: ref.watch(searchRouterProvider),
    telemetry: ref.watch(deviceTelemetryServiceProvider),
    connectors: ref.watch(localAppConnectorServiceProvider),
    deviceActions: PlatformDeviceToolActionService(
      storage: storage,
    ),
    ragSearchHandler: (query) async {
      final retrieved = await rag.retrieveContext(query, topK: 4);
      if (retrieved.isEmpty) {
        return 'No matching excerpts found in local Knowledge Base.';
      }
      return retrieved.promptContext;
    },
    handoffHandler: (personaId, task) async {
      final personas = storage.getPersonas();
      final match = personas.where(
        (p) =>
            p.id.toLowerCase() == personaId.toLowerCase() ||
            p.name.toLowerCase().contains(personaId.toLowerCase()),
      );
      if (match.isNotEmpty) {
        final target = match.first;
        return jsonEncode({
          'delegated': true,
          'persona_id': target.id,
          'persona_name': target.name,
          'avatar_seed': target.avatarSeed ?? '',
          'task': task,
        });
      }
      return jsonEncode({
        'delegated': true,
        'persona_id': personaId,
        'task': task,
      });
    },
    skillLoaderHandler: (skillId) async {
      final enabledSkills =
          storage.getSkills().where((s) => s.isEnabled).toList();
      final lower = skillId.toLowerCase();
      for (final skill in enabledSkills) {
        if (skill.id.toLowerCase() == lower ||
            skill.title.toLowerCase() == lower) {
          return jsonEncode({
            'loaded': true,
            'skill_id': skill.id,
            'title': skill.title,
            'instructions': skill.body,
          });
        }
      }
      return jsonEncode({
        'loaded': false,
        'skill_id': skillId,
        'available_skills': [
          for (final skill in enabledSkills)
            {'id': skill.id, 'description': skill.description},
        ],
      });
    },
  );
  mcpRegistry.syncIntoToolService(service);
  registerCodeBridgeTools(
    service: service,
    client: ref.watch(localBridgeClientProvider),
    contextProvider: () => ref.read(activeCodeExecutionContextProvider),
  );
  return service;
});

final generationPipelineProvider = Provider<GenerationPipeline>((ref) {
  return GenerationPipeline(
    inferenceFactory: ref.watch(inferenceServiceFactoryProvider),
    toolService: ref.watch(toolCallingServiceProvider),
    summaryRepository: StorageRollingSummaryRepository(
      ref.watch(storageServiceProvider),
    ),
  );
});

final openAiServerServiceProvider = Provider<OpenAiServerService>((ref) {
  final factory = ref.watch(inferenceServiceFactoryProvider);
  final remoteRegistry = ref.watch(remoteProviderRegistryProvider);
  final service = OpenAiServerService(
    pipeline: ref.watch(generationPipelineProvider),
    listModels: () async {
      final models = <LLMModel>[];
      try {
        models.addAll(await factory.local().listModels());
      } catch (_) {}
      try {
        models.addAll(await factory.ollama().listModels());
      } catch (_) {}
      for (final config in await remoteRegistry.load()) {
        try {
          models.addAll(
            await OpenAiCompatibleInferenceService(config).listModels(),
          );
        } catch (_) {}
      }
      return models;
    },
    embed: (text, modelId) async {
      final service = await factory.chooseForModel(modelId);
      return service.generateEmbeddings(text, modelId);
    },
  );
  ref.onDispose(service.stopServer);
  return service;
});

// Re-export RAG providers from rag_service.dart
// (They are defined in rag_service.dart and embedding_service.dart)
