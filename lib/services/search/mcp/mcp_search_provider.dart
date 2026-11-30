/// MCP (Model Context Protocol) passthrough: an external MCP search server
/// (Tavily, Brave, Exa, Firecrawl, Bright Data, SearXNG, or any server with a
/// search tool) becomes a regular [WebSearchProvider] in the router.
///
/// Only the Streamable HTTP transport is supported (a phone cannot spawn the
/// `npx`/`uvx` stdio servers desktop MCP configs use).
library;

import 'dart:convert';
import 'dart:io' show InternetAddress, InternetAddressType;

import 'package:http/http.dart' as http_pkg;

import '../base.dart';
import '../search_schema.dart';

/// Known MCP search servers and how to call their search tool.
enum McpSearchPreset {
  tavily('Tavily MCP', 'tavily_search', SearchTier.aiNative),
  brave('Brave Search MCP', 'brave_web_search', SearchTier.aiNative),
  exa('Exa MCP', 'web_search_exa', SearchTier.aiNative),
  firecrawl('Firecrawl MCP', 'firecrawl_search', SearchTier.aiNative),
  brightData('Bright Data MCP', 'search_engine', SearchTier.browser),
  searxng('SearXNG MCP', 'searxng_web_search', SearchTier.free),
  custom('Custom MCP server', 'search', SearchTier.aiNative);

  const McpSearchPreset(this.label, this.defaultTool, this.tier);
  final String label;
  final String defaultTool;
  final SearchTier tier;

  static McpSearchPreset parse(Object? raw) => McpSearchPreset.values
      .firstWhere((p) => p.name == raw, orElse: () => McpSearchPreset.custom);

  /// Tool arguments for [request] in the server's own vocabulary.
  Map<String, dynamic> argumentsFor(
    SearchRequest request, {
    String queryArg = 'query',
    String? countArg,
  }) {
    switch (this) {
      case McpSearchPreset.tavily:
        return {
          'query': request.query,
          'max_results': request.maxResults,
          'search_depth':
              request.searchDepth == SearchDepth.deep ? 'advanced' : 'basic',
          if (request.includeContent) 'include_raw_content': true,
          if (request.timeRange != null) 'time_range': request.timeRange!.name,
          if (request.domainsAllow != null)
            'include_domains': request.domainsAllow,
          if (request.domainsBlock != null)
            'exclude_domains': request.domainsBlock,
        };
      case McpSearchPreset.brave:
        return {
          'query': request.queryWithSiteOperators(),
          'count': request.maxResults,
        };
      case McpSearchPreset.exa:
        return {'query': request.query, 'numResults': request.maxResults};
      case McpSearchPreset.firecrawl:
        return {
          'query': request.query,
          'limit': request.maxResults,
          if (request.includeContent)
            'scrapeOptions': {
              'formats': ['markdown'],
              'onlyMainContent': true,
            },
        };
      case McpSearchPreset.brightData:
        return {'query': request.queryWithSiteOperators(), 'engine': 'google'};
      case McpSearchPreset.searxng:
        return {
          'query': request.queryWithSiteOperators(),
          if (request.timeRange != null)
            'time_range': request.timeRange == SearchTimeRange.week
                ? 'month'
                : request.timeRange!.name,
        };
      case McpSearchPreset.custom:
        return {
          queryArg: request.query,
          if (countArg != null && countArg.isNotEmpty)
            countArg: request.maxResults,
        };
    }
  }
}

class McpServerConfig {
  const McpServerConfig({
    required this.id,
    required this.name,
    required this.url,
    this.preset = McpSearchPreset.custom,
    this.toolName,
    this.authHeader = 'Authorization',
    this.authToken,
    this.queryArg = 'query',
    this.countArg,
    this.enabled = true,
  });

  final String id;
  final String name;
  final String url;
  final McpSearchPreset preset;
  final String? toolName;

  /// Header that carries [authToken]. `Authorization` tokens get a `Bearer `
  /// prefix unless they already have a scheme.
  final String authHeader;
  final String? authToken;
  final String queryArg;
  final String? countArg;
  final bool enabled;

