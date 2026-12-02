import 'dart:async';
import 'dart:convert';
import 'dart:io' show InternetAddress, InternetAddressType;

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import 'app_secret_service.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';
import 'storage_service.dart';
import 'tool_calling_service.dart';

/// Supported remote MCP transports on mobile.
enum McpTransportMode {
  /// Try Streamable HTTP first; automatically fall back to legacy SSE if the
  /// server responds with an SSE endpoint handshake.
  auto('Auto (HTTP + SSE)'),

  /// MCP 2025 Streamable HTTP (`POST` JSON-RPC returning JSON or SSE).
  streamableHttp('Streamable HTTP'),

  /// Legacy MCP HTTP+SSE (`GET` event stream yielding `endpoint`, `POST` RPC).
  sse('Legacy SSE');

  const McpTransportMode(this.label);
  final String label;

  static McpTransportMode parse(Object? raw) => McpTransportMode.values
      .firstWhere((m) => m.name == raw, orElse: () => McpTransportMode.auto);
}

/// One tool discovered from a remote MCP server via `tools/list`.
class McpToolDescriptor {
  final String serverId;
  final String serverName;
  final String toolName;
  final String description;
  final Map<String, dynamic> inputSchema;

  const McpToolDescriptor({
    required this.serverId,
    required this.serverName,
    required this.toolName,
    required this.description,
    required this.inputSchema,
  });

  static String sanitizeSlug(String raw) {
    final clean = raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return clean.isEmpty ? 'tool' : clean;
  }

  /// Tool name registered inside [ToolCallingService] (`mcp__<server>__<tool>`).
  String get registeredName =>
      'mcp__${sanitizeSlug(serverId)}__${sanitizeSlug(toolName)}';

  Map<String, dynamic> toJson() => {
        'serverId': serverId,
        'serverName': serverName,
        'toolName': toolName,
        'description': description,
        'inputSchema': inputSchema,
      };

  factory McpToolDescriptor.fromJson(
    Map<String, dynamic> json, {
    String? fallbackServerId,
    String? fallbackServerName,
  }) {
    final rawSchema = json['inputSchema'];
    return McpToolDescriptor(
      serverId: (json['serverId'] as String?) ?? fallbackServerId ?? 'mcp',
      serverName:
          (json['serverName'] as String?) ?? fallbackServerName ?? 'MCP',
      toolName: (json['toolName'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      inputSchema: rawSchema is Map
          ? Map<String, dynamic>.from(rawSchema)
          : const {'type': 'object', 'properties': <String, dynamic>{}},
    );
  }
}

/// Persisted configuration for one general-purpose MCP tool server.
///
/// Auth tokens are stored separately in [AppSecretService] (secure storage)
/// and never written into plain settings storage.
class McpToolServerConfig {
  final String id;
  final String name;
  final String url;
  final McpTransportMode transport;
  final String authHeader;
  final bool enabled;
  final List<McpToolDescriptor> cachedTools;

  const McpToolServerConfig({
    required this.id,
    required this.name,
    required this.url,
    this.transport = McpTransportMode.auto,
    this.authHeader = 'Authorization',
    this.enabled = true,
    this.cachedTools = const [],
  });

  String get host => Uri.tryParse(url)?.host ?? url;

  /// HTTPS anywhere; plain HTTP only on loopback or private LAN.
  static String? validateUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.host.isEmpty) return 'Enter a valid server URL.';
    if (uri.scheme == 'https') return null;
    if (uri.scheme != 'http') return 'Use an https:// address.';
    var host = uri.host;
    if (host == 'localhost' || host.endsWith('.local')) return null;
    if (host.startsWith('[') && host.endsWith(']')) {
      host = host.substring(1, host.length - 1);
    }
    final address = InternetAddress.tryParse(host);
    if (address != null && address.type != InternetAddressType.unix) {
      if (address.isLoopback || address.isLinkLocal) return null;
      final octets = address.rawAddress;
      final isPrivateV4 = address.type == InternetAddressType.IPv4 &&
          (octets[0] == 10 ||
              (octets[0] == 172 && octets[1] >= 16 && octets[1] <= 31) ||
              (octets[0] == 192 && octets[1] == 168));
      if (isPrivateV4) return null;
    }
    return 'Plain http:// is only allowed on this device or your local network.';
  }

