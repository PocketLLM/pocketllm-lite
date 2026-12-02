import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../../../core/router.dart';
import '../../../models/local_model.dart';
import '../../../providers/model_manager_provider.dart';
import '../../../services/generation_pipeline.dart';
import '../../../services/inference_service.dart';
import '../../../services/tool_calling_service.dart';
import '../../../services/tool_permission_store.dart';
import '../../chat/domain/models/chat_message.dart';
import '../../chat/domain/models/tool_call_record.dart';
import '../../chat/presentation/providers/chat_provider.dart';
import '../domain/code_models.dart';
import '../presentation/widgets/pairing_confirm_dialog.dart';
import '../services/bridge_client.dart';
import '../services/bridge_pairing_service.dart';
import '../services/code_bridge_tools.dart';
import '../services/command_safety_guard.dart';

final localBridgeClientProvider = Provider<LocalBridgeClient>((ref) {
  final client = LocalBridgeClient();
  ref.onDispose(client.close);
  return client;
});

final bridgePairingChannelProvider = Provider<BridgePairingChannel>((ref) {
  final channel = BridgePairingChannel();
  ref.onDispose(channel.dispose);
  return channel;
});

/// Holds the active Code Mode execution context for the currently running turn.
final activeCodeExecutionContextProvider =
    NotifierProvider<_ActiveCodeCtxNotifier, CodeBridgeExecutionContext?>(
  _ActiveCodeCtxNotifier.new,
);

class _ActiveCodeCtxNotifier extends Notifier<CodeBridgeExecutionContext?> {
  @override
  CodeBridgeExecutionContext? build() => null;

  void setContext(CodeBridgeExecutionContext? ctx) => state = ctx;
}

class CodeDevicesState {
  final List<BridgeDevice> devices;
  final String? activeDeviceId;
  final Map<String, List<TerminalSessionInfo>> sessionsByDevice;
  final List<BridgeJobInfo> jobs;
  final bool isPolling;
  final String? lastPairingNotice;

  const CodeDevicesState({
    this.devices = const [],
    this.activeDeviceId,
    this.sessionsByDevice = const {},
    this.jobs = const [],
    this.isPolling = false,
    this.lastPairingNotice,
  });

  BridgeDevice? get activeDevice {
    if (devices.isEmpty) return null;
    if (activeDeviceId != null) {
      for (final d in devices) {
        if (d.id == activeDeviceId) return d;
      }
    }
    return devices.first;
  }

  List<TerminalSessionInfo> sessionsFor(String? deviceId) {
    if (deviceId == null) return const [];
    return sessionsByDevice[deviceId] ?? const [];
  }

  int get runningJobsCount => jobs.where((j) => j.isRunning).length;

  CodeDevicesState copyWith({
    List<BridgeDevice>? devices,
    String? activeDeviceId,
    bool clearActiveDevice = false,
    Map<String, List<TerminalSessionInfo>>? sessionsByDevice,
    List<BridgeJobInfo>? jobs,
    bool? isPolling,
    String? lastPairingNotice,
    bool clearPairingNotice = false,
  }) {
    return CodeDevicesState(
      devices: devices ?? this.devices,
      activeDeviceId:
          clearActiveDevice ? null : (activeDeviceId ?? this.activeDeviceId),
      sessionsByDevice: sessionsByDevice ?? this.sessionsByDevice,
      jobs: jobs ?? this.jobs,
      isPolling: isPolling ?? this.isPolling,
      lastPairingNotice: clearPairingNotice
          ? null
          : (lastPairingNotice ?? this.lastPairingNotice),
    );
  }
}

class CodeDevicesNotifier extends Notifier<CodeDevicesState> {
  Timer? _pollTimer;
  static const _uuid = Uuid();

  @override
  CodeDevicesState build() {
    ref.onDispose(() {
      _pollTimer?.cancel();
    });
    final loaded = _loadSavedDevices();
    _startHealthPolling();
    return loaded;
  }