  String get providerId => 'mcp:$id';
  String get effectiveTool => (toolName == null || toolName!.trim().isEmpty)
      ? preset.defaultTool
      : toolName!.trim();

  /// HTTPS anywhere; plain HTTP only to this device or a private network.
  static String? validateUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.host.isEmpty) return 'Enter a full URL.';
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
      final raw = address.rawAddress;
      final private = address.type == InternetAddressType.IPv4 &&
          (raw[0] == 10 ||
              (raw[0] == 172 && raw[1] >= 16 && raw[1] <= 31) ||
              (raw[0] == 192 && raw[1] == 168));
      if (private) return null;
    }
    return 'Plain http:// is only allowed on this phone or your home network.';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'url': url,
        'preset': preset.name,
        if (toolName != null) 'toolName': toolName,
        'authHeader': authHeader,
        if (authToken != null) 'authToken': authToken,
        'queryArg': queryArg,
        if (countArg != null) 'countArg': countArg,
        'enabled': enabled,
      };

  factory McpServerConfig.fromJson(Map<String, dynamic> json) =>
      McpServerConfig(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'MCP server',
        url: json['url'] as String? ?? '',
        preset: McpSearchPreset.parse(json['preset']),
        toolName: json['toolName'] as String?,
        authHeader: json['authHeader'] as String? ?? 'Authorization',
        authToken: json['authToken'] as String?,
        queryArg: json['queryArg'] as String? ?? 'query',
        countArg: json['countArg'] as String?,
        enabled: json['enabled'] as bool? ?? true,
      );

  McpServerConfig copyWith({bool? enabled}) => McpServerConfig(
        id: id,
        name: name,
        url: url,
        preset: preset,
        toolName: toolName,
        authHeader: authHeader,
        authToken: authToken,
        queryArg: queryArg,
        countArg: countArg,
        enabled: enabled ?? this.enabled,
      );
}

/// Minimal MCP client for the Streamable HTTP transport: `initialize`,
/// `notifications/initialized`, `tools/list` and `tools/call`. Responses may
/// be plain JSON or an SSE stream; both are handled.
class McpHttpClient {
  McpHttpClient(this.http, this.config);

  final SearchHttp http;
  final McpServerConfig config;

  static const protocolVersion = '2025-06-18';

  String? _sessionId;
  String? _negotiatedVersion;
  bool _initialized = false;
  int _nextId = 1;

  Map<String, String> _headers() {
    final token = config.authToken?.trim();
    final header = config.authHeader.trim().isEmpty
        ? 'Authorization'
        : config.authHeader.trim();
    String? value;
    if (token != null && token.isNotEmpty) {
      value = header.toLowerCase() == 'authorization' && !token.contains(' ')
          ? 'Bearer $token'
          : token;
    }
    return {
      'Accept': 'application/json, text/event-stream',
      if (value != null) header: value,
      if (_sessionId != null) 'Mcp-Session-Id': _sessionId!,
      if (_negotiatedVersion != null)
        'MCP-Protocol-Version': _negotiatedVersion!,
    };
  }

  Future<Map<String, dynamic>> _rpc(
    String method,
    Map<String, dynamic> params, {
    bool notification = false,
  }) async {
    final id = notification ? null : _nextId++;
    final response = await http.post(
      config.providerId,
      Uri.parse(config.url),
      jsonBody: {
        'jsonrpc': '2.0',
        if (id != null) 'id': id,
        'method': method,
        'params': params,
      },
      headers: _headers(),
      infoSent: method == 'tools/call'
          ? 'Search query text (via MCP)'
          : 'MCP handshake (no query)',
    );
    final session = response.headers['mcp-session-id'];
    if (session != null && session.isNotEmpty) _sessionId = session;
    if (notification) {
      if (response.statusCode >= 400) {
        SearchHttp.throwForStatus(config.providerId, response);
      }
      return const {};
    }
    SearchHttp.throwForStatus(config.providerId, response);
    final message = decodeMessage(response, id!);
    if (message == null) {
      throw InvalidResponseError(config.providerId, 'No JSON-RPC reply');
    }
    final error = message['error'];
    if (error is Map) {
      final code = error['code'];
      final text = '${error['message'] ?? 'MCP error'}';
      if (code == 401 || code == 403) {
        throw AuthError(config.providerId, text);
      }
      if (code == 429) throw RateLimitError(config.providerId, text);
      throw ProviderUnavailableError(config.providerId, text, transient: false);
    }
    return asMap(message['result']);
  }