  McpToolServerConfig copyWith({
    String? name,
    String? url,
    McpTransportMode? transport,
    String? authHeader,
    bool? enabled,
    List<McpToolDescriptor>? cachedTools,
  }) =>
      McpToolServerConfig(
        id: id,
        name: name ?? this.name,
        url: url ?? this.url,
        transport: transport ?? this.transport,
        authHeader: authHeader ?? this.authHeader,
        enabled: enabled ?? this.enabled,
        cachedTools: cachedTools ?? this.cachedTools,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'url': url,
        'transport': transport.name,
        'authHeader': authHeader,
        'enabled': enabled,
        'cachedTools': [for (final tool in cachedTools) tool.toJson()],
      };

  factory McpToolServerConfig.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? 'mcp';
    final name = json['name'] as String? ?? 'MCP Server';
    final rawTools = json['cachedTools'];
    final tools = rawTools is List
        ? rawTools
            .whereType<Map>()
            .map(
              (m) => McpToolDescriptor.fromJson(
                Map<String, dynamic>.from(m),
                fallbackServerId: id,
                fallbackServerName: name,
              ),
            )
            .where((t) => t.toolName.isNotEmpty)
            .toList()
        : const <McpToolDescriptor>[];
    return McpToolServerConfig(
      id: id,
      name: name,
      url: json['url'] as String? ?? '',
      transport: McpTransportMode.parse(json['transport']),
      authHeader: json['authHeader'] as String? ?? 'Authorization',
      enabled: json['enabled'] as bool? ?? true,
      cachedTools: tools,
    );
  }
}

class McpClientException implements Exception {
  final String message;
  const McpClientException(this.message);

  @override
  String toString() => message;
}

/// General-purpose MCP client supporting both Streamable HTTP (2025-06-18) and
/// legacy HTTP+SSE endpoints, routed through [NetworkGateway] so Strict
/// Offline Mode and the network audit log apply automatically.
class McpToolClient {
  static const String protocolVersion = '2025-06-18';

  final McpToolServerConfig config;
  final String? authToken;
  final NetworkGateway _gateway;
  final http.Client? _httpClient;
  final Duration timeout;

  String? _sessionId;
  String? _negotiatedVersion;
  bool _initialized = false;
  int _nextId = 1;