  CodeDevicesState _loadSavedDevices() {
    try {
      final storage = ref.read(storageServiceProvider);
      final raw = storage.getSetting(AppConstants.codeDevicesKey);
      final devices = <BridgeDevice>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            devices.add(BridgeDevice.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
      final activeId =
          storage.getSetting(AppConstants.activeCodeDeviceIdKey) as String?;
      return CodeDevicesState(
        devices: devices,
        activeDeviceId:
            activeId ?? (devices.isNotEmpty ? devices.first.id : null),
      );
    } catch (_) {
      return const CodeDevicesState();
    }
  }

  void _startHealthPolling() {
    _pollTimer?.cancel();
    // Initial async probe once provider initializes.
    Future.microtask(refreshAll);
    _pollTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (state.devices.isNotEmpty) {
        unawaited(refreshAll());
      }
    });
  }

  Future<void> _persistDevices(
    List<BridgeDevice> devices,
    String? activeId,
  ) async {
    try {
      final storage = ref.read(storageServiceProvider);
      await storage.saveSetting(
        AppConstants.codeDevicesKey,
        [for (final d in devices) d.toJson()],
      );
      if (activeId != null) {
        await storage.saveSetting(AppConstants.activeCodeDeviceIdKey, activeId);
      } else {
        await storage.deleteSetting(AppConstants.activeCodeDeviceIdKey);
      }
    } catch (_) {}
  }

  Future<String?> tokenForDevice(String deviceId) {
    return ref.read(appSecretServiceProvider).readBridgeToken(deviceId);
  }

  void clearPairingNotice() {
    state = state.copyWith(clearPairingNotice: true);
  }

  Future<void> selectActiveDevice(String deviceId) async {
    state = state.copyWith(activeDeviceId: deviceId);
    await _persistDevices(state.devices, deviceId);
    await refreshDevice(deviceId);
  }

  /// Pairs or updates a device from either a `blorple://pair?...` deep link
  /// or manual entry, saving the token in platform encrypted secure storage
  /// and verifying live connectivity over `127.0.0.1`.
  Future<BridgeDevice> pairDevice({
    required String name,
    required ShellBackendType backend,
    required String host,
    required int port,
    required String token,
  }) async {
    final normalizedHost = LocalBridgeClient.normalizeHost(host);
    final client = ref.read(localBridgeClientProvider);
    final secrets = ref.read(appSecretServiceProvider);

    final health = await client.checkHealth(
      host: normalizedHost,
      port: port,
      token: token,
    );
    if (!health.ok) {
      throw const BridgeException('Bridge health check returned ok=false');
    }

    // Reuse existing device ID if matching host:port already configured.
    BridgeDevice? existing;
    for (final d in state.devices) {
      if (d.host == normalizedHost && d.port == port) {
        existing = d;
        break;
      }
    }
    final id = existing?.id ?? 'dev_${_uuid.v4().substring(0, 8)}';
    await secrets.writeBridgeToken(id, token);

    final updatedDevice = BridgeDevice(
      id: id,
      name: name.trim().isEmpty ? health.backend.label : name.trim(),
      backend: backend == ShellBackendType.custom ? health.backend : backend,
      host: normalizedHost,
      port: port,
      isConnected: true,
      os: health.os,
      arch: health.arch,
      workspaceRoot: health.workspaceRoot,
      wakeLockActive: health.wakeLockActive,
      activeSessions: health.activeSessions,
      activeJobs: health.activeJobs,
      latencyMs: health.latencyMs,
      lastSeenAt: DateTime.now().toUtc(),
    );

    final nextDevices = [
      for (final d in state.devices)
        if (d.id == id) updatedDevice else d,
      if (existing == null) updatedDevice,
    ];
    state = state.copyWith(
      devices: nextDevices,
      activeDeviceId: id,
      lastPairingNotice: 'Connected ${updatedDevice.name}',
    );
    await _persistDevices(nextDevices, id);
    await refreshDevice(id);
    return updatedDevice;
  }

  Future<BridgeDevice> handlePairingPayload(
    BridgePairingPayload payload,
  ) {
    return pairDevice(
      name: payload.name,
      backend: payload.backend,
      host: payload.host,
      port: payload.port,
      token: payload.token,
    );
  }

  Future<void> removeDevice(String deviceId) async {
    await ref.read(appSecretServiceProvider).deleteBridgeToken(deviceId);
    final nextDevices =
        state.devices.where((d) => d.id != deviceId).toList(growable: false);
    final nextActive = state.activeDeviceId == deviceId
        ? (nextDevices.isNotEmpty ? nextDevices.first.id : null)
        : state.activeDeviceId;
    final nextSessions = Map<String, List<TerminalSessionInfo>>.from(
      state.sessionsByDevice,
    )..remove(deviceId);
    final nextJobs =
        state.jobs.where((j) => j.deviceId != deviceId).toList(growable: false);
    state = state.copyWith(
      devices: nextDevices,
      activeDeviceId: nextActive,
      clearActiveDevice: nextActive == null,
      sessionsByDevice: nextSessions,
      jobs: nextJobs,
    );
    await _persistDevices(nextDevices, nextActive);
  }

  Future<void> refreshAll() async {
    if (state.devices.isEmpty) return;
    state = state.copyWith(isPolling: true);
    try {
      for (final device in List<BridgeDevice>.from(state.devices)) {
        await refreshDevice(device.id);
      }
    } finally {
      state = state.copyWith(isPolling: false);
    }
  }

  Future<void> refreshDevice(String deviceId) async {
    BridgeDevice? target;
    for (final d in state.devices) {
      if (d.id == deviceId) {
        target = d;
        break;
      }
    }
    if (target == null) return;

    final token = await tokenForDevice(deviceId);
    if (token == null || token.isEmpty) {
      _replaceDevice(
        target.copyWith(
          isConnected: false,
          lastError: 'Missing auth token. Re-pair device.',
        ),
      );
      return;
    }

    final client = ref.read(localBridgeClientProvider);
    try {
      final health = await client.checkHealth(
        host: target.host,
        port: target.port,
        token: token,
      );
      final updated = target.copyWith(
        isConnected: health.ok,
        os: health.os,
        arch: health.arch,
        workspaceRoot: health.workspaceRoot,
        wakeLockActive: health.wakeLockActive,
        activeSessions: health.activeSessions,
        activeJobs: health.activeJobs,
        latencyMs: health.latencyMs,
        lastSeenAt: DateTime.now().toUtc(),
        clearError: true,
      );
      _replaceDevice(updated);

      final sessions = await client.listSessions(device: updated, token: token);
      final jobs = await client.listJobs(device: updated, token: token);

      final nextSessionsMap = Map<String, List<TerminalSessionInfo>>.from(
        state.sessionsByDevice,
      )..[deviceId] = sessions;

      final otherJobs =
          state.jobs.where((j) => j.deviceId != deviceId).toList();
      final mergedJobs = [...jobs, ...otherJobs]
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

      state = state.copyWith(
        sessionsByDevice: nextSessionsMap,
        jobs: mergedJobs,
      );
    } catch (e) {
      _replaceDevice(
        target.copyWith(
          isConnected: false,
          lastError: e.toString(),
        ),
      );
    }
  }

  void _replaceDevice(BridgeDevice updated) {
    final next = [
      for (final d in state.devices)
        if (d.id == updated.id) updated else d,
    ];
    state = state.copyWith(devices: next);
  }

  Future<TerminalSessionInfo> createUserTerminal({
    required BridgeDevice device,
    String? label,
  }) async {
    final token = await tokenForDevice(device.id);
    if (token == null || token.isEmpty) {
      throw const BridgeException('Device token missing.');
    }
    final existing = state.sessionsFor(device.id);
    final userCount = existing.where((s) => !s.isAgent).length + 1;
    final info = await ref.read(localBridgeClientProvider).createSession(
          device: device,
          token: token,
          label: label ?? 'Terminal #$userCount',
          ownerType: 'user',
        );
    await refreshDevice(device.id);
    return info;
  }

  Future<void> closeTerminal({
    required BridgeDevice device,
    required String sessionId,
  }) async {
    final token = await tokenForDevice(device.id);
    if (token == null || token.isEmpty) return;
    await ref.read(localBridgeClientProvider).deleteSession(
          device: device,
          token: token,
          sessionId: sessionId,
        );
    await refreshDevice(device.id);
  }

  Future<void> stopJob(BridgeJobInfo job) async {
    BridgeDevice? device;
    for (final d in state.devices) {
      if (d.id == job.deviceId) {
        device = d;
        break;
      }
    }
    if (device == null) return;
    final token = await tokenForDevice(device.id);
    if (token == null || token.isEmpty) return;
    await ref.read(localBridgeClientProvider).stopJob(
          device: device,
          token: token,
          jobId: job.id,
        );
    await refreshDevice(device.id);
  }

  Future<String> fetchJobLogs(BridgeJobInfo job) async {
    BridgeDevice? device;
    for (final d in state.devices) {
      if (d.id == job.deviceId) {
        device = d;
        break;
      }
    }
    if (device == null) return '';
    final token = await tokenForDevice(device.id);
    if (token == null || token.isEmpty) return '';
    return ref.read(localBridgeClientProvider).getJobLogs(
          device: device,
          token: token,
          jobId: job.id,
        );
  }
}