  /// Picks the JSON-RPC reply with [id] out of a JSON or SSE body.
  static Map<String, dynamic>? decodeMessage(
    http_pkg.Response response,
    int id,
  ) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final type = response.headers['content-type'] ?? '';
    final candidates = <dynamic>[];
    if (type.contains('text/event-stream') ||
        body.startsWith('event:') ||
        body.startsWith('data:')) {
      final buffer = StringBuffer();
      for (final line in const LineSplitter().convert(body)) {
        if (line.startsWith('data:')) {
          buffer.write(line.substring(5).trimLeft());
        } else if (line.trim().isEmpty && buffer.isNotEmpty) {
          candidates.add(_tryJson(buffer.toString()));
          buffer.clear();
        }
      }
      if (buffer.isNotEmpty) candidates.add(_tryJson(buffer.toString()));
    } else {
      candidates.add(_tryJson(body));
    }
    for (final candidate in candidates) {
      final messages = candidate is List ? candidate : [candidate];
      for (final message in messages) {
        if (message is Map && message['id'] == id) {
          return Map<String, dynamic>.from(message);
        }
      }
    }
    return null;
  }

  static dynamic _tryJson(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    final result = await _rpc('initialize', {
      'protocolVersion': protocolVersion,
      'capabilities': <String, dynamic>{},
      'clientInfo': {'name': 'pocketllm-lite', 'version': '1.0'},
    });
    final version = result['protocolVersion'];
    _negotiatedVersion = version is String ? version : protocolVersion;
    await _rpc('notifications/initialized', const {}, notification: true);
    _initialized = true;
  }

  Future<List<String>> listTools() async {
    await initialize();
    final result = await _rpc('tools/list', const {});
    return asMapList(result['tools'])
        .map((tool) => asString(tool['name']))
        .where((name) => name.isNotEmpty)
        .toList();
  }

  Future<Map<String, dynamic>> callTool(
    String name,
    Map<String, dynamic> arguments,
  ) async {
    await initialize();
    return _rpc('tools/call', {'name': name, 'arguments': arguments});
  }
}

/// A search provider backed by an MCP server's search tool.
class McpSearchProvider extends WebSearchProvider {
  McpSearchProvider(this.http, this.server, {super.delay, super.maxRetries = 0})
      : _client = McpHttpClient(http, server);

  final SearchHttp http;
  final McpServerConfig server;
  final McpHttpClient _client;

  @override
  ProviderInfo get info => ProviderInfo(
        id: server.providerId,
        name: server.name,
        tier: server.preset.tier,
        priority: 90,
        blurb: '${server.preset.label} over MCP',
        hosts: [Uri.tryParse(server.url)?.host ?? server.url],
        capabilities: ProviderCapabilities(
          content: server.preset == McpSearchPreset.tavily ||
              server.preset == McpSearchPreset.firecrawl,
          domainFilters: server.preset == McpSearchPreset.tavily,
        ),
      );

  @override
  bool isConfigured(ProviderConfig config) =>
      server.enabled && McpServerConfig.validateUrl(server.url) == null;

  @override
  List<String> hostsFor(ProviderConfig config) => info.hosts;

