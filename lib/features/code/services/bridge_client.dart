import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/code_models.dart';

class BridgeException implements Exception {
  final int? statusCode;
  final String message;

  const BridgeException(this.message, {this.statusCode});

  @override
  String toString() => statusCode != null
      ? 'Bridge ($statusCode): $message'
      : 'Bridge: $message';
}

class BridgeHealth {
  final bool ok;
  final String version;
  final ShellBackendType backend;
  final String os;
  final String arch;
  final String hostname;
  final String workspaceRoot;
  final bool wakeLockActive;
  final bool allowBroad;
  final int activeSessions;
  final int activeJobs;
  final int latencyMs;

  const BridgeHealth({
    required this.ok,
    required this.version,
    required this.backend,
    required this.os,
    required this.arch,
    required this.hostname,
    required this.workspaceRoot,
    required this.wakeLockActive,
    required this.allowBroad,
    required this.activeSessions,
    required this.activeJobs,
    required this.latencyMs,
  });
}

class BridgeExecResult {
  final String jobId;
  final String sessionId;
  final String status;
  final int? exitCode;
  final String output;
  final int totalLines;
  final bool truncated;
  final int durationMs;
  final String cwd;

  const BridgeExecResult({
    required this.jobId,
    required this.sessionId,
    required this.status,
    this.exitCode,
    required this.output,
    required this.totalLines,
    required this.truncated,
    required this.durationMs,
    required this.cwd,
  });

  factory BridgeExecResult.fromJson(Map<String, dynamic> json) {
    return BridgeExecResult(
      jobId: json['jobId'] as String? ?? '',
      sessionId: json['sessionId'] as String? ?? '',
      status: json['status'] as String? ?? 'completed',
      exitCode: (json['exitCode'] as num?)?.toInt(),
      output: json['output'] as String? ?? '',
      totalLines: (json['totalLines'] as num?)?.toInt() ?? 0,
      truncated: json['truncated'] as bool? ?? false,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      cwd: json['cwd'] as String? ?? '',
    );
  }
}

/// Loopback HTTP + WebSocket client for communicating with `blorple-bridge`
/// inside Termux, Android Linux Terminal (AVF), or a custom local/SSH endpoint.
///
/// Always connects via raw IPv4 `127.0.0.1` (never `localhost`) to avoid
/// Android VPN and Private DNS interception.
class LocalBridgeClient {
  LocalBridgeClient({http.Client? httpClient})
      : _client = httpClient ?? http.Client();

  final http.Client _client;