  McpToolClient({
    required this.config,
    this.authToken,
    NetworkGateway? gateway,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 25),
  })  : _gateway = gateway ?? NetworkGateway(),
        _httpClient = httpClient;

  Map<String, String> _headers({bool acceptSseOnly = false}) {
    final token = authToken?.trim();
    final headerName = config.authHeader.trim().isEmpty
        ? 'Authorization'
        : config.authHeader.trim();
    String? authValue;
    if (token != null && token.isNotEmpty) {
      authValue =
          headerName.toLowerCase() == 'authorization' && !token.contains(' ')
              ? 'Bearer $token'
              : token;
    }
    return {
      'Accept': acceptSseOnly
          ? 'text/event-stream'
          : 'application/json, text/event-stream',
      if (!acceptSseOnly) 'Content-Type': 'application/json',
      if (authValue != null) headerName: authValue,
      if (_sessionId != null) 'Mcp-Session-Id': _sessionId!,
      if (_negotiatedVersion != null)
        'MCP-Protocol-Version': _negotiatedVersion!,
    };
  }

  Future<http.Response> _post(
    Uri uri,
    Map<String, dynamic> payload, {
    required String infoSent,
  }) async {
    final encoded = jsonEncode(payload);
    final headers = _headers();
    if (_httpClient != null) {
      return _httpClient
          .post(uri, headers: headers, body: encoded)
          .timeout(timeout);
    }
    return _gateway
        .post(
          uri,
          purpose: ConnectionPurpose.remoteInference,
          trigger: 'mcp_tool_${config.id}',
          infoSent: infoSent,
          headers: headers,
          body: encoded,
        )
        .timeout(timeout);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    if (config.transport == McpTransportMode.sse) {
      _initialized = true;
      return;
    }
    final result = await _rpcStreamable(
      'initialize',
      {
        'protocolVersion': protocolVersion,
        'capabilities': <String, dynamic>{},
        'clientInfo': {'name': 'blorple', 'version': '1.0'},
      },
      infoSent: 'MCP initialize handshake',
    );
    final negotiated = result['protocolVersion'];
    _negotiatedVersion = negotiated is String ? negotiated : protocolVersion;
    try {
      await _rpcStreamable(
        'notifications/initialized',
        const {},
        notification: true,
        infoSent: 'MCP initialized notification',
      );
    } catch (_) {
      // Some servers ignore notifications/initialized; handshake succeeded.
    }
    _initialized = true;
  }

  Future<List<McpToolDescriptor>> listTools() async {
    if (config.transport == McpTransportMode.sse) {
      return _listToolsViaSse();
    }
    try {
      await initialize();
      final result = await _rpcStreamable(
        'tools/list',
        const {},
        infoSent: 'MCP tools/list discovery',
      );
      return _parseToolsList(result);
    } catch (error) {
      if (config.transport == McpTransportMode.auto) {
        return _listToolsViaSse();
      }
      rethrow;
    }
  }

  Future<String> callTool(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    Map<String, dynamic> result;
    if (config.transport == McpTransportMode.sse) {
      result = await _callToolViaSse(toolName, arguments);
    } else {
      try {
        await initialize();
        result = await _rpcStreamable(
          'tools/call',
          {'name': toolName, 'arguments': arguments},
          infoSent: 'MCP tool call "$toolName"',
        );
      } catch (error) {
        if (config.transport == McpTransportMode.auto) {
          result = await _callToolViaSse(toolName, arguments);
        } else {
          rethrow;
        }
      }
    }

    if (result['isError'] == true) {
      final errText = formatToolResult(result);
      throw McpClientException(
        errText.isEmpty ? 'MCP tool "$toolName" returned an error.' : errText,
      );
    }
    return formatToolResult(result);
  }

  Future<Map<String, dynamic>> _rpcStreamable(
    String method,
    Map<String, dynamic> params, {
    bool notification = false,
    required String infoSent,
  }) async {
    final id = notification ? null : _nextId++;
    final response = await _post(
      Uri.parse(config.url),
      {
        'jsonrpc': '2.0',
        if (id != null) 'id': id,
        'method': method,
        'params': params,
      },
      infoSent: infoSent,
    );

    final session = response.headers['mcp-session-id'];
    if (session != null && session.isNotEmpty) _sessionId = session;

    if (response.statusCode >= 400) {
      throw McpClientException(
        'MCP server returned HTTP ${response.statusCode}: '
        '${response.body.length > 180 ? response.body.substring(0, 180) : response.body}',
      );
    }
    if (notification) return const {};

    final decoded = decodeRpcResponse(response, id!);
    if (decoded == null) {
      throw const McpClientException(
          'MCP server returned no matching JSON-RPC reply.');
    }
    final error = decoded['error'];
    if (error is Map) {
      throw McpClientException('${error['message'] ?? 'MCP JSON-RPC error'}');
    }
    final res = decoded['result'];
    return res is Map ? Map<String, dynamic>.from(res) : const {};
  }

  /// Legacy MCP SSE transport: opens `GET` SSE stream, captures the `endpoint`
  /// event URL, runs `initialize` + the target RPC over `POST`, and resolves
  /// the matching response from the SSE event stream (or direct HTTP reply).
  Future<List<McpToolDescriptor>> _listToolsViaSse() async {
    final res = await _runSseSession((postEndpoint, sendRpc) async {
      await sendRpc('initialize', {
        'protocolVersion': protocolVersion,
        'capabilities': <String, dynamic>{},
        'clientInfo': {'name': 'blorple', 'version': '1.0'},
      });
      return sendRpc('tools/list', const {});
    });
    return _parseToolsList(res);
  }

  Future<Map<String, dynamic>> _callToolViaSse(
    String toolName,
    Map<String, dynamic> arguments,
  ) {
    return _runSseSession((postEndpoint, sendRpc) async {
      await sendRpc('initialize', {
        'protocolVersion': protocolVersion,
        'capabilities': <String, dynamic>{},
        'clientInfo': {'name': 'blorple', 'version': '1.0'},
      });
      return sendRpc('tools/call', {'name': toolName, 'arguments': arguments});
    });
  }

  Future<Map<String, dynamic>> _runSseSession(
    Future<Map<String, dynamic>> Function(
      Uri postEndpoint,
      Future<Map<String, dynamic>> Function(
        String method,
        Map<String, dynamic> params,
      ) sendRpc,
    ) action,
  ) async {
    final baseUri = Uri.parse(config.url);
    final policy = NetworkPolicyService();
    if (policy.isStrictOfflineMode && !policy.isLoopback(baseUri)) {
      throw McpClientException(
        'Blocked by Strict Offline Mode: ${baseUri.host}',
      );
    }

    final client = _httpClient ?? http.Client();
    final ownsClient = _httpClient == null;
    final endpointReady = Completer<Uri>();
    final pending = <int, Completer<Map<String, dynamic>>>{};
    StreamSubscription<String>? sub;

    try {
      final sseReq = http.Request('GET', baseUri)
        ..headers.addAll(_headers(acceptSseOnly: true));
      final streamed = await client.send(sseReq).timeout(timeout);
      if (streamed.statusCode >= 400) {
        throw McpClientException(
          'SSE endpoint returned HTTP ${streamed.statusCode}.',
        );
      }

      String? currentEvent;
      final dataLines = <String>[];

      void dispatchEvent() {
        if (dataLines.isEmpty) {
          currentEvent = null;
          return;
        }
        final data = dataLines.join('\n').trim();
        dataLines.clear();
        final eventName = currentEvent ?? 'message';
        currentEvent = null;

        if (eventName == 'endpoint' && !endpointReady.isCompleted) {
          endpointReady.complete(baseUri.resolve(data));
          return;
        }
        final parsed = _tryJson(data);
        if (parsed is Map && parsed['id'] is int) {
          final id = parsed['id'] as int;
          final waiter = pending.remove(id);
          if (waiter != null && !waiter.isCompleted) {
            waiter.complete(Map<String, dynamic>.from(parsed));
          }
        }
      }

      sub = streamed.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
        (line) {
          if (line.startsWith('event:')) {
            currentEvent = line.substring(6).trim();
          } else if (line.startsWith('data:')) {
            dataLines.add(line.substring(5).trimLeft());
          } else if (line.trim().isEmpty) {
            dispatchEvent();
          }
        },
        onError: (Object err) {
          if (!endpointReady.isCompleted) endpointReady.completeError(err);
          for (final w in pending.values) {
            if (!w.isCompleted) w.completeError(err);
          }
        },
        onDone: () {
          dispatchEvent();
          if (!endpointReady.isCompleted) {
            endpointReady.completeError(
              const McpClientException(
                  'SSE stream closed before sending endpoint.'),
            );
          }
        },
      );

      final postUri = await endpointReady.future.timeout(timeout);

      Future<Map<String, dynamic>> sendRpc(
        String method,
        Map<String, dynamic> params,
      ) async {
        final id = _nextId++;
        final waiter = Completer<Map<String, dynamic>>();
        pending[id] = waiter;

        final resp = await client
            .post(
              postUri,
              headers: _headers(),
              body: jsonEncode({
                'jsonrpc': '2.0',
                'id': id,
                'method': method,
                'params': params,
              }),
            )
            .timeout(timeout);

        if (resp.statusCode >= 400) {
          pending.remove(id);
          throw McpClientException(
            'MCP SSE POST failed with HTTP ${resp.statusCode}.',
          );
        }

        // Some servers return the JSON-RPC reply synchronously in the POST body.
        final immediate = decodeRpcResponse(resp, id);
        if (immediate != null) {
          pending.remove(id);
          final err = immediate['error'];
          if (err is Map) {
            throw McpClientException('${err['message'] ?? 'MCP error'}');
          }
          final result = immediate['result'];
          return result is Map ? Map<String, dynamic>.from(result) : const {};
        }

        final message = await waiter.future.timeout(timeout);
        final err = message['error'];
        if (err is Map) {
          throw McpClientException('${err['message'] ?? 'MCP error'}');
        }
        final result = message['result'];
        return result is Map ? Map<String, dynamic>.from(result) : const {};
      }

      return await action(postUri, sendRpc);
    } finally {
      await sub?.cancel();
      if (ownsClient) client.close();
    }
  }

  List<McpToolDescriptor> _parseToolsList(Map<String, dynamic> result) {
    final rawTools = result['tools'];
    if (rawTools is! List) return const [];
    final out = <McpToolDescriptor>[];
    for (final item in rawTools) {
      if (item is! Map) continue;
      final name = (item['name'] as String?)?.trim() ?? '';
      if (name.isEmpty) continue;
      final desc = (item['description'] as String?)?.trim() ??
          'Tool provided by ${config.name}.';
      final rawSchema = item['inputSchema'];
      final schema = rawSchema is Map
          ? Map<String, dynamic>.from(rawSchema)
          : const {'type': 'object', 'properties': <String, dynamic>{}};
      out.add(
        McpToolDescriptor(
          serverId: config.id,
          serverName: config.name,
          toolName: name,
          description: desc,
          inputSchema: schema,
        ),
      );
    }
    return out;
  }

  /// Extracts a JSON-RPC reply with [id] from either a JSON body or an SSE
  /// `text/event-stream` response body.
  static Map<String, dynamic>? decodeRpcResponse(
    http.Response response,
    int id,
  ) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    if (body.isEmpty) return null;
    final contentType = response.headers['content-type'] ?? '';
    final candidates = <dynamic>[];

    if (contentType.contains('text/event-stream') ||
        body.startsWith('event:') ||
        body.startsWith('data:')) {
      final buf = StringBuffer();
      for (final line in const LineSplitter().convert(body)) {
        if (line.startsWith('data:')) {
          buf.write(line.substring(5).trimLeft());
        } else if (line.trim().isEmpty && buf.isNotEmpty) {
          candidates.add(_tryJson(buf.toString()));
          buf.clear();
        }
      }
      if (buf.isNotEmpty) candidates.add(_tryJson(buf.toString()));
    } else {
      candidates.add(_tryJson(body));
    }

    for (final candidate in candidates) {
      final list = candidate is List ? candidate : [candidate];
      for (final msg in list) {
        if (msg is Map && msg['id'] == id) {
          return Map<String, dynamic>.from(msg);
        }
      }
    }
    return null;
  }

  static String formatToolResult(Map<String, dynamic> result) {
    if (result['structuredContent'] != null) {
      return jsonEncode(result['structuredContent']);
    }
    final content = result['content'];
    if (content is List) {
      final parts = <String>[];
      for (final item in content) {
        if (item is Map) {
          if (item['type'] == 'text' && item['text'] is String) {
            parts.add(item['text'] as String);
          } else {
            parts.add(jsonEncode(item));
          }
        }
      }
      if (parts.isNotEmpty) return parts.join('\n').trim();
    }
    return jsonEncode(result);
  }

  static dynamic _tryJson(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}