  McpHttpClient get client => _client;

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final result = await _client.callTool(
      server.effectiveTool,
      server.preset.argumentsFor(
        request,
        queryArg: server.queryArg,
        countArg: server.countArg,
      ),
    );
    if (result['isError'] == true) {
      final text = textOf(result);
      final lower = text.toLowerCase();
      if (lower.contains('rate limit') || lower.contains('429')) {
        throw RateLimitError(id, text);
      }
      if (lower.contains('unauthorized') ||
          lower.contains('api key') ||
          lower.contains('401')) {
        throw AuthError(id, text);
      }
      throw ProviderUnavailableError(
        id,
        text.isEmpty ? 'The MCP tool reported an error' : text,
        transient: false,
      );
    }
    return SearchResponse(
      provider: id,
      results: parseToolResult(result, limit: request.maxResults),
      latencyMs: 0,
      rawMetadata: {'mcp_tool': server.effectiveTool},
    );
  }

  static String textOf(Map<String, dynamic> result) => asMapList(
        result['content'],
      )
          .where((item) => item['type'] == 'text')
          .map((item) => asString(item['text']))
          .join('\n')
          .trim();

  /// Normalises whatever the tool returned: structured content, JSON inside
  /// a text block, or the "Title: / URL: / Description:" text many search
  /// servers print.
  static List<SearchResult> parseToolResult(
    Map<String, dynamic> result, {
    required int limit,
  }) {
    final fromStructured = _fromJson(result['structuredContent']);
    if (fromStructured.isNotEmpty) {
      return tidyResults(fromStructured, limit: limit);
    }
    for (final item in asMapList(result['content'])) {
      if (item['type'] != 'text') continue;
      final text = asString(item['text']);
      final parsed = McpHttpClient._tryJson(text);
      final fromJson = _fromJson(parsed);
      if (fromJson.isNotEmpty) return tidyResults(fromJson, limit: limit);
    }
    return tidyResults(_fromText(textOf(result)), limit: limit);
  }

  static List<SearchResult> _fromJson(dynamic data) {
    if (data == null) return const [];
    List<Map<String, dynamic>> items = const [];
    if (data is List) {
      items = asMapList(data);
    } else if (data is Map) {
      for (final path in [
        ['results'],
        ['organic'],
        ['organic_results'],
        ['web', 'results'],
        ['data', 'web'],
        ['data'],
        ['items'],
      ]) {
        dynamic node = data;
        for (final key in path) {
          node = node is Map ? node[key] : null;
        }
        if (node is List && node.isNotEmpty) {
          items = asMapList(node);
          break;
        }
      }
    }
    return items.map((item) {
      String pick(List<String> keys) {
        for (final key in keys) {
          final value = item[key];
          if (value is String && value.trim().isNotEmpty) return value;
        }
        return '';
      }

      final markdown = pick(['raw_content', 'markdown', 'text']);
      return SearchResult(
        title: pick(['title', 'name']),
        url: pick(['url', 'link', 'href']),
        snippet: pick(['snippet', 'content', 'description', 'summary']),
        content: markdown.isEmpty ? null : markdown,
        publishedDate:
            pick(['published_date', 'publishedDate', 'date', 'age']).isEmpty
                ? null
                : pick(['published_date', 'publishedDate', 'date', 'age']),
        score: asDouble(item['score']),
      );
    }).toList();
  }

  static List<SearchResult> _fromText(String text) {
    final out = <SearchResult>[];
    final blocks = text.split(RegExp(r'\n\s*\n|\n(?=\s*(?:\d+\.|-{3,}))'));
    final urlPattern = RegExp(r'https?://[^\s)\]>"]+');
    for (final block in blocks) {
      final url = RegExp(r'^\s*(?:URL|Link|Source):\s*(\S+)',
                  caseSensitive: false, multiLine: true)
              .firstMatch(block)
              ?.group(1) ??
          urlPattern.firstMatch(block)?.group(0);
      if (url == null) continue;
      final title = RegExp(r'^\s*(?:\d+\.\s*)?(?:Title:\s*)?\**\[?([^\n\]]+)',
                  caseSensitive: false)
              .firstMatch(block)
              ?.group(1)
              ?.trim() ??
          '';
      final description = RegExp(
            r'^\s*(?:Description|Snippet|Content|Summary):\s*([\s\S]+?)(?=\n\s*\w+:|$)',
            caseSensitive: false,
            multiLine: true,
          ).firstMatch(block)?.group(1) ??
          block.replaceAll(urlPattern, '').replaceAll(title, '');
      out.add(
        SearchResult(
          title: title.startsWith('http') ? '' : title,
          url: url,
          snippet: description,
        ),
      );
    }
    return out;
  }
}
