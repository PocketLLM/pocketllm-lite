import 'dart:convert';
import 'dart:typed_data';

import '../../chat/domain/models/chat_message.dart';

enum ShellBackendType {
  termux,
  avfLinux,
  custom;

  String get label => switch (this) {
        ShellBackendType.termux => 'Termux',
        ShellBackendType.avfLinux => 'Android Linux (AVF)',
        ShellBackendType.custom => 'Custom Bridge',
      };

  String get shortLabel => switch (this) {
        ShellBackendType.termux => 'Termux',
        ShellBackendType.avfLinux => 'AVF Linux',
        ShellBackendType.custom => 'Custom',
      };

  String get wireValue => switch (this) {
        ShellBackendType.termux => 'termux',
        ShellBackendType.avfLinux => 'avf_linux',
        ShellBackendType.custom => 'custom',
      };

  static ShellBackendType fromWire(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'termux':
        return ShellBackendType.termux;
      case 'avf_linux':
      case 'avf':
      case 'debian':
      case 'linux':
        return ShellBackendType.avfLinux;
      default:
        return ShellBackendType.custom;
    }
  }
}

enum CodePermissionMode {
  manual,
  acceptEdits,
  plan,
  build,
  bypassAll;

  String get title => switch (this) {
        CodePermissionMode.manual => 'Manual',
        CodePermissionMode.acceptEdits => 'Accept edits',
        CodePermissionMode.plan => 'Plan',
        CodePermissionMode.build => 'Build',
        CodePermissionMode.bypassAll => 'Bypass all',
      };

  String get description => switch (this) {
        CodePermissionMode.manual => 'Always ask before running or editing',
        CodePermissionMode.acceptEdits =>
          'Auto-accept file edits; ask for shell',
        CodePermissionMode.plan => 'Read-only inspection and planning',
        CodePermissionMode.build => 'Auto-run workspace builds and edits',
        CodePermissionMode.bypassAll =>
          'Skip confirmations (destructive blocks held)',
      };

  bool get isDangerous => this == CodePermissionMode.bypassAll;

  static CodePermissionMode fromName(String? raw) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return CodePermissionMode.manual;
  }
}

class BridgeDevice {
  final String id;
  final String name;
  final ShellBackendType backend;
  final String host;
  final int port;
  final bool isConnected;
  final String? os;
  final String? arch;
  final String? workspaceRoot;
  final bool wakeLockActive;
  final int activeSessions;
  final int activeJobs;
  final int? latencyMs;
  final DateTime? lastSeenAt;
  final String? lastError;

  const BridgeDevice({
    required this.id,
    required this.name,
    required this.backend,
    this.host = '127.0.0.1',
    this.port = 8765,
    this.isConnected = false,
    this.os,
    this.arch,
    this.workspaceRoot,
    this.wakeLockActive = false,
    this.activeSessions = 0,
    this.activeJobs = 0,
    this.latencyMs,
    this.lastSeenAt,
    this.lastError,
  });

  String get endpointLabel => '$host:$port';

  Uri get baseUri => Uri(scheme: 'http', host: host, port: port);

  BridgeDevice copyWith({
    String? name,
    ShellBackendType? backend,
    String? host,
    int? port,
    bool? isConnected,
    String? os,
    String? arch,
    String? workspaceRoot,
    bool? wakeLockActive,
    int? activeSessions,
    int? activeJobs,
    int? latencyMs,
    DateTime? lastSeenAt,
    String? lastError,
    bool clearError = false,
  }) {
    return BridgeDevice(
      id: id,
      name: name ?? this.name,
      backend: backend ?? this.backend,
      host: host ?? this.host,
      port: port ?? this.port,
      isConnected: isConnected ?? this.isConnected,
      os: os ?? this.os,
      arch: arch ?? this.arch,
      workspaceRoot: workspaceRoot ?? this.workspaceRoot,
      wakeLockActive: wakeLockActive ?? this.wakeLockActive,
      activeSessions: activeSessions ?? this.activeSessions,
      activeJobs: activeJobs ?? this.activeJobs,
      latencyMs: latencyMs ?? this.latencyMs,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'backend': backend.wireValue,
        'host': host,
        'port': port,
        if (os != null) 'os': os,
        if (arch != null) 'arch': arch,
        if (workspaceRoot != null) 'workspaceRoot': workspaceRoot,
        'wakeLockActive': wakeLockActive,
        if (lastSeenAt != null)
          'lastSeenAt': lastSeenAt!.toUtc().toIso8601String(),
      };

  factory BridgeDevice.fromJson(Map<String, dynamic> json) {
    final rawHost = (json['host'] as String? ?? '127.0.0.1').trim();
    // Always normalize localhost -> 127.0.0.1 to avoid Android VPN/Private DNS issues.
    final safeHost =
        rawHost.toLowerCase() == 'localhost' ? '127.0.0.1' : rawHost;
    return BridgeDevice(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Local Shell',
      backend: ShellBackendType.fromWire(json['backend'] as String?),
      host: safeHost.isEmpty ? '127.0.0.1' : safeHost,
      port: (json['port'] as num?)?.toInt() ?? 8765,
      os: json['os'] as String?,
      arch: json['arch'] as String?,
      workspaceRoot: json['workspaceRoot'] as String?,
      wakeLockActive: json['wakeLockActive'] as bool? ?? false,
      lastSeenAt: json['lastSeenAt'] is String
          ? DateTime.tryParse(json['lastSeenAt'] as String)
          : null,
    );
  }
}

class TerminalSessionInfo {
  final String id;
  final String label;
  final String ownerType; // 'user' | 'agent'
  final String ownerId;
  final String cwd;
  final String status; // 'running' | 'exited'
  final int? exitCode;
  final int cols;
  final int rows;
  final DateTime createdAt;