/// Manages saved general-purpose MCP tool servers and dynamically registers
/// their discovered tools into [ToolCallingService].
class McpToolRegistry {
  static const String _tokenSecretPrefix = 'MCP_TOOL_TOKEN_';

  final StorageService _storage;
  final AppSecretService _secrets;
  final NetworkGateway _gateway;

  McpToolRegistry({
    required StorageService storage,
    required AppSecretService secrets,
    NetworkGateway? gateway,
  })  : _storage = storage,
        _secrets = secrets,
        _gateway = gateway ?? NetworkGateway();

  List<McpToolServerConfig> listServers() {
    final raw = _storage.getSetting(AppConstants.mcpToolServersKey);
    if (raw is! List) return const [];
    final out = <McpToolServerConfig>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      try {
        out.add(McpToolServerConfig.fromJson(Map<String, dynamic>.from(entry)));
      } catch (_) {
        // Ignore corrupted entries.
      }
    }
    return out;
  }

  Future<void> saveServers(List<McpToolServerConfig> servers) {
    return _storage.saveSetting(
      AppConstants.mcpToolServersKey,
      [for (final s in servers) s.toJson()],
    );
  }

  Future<String?> readAuthToken(String serverId) =>
      _secrets.readSearchSecret('$_tokenSecretPrefix$serverId');

  Future<void> saveAuthToken(String serverId, String token) =>
      _secrets.writeSearchSecret('$_tokenSecretPrefix$serverId', token);

  Future<void> deleteServer(
    String serverId, {
    ToolCallingService? toolService,
  }) async {
    final next = listServers().where((s) => s.id != serverId).toList();
    await saveServers(next);
    await saveAuthToken(serverId, '');
    if (toolService != null) syncIntoToolService(toolService);
  }

  Future<McpToolServerConfig> upsertServer(
    McpToolServerConfig config, {
    String? authToken,
    ToolCallingService? toolService,
  }) async {
    final existing = listServers();
    final idx = existing.indexWhere((s) => s.id == config.id);
    final next = [...existing];
    if (idx >= 0) {
      next[idx] = config;
    } else {
      next.add(config);
    }
    await saveServers(next);
    if (authToken != null) {
      await saveAuthToken(config.id, authToken);
    }
    if (toolService != null) syncIntoToolService(toolService);
    return config;
  }

  /// Connects to [config], discovers its tools via `tools/list`, persists the
  /// cached descriptors, and registers them into [toolService].
  Future<McpToolServerConfig> discoverAndSync(
    McpToolServerConfig config, {
    String? authToken,
    ToolCallingService? toolService,
    http.Client? httpClient,
  }) async {
    final token = authToken ?? await readAuthToken(config.id);
    final client = McpToolClient(
      config: config,
      authToken: token,
      gateway: _gateway,
      httpClient: httpClient,
    );
    final tools = await client.listTools();
    final updated = config.copyWith(cachedTools: tools);
    await upsertServer(
      updated,
      authToken: authToken,
      toolService: toolService,
    );
    return updated;
  }

  /// Returns all registered MCP tool IDs across enabled servers.
  Set<String> enabledToolIds() {
    final ids = <String>{};
    for (final server in listServers()) {
      if (!server.enabled) continue;
      for (final tool in server.cachedTools) {
        ids.add(tool.registeredName);
      }
    }
    return ids;
  }

  /// Registers all enabled servers' discovered tools into [toolService] behind
  /// confirmation, network scope, and Strict Offline checks.
  void syncIntoToolService(ToolCallingService toolService) {
    toolService.unregisterToolsByPrefix('mcp__');
    for (final server in listServers()) {
      if (!server.enabled) continue;
      final host = server.host;
      for (final descriptor in server.cachedTools) {
        toolService.registerTool(
          ToolDefinition(
            name: descriptor.registeredName,
            description: '[MCP: ${server.name}] ${descriptor.description}',
            parameters: descriptor.inputSchema,
            requiresNetwork: true,
            requiresConfirmation: true,
            riskLevel: ToolRiskLevel.medium,
            networkScope: 'mcp-tool-call',
            networkHost: host,
            dataSent:
                'Calls "${descriptor.toolName}" on MCP server ${server.name} ($host).',
            timeout: const Duration(seconds: 30),
            handler: (args) async {
              final token = await readAuthToken(server.id);
              final client = McpToolClient(
                config: server,
                authToken: token,
                gateway: _gateway,
              );
              return client.callTool(descriptor.toolName, args);
            },
          ),
        );
      }
    }
  }
}