final codeDevicesProvider =
    NotifierProvider<CodeDevicesNotifier, CodeDevicesState>(
  CodeDevicesNotifier.new,
);

/// Listens for incoming `blorple://pair?...` deep links on Android, completes
/// encrypted token storage + health verification, and navigates to `/code`.
final bridgePairingCoordinatorProvider = Provider<void>((ref) {
  final channel = ref.watch(bridgePairingChannelProvider);

  Future<void> process(BridgePairingPayload payload) async {
    await waitForStartup(ref.read(routerProvider));
    final replacing = ref
        .read(codeDevicesProvider)
        .devices
        .any((d) => d.host == payload.host && d.port == payload.port);
    if (!await confirmBridgePairing(payload, replacing: replacing)) return;
    try {
      await ref
          .read(codeDevicesProvider.notifier)
          .handlePairingPayload(payload);
      ref.read(routerProvider).go('/code');
    } catch (_) {
      // Navigate to /code so user can inspect status or retry manually.
      ref.read(routerProvider).go('/code');
    }
  }

  unawaited(
    channel.takeInitialPairing().then((initial) {
      if (initial != null) unawaited(process(initial));
    }),
  );

  final sub = channel.pairings.listen((payload) {
    unawaited(process(payload));
  });
  ref.onDispose(sub.cancel);
});