  const TerminalSessionInfo({
    required this.id,
    required this.label,
    required this.ownerType,
    required this.ownerId,
    required this.cwd,
    required this.status,
    this.exitCode,
    this.cols = 80,
    this.rows = 24,
    required this.createdAt,
  });

  bool get isAgent => ownerType == 'agent';
  bool get isRunning => status == 'running';

  factory TerminalSessionInfo.fromJson(Map<String, dynamic> json) {
    return TerminalSessionInfo(
      id: json['id'] as String,
      label: json['label'] as String? ?? 'Terminal',
      ownerType: json['ownerType'] as String? ?? 'user',
      ownerId: json['ownerId'] as String? ?? '',
      cwd: json['cwd'] as String? ?? '',
      status: json['status'] as String? ?? 'running',
      exitCode: (json['exitCode'] as num?)?.toInt(),
      cols: (json['cols'] as num?)?.toInt() ?? 80,
      rows: (json['rows'] as num?)?.toInt() ?? 24,
      createdAt: json['createdAt'] is String
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

class BridgeJobInfo {
  final String id;
  final String deviceId;
  final String deviceName;
  final ShellBackendType backend;
  final String title;
  final String command;
  final String sessionId;
  final String ownerType;
  final String ownerId;
  final String cwd;
  final String status; // 'running' | 'completed' | 'failed' | 'stopped'
  final int? exitCode;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int durationMs;

  const BridgeJobInfo({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.backend,
    required this.title,
    required this.command,
    required this.sessionId,
    required this.ownerType,
    required this.ownerId,
    required this.cwd,
    required this.status,
    this.exitCode,
    required this.startedAt,
    this.finishedAt,
    required this.durationMs,
  });

  bool get isRunning => status == 'running';

  String get elapsedLabel {
    final totalSec = (isRunning
            ? DateTime.now().toUtc().difference(startedAt.toUtc()).inSeconds
            : (durationMs / 1000).round())
        .clamp(0, 86400 * 7);
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    return mins > 0 ? '${mins}m ${secs}s' : '${secs}s';
  }

  factory BridgeJobInfo.fromJson(
    Map<String, dynamic> json, {
    required BridgeDevice device,
  }) {
    return BridgeJobInfo(
      id: json['id'] as String,
      deviceId: device.id,
      deviceName: device.name,
      backend: device.backend,
      title: json['title'] as String? ?? 'Shell command',
      command: json['command'] as String? ?? '',
      sessionId: json['sessionId'] as String? ?? '',
      ownerType: json['ownerType'] as String? ?? 'agent',
      ownerId: json['ownerId'] as String? ?? '',
      cwd: json['cwd'] as String? ?? '',
      status: json['status'] as String? ?? 'completed',
      exitCode: (json['exitCode'] as num?)?.toInt(),
      startedAt: json['startedAt'] is String
          ? (DateTime.tryParse(json['startedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      finishedAt: json['finishedAt'] is String
          ? DateTime.tryParse(json['finishedAt'] as String)
          : null,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class BridgeArtifact {
  final String name;
  final String path;
  final String mimeType;
  final int size;
  final String base64Data;

  const BridgeArtifact({
    required this.name,
    required this.path,
    required this.mimeType,
    required this.size,
    required this.base64Data,
  });

  Uint8List get bytes => base64Decode(base64Data);

  bool get isImage => mimeType.startsWith('image/');

  bool get isTextLike =>
      mimeType.startsWith('text/') ||
      mimeType.contains('json') ||
      mimeType.contains('xml') ||
      name.endsWith('.md') ||
      name.endsWith('.csv') ||
      name.endsWith('.py') ||
      name.endsWith('.dart') ||
      name.endsWith('.js') ||
      name.endsWith('.ts') ||
      name.endsWith('.sh');

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'path': path,
        'mimeType': mimeType,
        'size': size,
        'base64': base64Data,
      };

  factory BridgeArtifact.fromJson(Map<String, dynamic> json) {
    return BridgeArtifact(
      name: json['name'] as String? ?? 'artifact',
      path: json['path'] as String? ?? '',
      mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
      size: (json['size'] as num?)?.toInt() ?? 0,
      base64Data: json['base64'] as String? ?? '',
    );
  }
}

class CodeSession {
  final String id;
  final String title;
  final String? deviceId;
  final String terminalSessionId;
  final String model;
  final CodePermissionMode permissionMode;
  final List<ChatMessage> messages;
  final List<BridgeArtifact> artifacts;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String status; // 'idle' | 'running' | 'stopped'

  const CodeSession({
    required this.id,
    required this.title,
    this.deviceId,
    required this.terminalSessionId,
    required this.model,
    this.permissionMode = CodePermissionMode.manual,
    this.messages = const [],
    this.artifacts = const [],
    required this.createdAt,
    required this.updatedAt,
    this.status = 'idle',
  });

  CodeSession copyWith({
    String? title,
    String? deviceId,
    String? terminalSessionId,
    String? model,
    CodePermissionMode? permissionMode,
    List<ChatMessage>? messages,
    List<BridgeArtifact>? artifacts,
    DateTime? updatedAt,
    String? status,
  }) {
    return CodeSession(
      id: id,
      title: title ?? this.title,
      deviceId: deviceId ?? this.deviceId,
      terminalSessionId: terminalSessionId ?? this.terminalSessionId,
      model: model ?? this.model,
      permissionMode: permissionMode ?? this.permissionMode,
      messages: messages ?? this.messages,
      artifacts: artifacts ?? this.artifacts,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        if (deviceId != null) 'deviceId': deviceId,
        'terminalSessionId': terminalSessionId,
        'model': model,
        'permissionMode': permissionMode.name,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'status': status,
        'messages': [
          for (final m in messages)
            {
              'role': m.role,
              'content': m.content,
              'timestamp': m.timestamp.toUtc().toIso8601String(),
              if (m.thinkingContent != null)
                'thinkingContent': m.thinkingContent,
              if (m.toolCalls != null) 'toolCalls': m.toolCalls,
              if (m.images != null) 'images': m.images,
            },
        ],
        'artifacts': [for (final a in artifacts) a.toJson()],
      };

  factory CodeSession.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] as List? ?? const [];
    final msgs = <ChatMessage>[];
    for (final raw in rawMsgs) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final encodedCalls = (map['toolCalls'] as List?)
          ?.whereType<String>()
          .toList(growable: false);
      msgs.add(
        ChatMessage(
          role: map['role'] as String? ?? 'user',
          content: map['content'] as String? ?? '',
          timestamp: map['timestamp'] is String
              ? (DateTime.tryParse(map['timestamp'] as String) ??
                  DateTime.now())
              : DateTime.now(),
          thinkingContent: map['thinkingContent'] as String?,
          images: (map['images'] as List?)?.whereType<String>().toList(),
          toolCalls: encodedCalls,
        ),
      );
    }
    final rawArts = json['artifacts'] as List? ?? const [];
    final arts = <BridgeArtifact>[
      for (final raw in rawArts)
        if (raw is Map) BridgeArtifact.fromJson(Map<String, dynamic>.from(raw)),
    ];
    return CodeSession(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'New session',
      deviceId: json['deviceId'] as String?,
      terminalSessionId:
          json['terminalSessionId'] as String? ?? 'agent_${json['id']}',
      model: json['model'] as String? ?? '',
      permissionMode:
          CodePermissionMode.fromName(json['permissionMode'] as String?),
      messages: msgs,
      artifacts: arts,
      createdAt: json['createdAt'] is String
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      updatedAt: json['updatedAt'] is String
          ? (DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      status: json['status'] as String? ?? 'idle',
    );
  }
}