  static String normalizeHost(String host) {
    final trimmed = host.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'localhost') {
      return '127.0.0.1';
    }
    return trimmed;
  }

  Uri _uri(String host, int port, String path, [Map<String, String>? query]) {
    return Uri(
      scheme: 'http',
      host: normalizeHost(host),
      port: port,
      path: path,
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Map<String, String> _headers(String token, {bool jsonBody = false}) => {
        'Authorization': 'Bearer $token',
        if (jsonBody) 'Content-Type': 'application/json; charset=utf-8',
      };

  Map<String, dynamic> _decodeJson(http.Response response) {
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode >= 400) {
      String msg = text.trim();
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map && decoded['error'] is String) {
          msg = decoded['error'] as String;
        }
      } catch (_) {}
      throw BridgeException(
        msg.isEmpty ? 'Request failed' : msg,
        statusCode: response.statusCode,
      );
    }
    if (text.trim().isEmpty) return const {};
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    return {'data': decoded};
  }

  Future<BridgeHealth> checkHealth({
    required String host,
    required int port,
    required String token,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final sw = Stopwatch()..start();
    final resp = await _client
        .get(_uri(host, port, '/v1/health'), headers: _headers(token))
        .timeout(timeout);
    sw.stop();
    final map = _decodeJson(resp);
    return BridgeHealth(
      ok: map['ok'] == true,
      version: map['version'] as String? ?? '1.0.0',
      backend: ShellBackendType.fromWire(map['backend'] as String?),
      os: map['os'] as String? ?? 'linux',
      arch: map['arch'] as String? ?? 'arm64',
      hostname: map['hostname'] as String? ?? 'device',
      workspaceRoot: map['workspaceRoot'] as String? ?? '',
      wakeLockActive: map['wakeLockActive'] == true,
      allowBroad: map['allowBroad'] == true,
      activeSessions: (map['activeSessions'] as num?)?.toInt() ?? 0,
      activeJobs: (map['activeJobs'] as num?)?.toInt() ?? 0,
      latencyMs: sw.elapsedMilliseconds,
    );
  }

  Future<List<TerminalSessionInfo>> listSessions({
    required BridgeDevice device,
    required String token,
  }) async {
    final resp = await _client
        .get(
          _uri(device.host, device.port, '/v1/sessions'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 6));
    final map = _decodeJson(resp);
    final list = map['sessions'] as List? ?? const [];
    return [
      for (final raw in list)
        if (raw is Map)
          TerminalSessionInfo.fromJson(Map<String, dynamic>.from(raw)),
    ];
  }

  Future<TerminalSessionInfo> createSession({
    required BridgeDevice device,
    required String token,
    String? id,
    String? label,
    String ownerType = 'user',
    String? ownerId,
    String? cwd,
    int cols = 80,
    int rows = 24,
  }) async {
    final resp = await _client
        .post(
          _uri(device.host, device.port, '/v1/sessions'),
          headers: _headers(token, jsonBody: true),
          body: jsonEncode({
            if (id != null && id.isNotEmpty) 'id': id,
            if (label != null && label.isNotEmpty) 'label': label,
            'ownerType': ownerType,
            if (ownerId != null && ownerId.isNotEmpty) 'ownerId': ownerId,
            if (cwd != null && cwd.isNotEmpty) 'cwd': cwd,
            'cols': cols,
            'rows': rows,
          }),
        )
        .timeout(const Duration(seconds: 8));
    return TerminalSessionInfo.fromJson(_decodeJson(resp));
  }

  Future<void> deleteSession({
    required BridgeDevice device,
    required String token,
    required String sessionId,
  }) async {
    final resp = await _client
        .delete(
          _uri(device.host, device.port, '/v1/sessions/$sessionId'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 6));
    _decodeJson(resp);
  }

  Future<void> resizeSession({
    required BridgeDevice device,
    required String token,
    required String sessionId,
    required int cols,
    required int rows,
  }) async {
    final resp = await _client
        .post(
          _uri(device.host, device.port, '/v1/sessions/$sessionId/resize'),
          headers: _headers(token, jsonBody: true),
          body: jsonEncode({'cols': cols, 'rows': rows}),
        )
        .timeout(const Duration(seconds: 4));
    _decodeJson(resp);
  }

  Future<WebSocket> connectTerminalWebSocket({
    required BridgeDevice device,
    required String token,
    required String sessionId,
  }) async {
    final wsUri = Uri(
      scheme: 'ws',
      host: normalizeHost(device.host),
      port: device.port,
      path: '/v1/sessions/$sessionId/ws',
    );
    return WebSocket.connect(
      wsUri.toString(),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 6));
  }

  Future<BridgeExecResult> execCommand({
    required BridgeDevice device,
    required String token,
    required String command,
    String? sessionId,
    String? title,
    String ownerType = 'agent',
    String? ownerId,
    String? cwd,
    bool background = false,
    int timeoutSeconds = 30,
  }) async {
    final resp = await _client
        .post(
          _uri(device.host, device.port, '/v1/exec'),
          headers: _headers(token, jsonBody: true),
          body: jsonEncode({
            'command': command,
            if (sessionId != null && sessionId.isNotEmpty)
              'sessionId': sessionId,
            if (title != null && title.isNotEmpty) 'title': title,
            'ownerType': ownerType,
            if (ownerId != null && ownerId.isNotEmpty) 'ownerId': ownerId,
            if (cwd != null && cwd.isNotEmpty) 'cwd': cwd,
            'background': background,
            'timeoutSeconds': timeoutSeconds,
          }),
        )
        .timeout(Duration(seconds: background ? 10 : timeoutSeconds + 10));
    return BridgeExecResult.fromJson(_decodeJson(resp));
  }

  Future<List<BridgeJobInfo>> listJobs({
    required BridgeDevice device,
    required String token,
  }) async {
    final resp = await _client
        .get(
          _uri(device.host, device.port, '/v1/jobs'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 5));
    final map = _decodeJson(resp);
    final list = map['jobs'] as List? ?? const [];
    return [
      for (final raw in list)
        if (raw is Map)
          BridgeJobInfo.fromJson(
            Map<String, dynamic>.from(raw),
            device: device,
          ),
    ];
  }

  Future<String> getJobLogs({
    required BridgeDevice device,
    required String token,
    required String jobId,
  }) async {
    final resp = await _client
        .get(
          _uri(device.host, device.port, '/v1/jobs/$jobId/logs'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 6));
    final map = _decodeJson(resp);
    return map['logs'] as String? ?? '';
  }

  Future<BridgeJobInfo> stopJob({
    required BridgeDevice device,
    required String token,
    required String jobId,
  }) async {
    final resp = await _client
        .post(
          _uri(device.host, device.port, '/v1/jobs/$jobId/stop'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 6));
    return BridgeJobInfo.fromJson(_decodeJson(resp), device: device);
  }

  Future<Map<String, dynamic>> writeFile({
    required BridgeDevice device,
    required String token,
    required String path,
    required String content,
    String? sessionId,
    bool append = false,
  }) async {
    final resp = await _client
        .post(
          _uri(device.host, device.port, '/v1/files/write'),
          headers: _headers(token, jsonBody: true),
          body: jsonEncode({
            if (sessionId != null && sessionId.isNotEmpty)
              'sessionId': sessionId,
            'path': path,
            'content': content,
            'append': append,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeJson(resp);
  }

  Future<Map<String, dynamic>> readFile({
    required BridgeDevice device,
    required String token,
    required String path,
    String? sessionId,
    int startLine = 1,
    int? endLine,
  }) async {
    final resp = await _client
        .post(
          _uri(device.host, device.port, '/v1/files/read'),
          headers: _headers(token, jsonBody: true),
          body: jsonEncode({
            if (sessionId != null && sessionId.isNotEmpty)
              'sessionId': sessionId,
            'path': path,
            'startLine': startLine,
            if (endLine != null) 'endLine': endLine,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeJson(resp);
  }

  Future<Map<String, dynamic>> listFiles({
    required BridgeDevice device,
    required String token,
    String? sessionId,
    String path = '',
  }) async {
    final resp = await _client
        .get(
          _uri(device.host, device.port, '/v1/files/list', {
            if (sessionId != null && sessionId.isNotEmpty)
              'sessionId': sessionId,
            if (path.isNotEmpty) 'path': path,
          }),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 8));
    return _decodeJson(resp);
  }

  Future<BridgeArtifact> fetchArtifact({
    required BridgeDevice device,
    required String token,
    required String path,
    String? sessionId,
  }) async {
    final resp = await _client
        .get(
          _uri(device.host, device.port, '/v1/artifacts', {
            if (sessionId != null && sessionId.isNotEmpty)
              'sessionId': sessionId,
            'path': path,
          }),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 15));
    return BridgeArtifact.fromJson(_decodeJson(resp));
  }

  void close() => _client.close();
}