class CodeSessionsState {
  final List<CodeSession> sessions;
  final String? activeSessionId;
  final bool isGenerating;
  final bool isModelLoading;
  final String streamingContent;
  final String streamingThinkingContent;
  final List<ToolCallRecord> activeToolCalls;
  final String? error;

  const CodeSessionsState({
    this.sessions = const [],
    this.activeSessionId,
    this.isGenerating = false,
    this.isModelLoading = false,
    this.streamingContent = '',
    this.streamingThinkingContent = '',
    this.activeToolCalls = const [],
    this.error,
  });

  CodeSession? get activeSession {
    if (activeSessionId == null) return null;
    for (final s in sessions) {
      if (s.id == activeSessionId) return s;
    }
    return null;
  }

  CodeSessionsState copyWith({
    List<CodeSession>? sessions,
    String? activeSessionId,
    bool? isGenerating,
    bool? isModelLoading,
    String? streamingContent,
    String? streamingThinkingContent,
    List<ToolCallRecord>? activeToolCalls,
    String? error,
    bool clearError = false,
  }) {
    return CodeSessionsState(
      sessions: sessions ?? this.sessions,
      activeSessionId: activeSessionId ?? this.activeSessionId,
      isGenerating: isGenerating ?? this.isGenerating,
      isModelLoading: isModelLoading ?? this.isModelLoading,
      streamingContent: streamingContent ?? this.streamingContent,
      streamingThinkingContent:
          streamingThinkingContent ?? this.streamingThinkingContent,
      activeToolCalls: activeToolCalls ?? this.activeToolCalls,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CodeSessionsNotifier extends Notifier<CodeSessionsState> {
  static const _uuid = Uuid();
  static const _safetyGuard = CommandSafetyGuard();
  GenerationCancellationToken? _activeCancellation;
  final Map<String, ({Completer<bool> completer, ParsedToolCall call})>
      _pendingConfirmations = {};

  @override
  CodeSessionsState build() {
    return _loadSavedSessions();
  }

  CodeSessionsState _loadSavedSessions() {
    try {
      final storage = ref.read(storageServiceProvider);
      final raw = storage.getSetting(AppConstants.codeSessionsKey);
      final sessions = <CodeSession>[];
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            sessions.add(CodeSession.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
      sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return CodeSessionsState(sessions: sessions);
    } catch (_) {
      return const CodeSessionsState();
    }
  }

  Future<void> _persist(List<CodeSession> sessions) async {
    try {
      final storage = ref.read(storageServiceProvider);
      await storage.saveSetting(
        AppConstants.codeSessionsKey,
        [for (final s in sessions) s.toJson()],
      );
    } catch (_) {}
  }

  CodeSession createNewSession({String? deviceId, String? model}) {
    final now = DateTime.now().toUtc();
    final id = _uuid.v4().substring(0, 12);
    final selectedDeviceId =
        deviceId ?? ref.read(codeDevicesProvider).activeDevice?.id;
    final selectedModel = model ?? ref.read(chatProvider).selectedModel;
    final savedModeRaw = ref
        .read(storageServiceProvider)
        .getSetting(AppConstants.defaultCodePermissionModeKey) as String?;
    final session = CodeSession(
      id: id,
      title: 'New session',
      deviceId: selectedDeviceId,
      terminalSessionId: 'agent_$id',
      model: selectedModel,
      permissionMode: CodePermissionMode.fromName(savedModeRaw),
      createdAt: now,
      updatedAt: now,
    );
    final next = [session, ...state.sessions];
    state = state.copyWith(
      sessions: next,
      activeSessionId: session.id,
      clearError: true,
    );
    unawaited(_persist(next));
    return session;
  }

  void openSession(String sessionId) {
    state = state.copyWith(activeSessionId: sessionId, clearError: true);
  }

  Future<void> renameSession(String sessionId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    final next = [
      for (final s in state.sessions)
        if (s.id == sessionId)
          s.copyWith(title: trimmed, updatedAt: DateTime.now().toUtc())
        else
          s,
    ];
    state = state.copyWith(sessions: next);
    await _persist(next);
  }

  Future<void> deleteSession(String sessionId) async {
    final next =
        state.sessions.where((s) => s.id != sessionId).toList(growable: false);
    state = state.copyWith(
      sessions: next,
      activeSessionId:
          state.activeSessionId == sessionId ? null : state.activeSessionId,
    );
    await _persist(next);
  }

  Future<void> setSessionDevice(String sessionId, String deviceId) async {
    final next = [
      for (final s in state.sessions)
        if (s.id == sessionId)
          s.copyWith(deviceId: deviceId, updatedAt: DateTime.now().toUtc())
        else
          s,
    ];
    state = state.copyWith(sessions: next);
    await _persist(next);
  }

  Future<void> setSessionModel(String sessionId, String modelId) async {
    final next = [
      for (final s in state.sessions)
        if (s.id == sessionId)
          s.copyWith(model: modelId, updatedAt: DateTime.now().toUtc())
        else
          s,
    ];
    state = state.copyWith(sessions: next);
    await _persist(next);
  }

  Future<void> setPermissionMode(
    String sessionId,
    CodePermissionMode mode,
  ) async {
    final next = [
      for (final s in state.sessions)
        if (s.id == sessionId)
          s.copyWith(permissionMode: mode, updatedAt: DateTime.now().toUtc())
        else
          s,
    ];
    state = state.copyWith(sessions: next);
    await _persist(next);
    // Persist default mode (never persist dangerous bypassAll across new sessions).
    if (mode != CodePermissionMode.bypassAll) {
      await ref.read(storageServiceProvider).saveSetting(
            AppConstants.defaultCodePermissionModeKey,
            mode.name,
          );
    }
  }

  void appendTerminalOutputToSession(
    String sessionId, {
    required String command,
    required String output,
  }) {
    final target = state.sessions.where((s) => s.id == sessionId).firstOrNull;
    if (target == null) return;
    final snippet = output.length > 4000
        ? '${output.substring(0, 4000)}\n... [truncated]'
        : output;
    final msg = ChatMessage(
      role: 'user',
      content: 'Shared terminal output for `$command`:\n```\n$snippet\n```',
      timestamp: DateTime.now(),
    );
    _updateSession(
      target.copyWith(
        messages: [...target.messages, msg],
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  void resolveToolConfirmation(
    String callId,
    bool approved, {
    Map<String, dynamic>? editedArgs,
  }) {
    final pending = _pendingConfirmations.remove(callId);
    if (pending == null || pending.completer.isCompleted) return;
    if (approved && editedArgs != null) {
      pending.call.arguments
        ..clear()
        ..addAll(editedArgs);
    }
    final updated = [
      for (final r in state.activeToolCalls)
        if (r.id == callId)
          r.copyWith(
            arguments: editedArgs ?? r.arguments,
            status:
                approved ? ToolCallStatus.running : ToolCallStatus.cancelled,
            humanSummary: ToolCallRecord.buildHumanSummary(
              r.toolName,
              editedArgs ?? r.arguments,
              status:
                  approved ? ToolCallStatus.running : ToolCallStatus.cancelled,
            ),
          )
        else
          r,
    ];
    state = state.copyWith(activeToolCalls: updated);
    pending.completer.complete(approved);
  }

  void stopGeneration() {
    _activeCancellation?.cancel();
    for (final entry in _pendingConfirmations.values) {
      if (!entry.completer.isCompleted) {
        entry.completer.complete(false);
      }
    }
    _pendingConfirmations.clear();
  }

  Future<void> editMessage(
    String sessionId,
    ChatMessage target,
    String newContent,
  ) async {
    final trimmed = newContent.trim();
    if (trimmed.isEmpty || state.isGenerating) return;
    final session = state.sessions.where((s) => s.id == sessionId).firstOrNull;
    if (session == null) return;
    final idx = session.messages.indexOf(target);
    if (idx < 0) return;

    final prefix = session.messages.sublist(0, idx);
    final edited = ChatMessage(
      role: 'user',
      content: trimmed,
      timestamp: DateTime.now(),
      images: target.images,
      attachments: target.attachments,
      isEdited: true,
    );
    _updateSession(
      session.copyWith(
        messages: prefix,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await sendMessage(
      sessionId,
      edited.content,
      images: edited.images,
      isEdited: true,
    );
  }

  Future<void> sendMessage(
    String sessionId,
    String text, {
    List<String>? images,
    bool isEdited = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isGenerating) return;

    final session = state.sessions.where((s) => s.id == sessionId).firstOrNull;
    if (session == null) return;

    final devicesState = ref.read(codeDevicesProvider);
    BridgeDevice? device;
    if (session.deviceId != null) {
      device = devicesState.devices
          .where((d) => d.id == session.deviceId)
          .firstOrNull;
    }
    device ??= devicesState.activeDevice;

    final userMsg = ChatMessage(
      role: 'user',
      content: trimmed,
      timestamp: DateTime.now(),
      images: images,
      isEdited: isEdited,
    );
    final newTitle = session.messages.isEmpty
        ? (trimmed.length > 48 ? '${trimmed.substring(0, 48)}…' : trimmed)
        : session.title;
    final updatedSession = session.copyWith(
      title: newTitle,
      deviceId: device?.id,
      messages: [...session.messages, userMsg],
      status: 'running',
      updatedAt: DateTime.now().toUtc(),
    );
    _updateSession(updatedSession);

    final chatState = ref.read(chatProvider);
    final localState = ref.read(modelManagerProvider);
    var modelId = updatedSession.model.isNotEmpty
        ? updatedSession.model
        : chatState.selectedModel;
    final isLocalModel = localState.models.containsKey(modelId) &&
        localState.models[modelId]?.status == DownloadStatus.downloaded;
    if (modelId.trim().isEmpty) {
      final firstDownloaded = localState.models.entries
          .where((e) => e.value.status == DownloadStatus.downloaded)
          .map((e) => e.key)
          .firstOrNull;
      if (firstDownloaded != null) {
        modelId = firstDownloaded;
      }
    }
    final resolvedIsLocal = isLocalModel ||
        (localState.models.containsKey(modelId) &&
            localState.models[modelId]?.status == DownloadStatus.downloaded);

    String? bridgeToken;
    if (device != null) {
      bridgeToken = await ref
          .read(codeDevicesProvider.notifier)
          .tokenForDevice(device.id);
    }

    final capturedArtifacts = <BridgeArtifact>[];
    if (device != null && bridgeToken != null && bridgeToken.isNotEmpty) {
      ref.read(activeCodeExecutionContextProvider.notifier).setContext(
            CodeBridgeExecutionContext(
              device: device,
              token: bridgeToken,
              codeSessionId: updatedSession.id,
              terminalSessionId: updatedSession.terminalSessionId,
              permissionMode: updatedSession.permissionMode,
              onArtifact: (artifact) {
                capturedArtifacts.add(artifact);
                final cur =
                    state.sessions.where((s) => s.id == sessionId).firstOrNull;
                if (cur != null) {
                  _updateSession(
                    cur.copyWith(artifacts: [...cur.artifacts, artifact]),
                  );
                }
              },
              onJobsChanged: () => ref
                  .read(codeDevicesProvider.notifier)
                  .refreshDevice(device!.id),
            ),
          );
    } else {
      ref.read(activeCodeExecutionContextProvider.notifier).setContext(null);
    }

    final llama = ref.read(inferenceServiceFactoryProvider).llamaCpp();
    final alreadyLoaded = llama.hasLoadedModel &&
        llama.loadedModelId?.toLowerCase() == modelId.toLowerCase();
    if (alreadyLoaded) {
      ref.read(modelManagerProvider.notifier).markModelLoaded(modelId);
    }

    _activeCancellation = GenerationCancellationToken();
    state = state.copyWith(
      isGenerating: true,
      isModelLoading: resolvedIsLocal && !alreadyLoaded,
      streamingContent: '',
      streamingThinkingContent: '',
      activeToolCalls: const [],
      clearError: true,
    );

    final startTime = DateTime.now();

    try {
      final hasBridge =
          device != null && bridgeToken != null && bridgeToken.isNotEmpty;
      final runtimePrompt = hasBridge
          ? buildCodeRuntimeContext(
              device: device,
              terminalSessionId: updatedSession.terminalSessionId,
              permissionMode: updatedSession.permissionMode,
            )
          : 'No local shell device is currently connected. Ask the user to connect Termux or Android Linux Terminal from the device pill below before running shell commands.';

      final reqMessages = [
        for (final m in updatedSession.messages)
          ChatRequestMessage(
            role: m.role,
            content: m.content,
            images: m.images,
          ),
      ];

      final request = ChatRequest(
        modelId: modelId,
        messages: reqMessages,
        systemPrompt:
            'You are Blorple Code, a concise local software engineering agent connected to the user\'s device shell. '
            'When asked to install packages, run commands, inspect files, or write code, directly invoke shell_exec or workspace_write rather than only suggesting commands. '
            'Keep reasoning brief so you act and report actual tool outputs clearly.',
        temperature: chatState.temperature,
        topP: chatState.topP,
        topK: chatState.topK,
        maxTokens: codeReplyMaxTokens,
        enableThinking: true,
        thinkingBudgetTokens: chatThinkingBudgetTokens,
      );

      final pipeline = ref.read(generationPipelineProvider);
      final buffer = StringBuffer();

      final stream = pipeline.stream(
        request,
        options: GenerationOptions(
          enableMemory: false,
          enableTools: hasBridge,
          allowedTools: hasBridge ? codeBridgeToolNames : const <String>{},
          maxToolRounds: 8,
          contextLength: resolvedIsLocal ? chatState.activeContextLength : null,
          conversationId: 'code_${updatedSession.id}',
          runtimeContext: runtimePrompt,
          cancellationToken: _activeCancellation,
          toolPolicyResolver: (tool) {
            if (!codeBridgeToolNames.contains(tool.name)) {
              return ToolExecutionPolicy.disabled;
            }
            // In Plan mode, disable workspace_write directly so schema & policy stay consistent.
            if (updatedSession.permissionMode == CodePermissionMode.plan &&
                tool.name == 'workspace_write') {
              return ToolExecutionPolicy.disabled;
            }
            // Ask confirmTool to make the exact argument-aware safety decision!
            return ToolExecutionPolicy.askBeforeRunning;
          },
          confirmTool: (tool, call) async {
            final curSession =
                state.sessions.where((s) => s.id == sessionId).firstOrNull ??
                    updatedSession;
            final assessment = _safetyGuard.evaluateTool(
              toolName: call.name,
              arguments: call.arguments,
              mode: curSession.permissionMode,
            );
            if (assessment.decision == PermissionDecision.autoAllow) {
              return true;
            }
            if (assessment.decision == PermissionDecision.blockInPlanMode) {
              return false;
            }

            // Show inline Approve / Edit / Deny card in the Code stream!
            final updatedCalls = [
              for (final r in state.activeToolCalls)
                if (r.id == call.id)
                  r.copyWith(
                    status: ToolCallStatus.awaitingConfirmation,
                    humanSummary: ToolCallRecord.buildHumanSummary(
                      call.name,
                      call.arguments,
                      status: ToolCallStatus.awaitingConfirmation,
                    ),
                    error: assessment.riskClass ==
                                CommandRiskClass.catastrophicDestructive ||
                            assessment.riskClass ==
                                CommandRiskClass.sensitiveTermuxApi
                        ? assessment.reason
                        : null,
                  )
                else
                  r,
            ];
            state = state.copyWith(activeToolCalls: updatedCalls);

            final completer = Completer<bool>();
            _pendingConfirmations[call.id] = (completer: completer, call: call);
            try {
              return await completer.future;
            } finally {
              _pendingConfirmations.remove(call.id);
            }
          },
          onToolEvent: (event) async {
            if (event.type == GenerationToolEventType.call) {
              final record = ToolCallRecord(
                id: event.call.id,
                toolName: event.call.name,
                humanSummary: ToolCallRecord.buildHumanSummary(
                  event.call.name,
                  event.call.arguments,
                  status: ToolCallStatus.running,
                ),
                status: ToolCallStatus.running,
                arguments: Map<String, dynamic>.from(event.call.arguments),
              );
              state = state.copyWith(
                activeToolCalls: [...state.activeToolCalls, record],
              );
            } else {
              final res = event.result;
              final ok = res?.success == true;
              final status = ok
                  ? ToolCallStatus.success
                  : (res?.blockedByPolicy == true
                      ? ToolCallStatus.blocked
                      : (res?.error?.contains('not confirmed') == true
                          ? ToolCallStatus.cancelled
                          : ToolCallStatus.failed));
              final updatedCalls = [
                for (final r in state.activeToolCalls)
                  if (r.id == event.call.id)
                    r.copyWith(
                      status: status,
                      arguments: Map<String, dynamic>.from(
                        event.result?.call.arguments ?? event.call.arguments,
                      ),
                      humanSummary: ToolCallRecord.buildHumanSummary(
                        event.call.name,
                        event.result?.call.arguments ?? event.call.arguments,
                        status: status,
                      ),
                      rawOutput: res?.output,
                      outputSummary: res?.output,
                      error: res?.error,
                      durationMs: res?.durationMs,
                    )
                  else
                    r,
              ];
              state = state.copyWith(activeToolCalls: updatedCalls);
            }
          },
        ),
      );

      var sawFirstToken = false;
      await for (final chunk in stream) {
        if (!sawFirstToken) {
          sawFirstToken = true;
          if (resolvedIsLocal) {
            ref.read(modelManagerProvider.notifier).markModelLoaded(modelId);
          }
          if (state.isModelLoading) {
            state = state.copyWith(isModelLoading: false);
          }
        }
        buffer.write(chunk.text);
        final parsed = parseThinking(buffer.toString());
        state = state.copyWith(
          streamingContent: parsed.mainContent,
          streamingThinkingContent: parsed.thinking,
        );
      }

      final parsed = parseThinking(buffer.toString());
      final elapsedMs = DateTime.now().difference(startTime).inMilliseconds;
      final wordCount = parsed.mainContent
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .length;
      final approxTokens = (wordCount * 1.3).ceil();
      final tps = elapsedMs > 0 && approxTokens > 0
          ? approxTokens / (elapsedMs / 1000.0)
          : null;
      final assistantMsg = ChatMessage(
        role: 'assistant',
        content: parsed.mainContent.isNotEmpty
            ? parsed.mainContent
            : (state.activeToolCalls.isNotEmpty
                ? 'Done.'
                : (parsed.thinking.isNotEmpty ? '' : 'No response generated.')),
        timestamp: DateTime.now(),
        thinkingContent: parsed.thinking.isNotEmpty ? parsed.thinking : null,
        toolCalls: state.activeToolCalls.isNotEmpty
            ? [for (final r in state.activeToolCalls) r.encode()]
            : null,
        tokensPerSecond: tps,
      );

      final latest =
          state.sessions.where((s) => s.id == sessionId).firstOrNull ??
              updatedSession;
      _updateSession(
        latest.copyWith(
          messages: [...latest.messages, assistantMsg],
          status: 'idle',
          updatedAt: DateTime.now().toUtc(),
        ),
      );
    } on GenerationCancelledError {
      final latest =
          state.sessions.where((s) => s.id == sessionId).firstOrNull ??
              updatedSession;
      _updateSession(
        latest.copyWith(status: 'stopped', updatedAt: DateTime.now().toUtc()),
      );
    } catch (e) {
      final latest =
          state.sessions.where((s) => s.id == sessionId).firstOrNull ??
              updatedSession;
      final errMsg = ChatMessage(
        role: 'assistant',
        content: e is InferenceException ? e.message : 'Error: $e',
        timestamp: DateTime.now(),
        toolCalls: state.activeToolCalls.isNotEmpty
            ? [for (final r in _settledToolCalls()) r.encode()]
            : null,
      );
      _updateSession(
        latest.copyWith(
          messages: [...latest.messages, errMsg],
          status: 'stopped',
          updatedAt: DateTime.now().toUtc(),
        ),
      );
      state = state.copyWith(error: e.toString());
    } finally {
      ref.read(activeCodeExecutionContextProvider.notifier).setContext(null);
      _activeCancellation = null;
      state = state.copyWith(
        isGenerating: false,
        isModelLoading: false,
        streamingContent: '',
        streamingThinkingContent: '',
        activeToolCalls: const [],
      );
    }
  }

  /// Tool cards that never got a result (the turn failed or stopped) are
  /// saved as failed, so a run the user approved is not shown as still
  /// running or as declined.
  List<ToolCallRecord> _settledToolCalls() => [
        for (final r in state.activeToolCalls)
          if (r.status == ToolCallStatus.running ||
              r.status == ToolCallStatus.awaitingConfirmation)
            r.copyWith(
              status: ToolCallStatus.failed,
              error: r.error ?? 'The reply stopped before this step finished.',
              humanSummary: ToolCallRecord.buildHumanSummary(
                r.toolName,
                r.arguments,
                status: ToolCallStatus.failed,
              ),
            )
          else
            r,
      ];

  void _updateSession(CodeSession updated) {
    final next = [
      for (final s in state.sessions)
        if (s.id == updated.id) updated else s,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = state.copyWith(sessions: next);
    unawaited(_persist(next));
  }
}

final codeSessionsProvider =
    NotifierProvider<CodeSessionsNotifier, CodeSessionsState>(
  CodeSessionsNotifier.new,
);
