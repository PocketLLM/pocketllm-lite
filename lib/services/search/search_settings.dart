/// Where the search router gets its configuration: non-secret settings
/// (routing mode, toggles, server addresses) from app storage, keys from
/// secure storage, and, as a fallback, environment variables.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import '../app_secret_service.dart';
import '../storage_service.dart';
import 'mcp/mcp_search_provider.dart';
import 'search_schema.dart';

class SearchSettings {
  const SearchSettings({
    this.routingMode = SearchRoutingMode.auto,
    this.preferredProvider,
    this.disabled = const {},
    this.enabledOverrides = const {},
    this.baseUrls = const {},
    this.extras = const {},
    this.fetchContentByDefault = false,
    this.contentPages = 3,
    this.defaultRegion,
    this.nativeGrounding = false,
    this.keylessFallbacks = true,
    this.searchBudgetPerTurn = 3,
    this.readUrlAllowlist = const [],
  });

  final SearchRoutingMode routingMode;
  final String? preferredProvider;

  /// Providers the person switched off.
  final Set<String> disabled;

  /// Providers that are off by default and the person switched on.
  final Set<String> enabledOverrides;

  /// Server addresses for self-hosted providers (`searxng`, `crawl4ai`).
  final Map<String, String> baseUrls;

  /// Provider extras (Bright Data zone, Browserbase project, Wikipedia
  /// language), keyed by provider id.
  final Map<String, Map<String, String>> extras;

  /// Fetch page Markdown for the top results when the model does not say.
  final bool fetchContentByDefault;

  /// How many result pages to read when content is wanted.
  final int contentPages;
  final String? defaultRegion;

  /// Let OpenAI search models ground answers themselves when no search key
  /// is set.
  final bool nativeGrounding;

  /// Allow keyless public services (DuckDuckGo, Wikipedia, arXiv, Jina
  /// Reader) as fallbacks.
  final bool keylessFallbacks;

  /// Maximum search/page-read tool calls allowed in a single agent turn.
  final int searchBudgetPerTurn;

  /// Optional domain allowlist for `fetch_url`. Empty means any public host
  /// is allowed; non-empty restricts page reading to exact domains or their
  /// subdomains (e.g. `wikipedia.org` allows `en.wikipedia.org`).
  final List<String> readUrlAllowlist;

  /// Normalizes a user-entered domain list (comma, space, or newline separated).
  static List<String> normalizeAllowlist(Iterable<String> raw) {
    final out = <String>[];
    final seen = <String>{};
    for (final entry in raw) {
      var host = entry.trim().toLowerCase();
      if (host.isEmpty) continue;
      final parsed =
          Uri.tryParse(host.contains('://') ? host : 'https://$host');
      host = (parsed?.host.isNotEmpty == true ? parsed!.host : host)
          .replaceFirst(RegExp(r'^\.+'), '');
      if (host.isEmpty || !host.contains('.')) continue;
      if (seen.add(host)) out.add(host);
    }
    return List.unmodifiable(out);
  }

  /// True when [readUrlAllowlist] is empty or [uri]'s host matches an entry
  /// (exact domain or subdomain).
  bool allowsReadUrl(Uri uri) {
    if (readUrlAllowlist.isEmpty) return true;
    final host = uri.host.trim().toLowerCase();
    if (host.isEmpty) return false;
    for (final allowed in readUrlAllowlist) {
      final clean = allowed.trim().toLowerCase();
      if (clean.isEmpty) continue;
      if (host == clean || host.endsWith('.$clean')) return true;
    }
    return false;
  }

  bool isEnabled(String providerId, {required bool defaultEnabled}) {
    if (disabled.contains(providerId)) return false;
    return defaultEnabled || enabledOverrides.contains(providerId);
  }

  SearchSettings copyWith({
    SearchRoutingMode? routingMode,
    String? preferredProvider,
    bool clearPreferred = false,
    Set<String>? disabled,
    Set<String>? enabledOverrides,
    Map<String, String>? baseUrls,
    Map<String, Map<String, String>>? extras,
    bool? fetchContentByDefault,
    int? contentPages,
    String? defaultRegion,
    bool clearRegion = false,
    bool? nativeGrounding,
    bool? keylessFallbacks,
    int? searchBudgetPerTurn,
    List<String>? readUrlAllowlist,
  }) =>
      SearchSettings(
        routingMode: routingMode ?? this.routingMode,
        preferredProvider: clearPreferred
            ? null
            : (preferredProvider ?? this.preferredProvider),
        disabled: disabled ?? this.disabled,
        enabledOverrides: enabledOverrides ?? this.enabledOverrides,
        baseUrls: baseUrls ?? this.baseUrls,
        extras: extras ?? this.extras,
        fetchContentByDefault:
            fetchContentByDefault ?? this.fetchContentByDefault,
        contentPages: (contentPages ?? this.contentPages).clamp(1, 5),
        defaultRegion:
            clearRegion ? null : (defaultRegion ?? this.defaultRegion),
        nativeGrounding: nativeGrounding ?? this.nativeGrounding,
        keylessFallbacks: keylessFallbacks ?? this.keylessFallbacks,
        searchBudgetPerTurn:
            (searchBudgetPerTurn ?? this.searchBudgetPerTurn).clamp(1, 10),
        readUrlAllowlist: readUrlAllowlist != null
            ? normalizeAllowlist(readUrlAllowlist)
            : this.readUrlAllowlist,
      );

  /// Returns a copy with [providerId] switched on or off.
  SearchSettings withProviderEnabled(
    String providerId,
    bool enabled, {
    required bool defaultEnabled,
  }) {
    final off = {...disabled};
    final on = {...enabledOverrides};
    if (enabled) {
      off.remove(providerId);
      if (!defaultEnabled) on.add(providerId);
    } else {
      on.remove(providerId);
      off.add(providerId);
    }
    return copyWith(disabled: off, enabledOverrides: on);
  }

  Map<String, dynamic> toJson() => {
        'routing_mode': routingModeWireName(routingMode),
        if (preferredProvider != null) 'preferred_provider': preferredProvider,
        'disabled': disabled.toList(),
        'enabled': enabledOverrides.toList(),
        'base_urls': baseUrls,
        'extras': extras,
        'fetch_content': fetchContentByDefault,
        'content_pages': contentPages,
        if (defaultRegion != null) 'default_region': defaultRegion,
        'native_grounding': nativeGrounding,
        'keyless_fallbacks': keylessFallbacks,
        'search_budget_per_turn': searchBudgetPerTurn,
        if (readUrlAllowlist.isNotEmpty) 'read_url_allowlist': readUrlAllowlist,
      };

  factory SearchSettings.fromJson(Map<String, dynamic> json) {
    Set<String> stringSet(Object? raw) =>
        raw is List ? raw.whereType<String>().toSet() : <String>{};
    Map<String, String> stringMap(Object? raw) => raw is Map
        ? {
            for (final entry in raw.entries)
              if (entry.key is String && entry.value is String)
                entry.key as String: entry.value as String,
          }
        : <String, String>{};
    final rawExtras = json['extras'];
    final rawAllowlist = json['read_url_allowlist'];
    return SearchSettings(
      routingMode: parseRoutingMode(json['routing_mode']),
      preferredProvider: json['preferred_provider'] as String?,
      disabled: stringSet(json['disabled']),
      enabledOverrides: stringSet(json['enabled']),
      baseUrls: stringMap(json['base_urls']),
      extras: rawExtras is Map
          ? {
              for (final entry in rawExtras.entries)
                if (entry.key is String)
                  entry.key as String: stringMap(entry.value),
            }
          : const {},
      fetchContentByDefault: json['fetch_content'] as bool? ?? false,
      contentPages: (json['content_pages'] as int? ?? 3).clamp(1, 5),
      defaultRegion: json['default_region'] as String?,
      nativeGrounding: json['native_grounding'] as bool? ?? false,
      keylessFallbacks: json['keyless_fallbacks'] as bool? ?? true,
      searchBudgetPerTurn:
          (json['search_budget_per_turn'] as int? ?? 3).clamp(1, 10),
      readUrlAllowlist: rawAllowlist is List
          ? normalizeAllowlist(rawAllowlist.whereType<String>())
          : const [],
    );
  }
}

/// Everything the router needs for one search.
class SearchRuntimeConfig {
  const SearchRuntimeConfig({
    required this.settings,
    required this.credentials,
    this.mcpServers = const [],
    this.webSearchAllowed = true,
  });

  final SearchSettings settings;

  /// Env-var name → value (`TAVILY_API_KEY` → `tvly-...`).
  final Map<String, String> credentials;
  final List<McpServerConfig> mcpServers;

  /// False when Privacy & Network has web search switched off.
  final bool webSearchAllowed;

  String? credential(String? envVar) {
    if (envVar == null) return null;
    final value = credentials[envVar]?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}

/// Supplies a [SearchRuntimeConfig]. The router asks for a fresh one before
/// each search so a key saved in Settings applies at once.
abstract class SearchConfigSource {
  Future<SearchRuntimeConfig> load();

  /// Fires when settings or keys change.
  Stream<void> get changes;
}

/// Fixed configuration, for tests and for embedding the router elsewhere.
class StaticSearchConfigSource implements SearchConfigSource {
  StaticSearchConfigSource(this.config);

  SearchRuntimeConfig config;
  final _changes = StreamController<void>.broadcast();

  void update(SearchRuntimeConfig next) {
    config = next;
    _changes.add(null);
  }

  @override
  Future<SearchRuntimeConfig> load() async => config;

  @override
  Stream<void> get changes => _changes.stream;
}

/// Every environment variable the search subsystem reads. Mirrors
/// `.env.example`.
const List<String> searchEnvVars = [
  'SEARXNG_BASE_URL',
  'CRAWL4AI_BASE_URL',
  'CRAWL4AI_API_TOKEN',
  'TAVILY_API_KEY',
  'BRAVE_SEARCH_API_KEY',
  'EXA_API_KEY',
  'FIRECRAWL_API_KEY',
  'JINA_API_KEY',
  'TINYFISH_API_KEY',
  'SERPER_API_KEY',
  'SERPAPI_API_KEY',
  'PERPLEXITY_API_KEY',
  'YDC_API_KEY',
  'PARALLEL_API_KEY',
  'BRIGHTDATA_API_KEY',
  'BRIGHTDATA_SERP_ZONE',
  'BROWSERBASE_API_KEY',
  'BROWSERBASE_PROJECT_ID',
  'SEARCH_ROUTING_MODE',
  'SEARCH_PREFERRED_PROVIDER',
];

/// The app's real configuration: [StorageService] settings, secure-storage
/// keys and, on desktop builds and in tests, process environment variables.
class AppSearchConfigSource implements SearchConfigSource {
  AppSearchConfigSource({
    this.storage,
    required this.secrets,
    Map<String, String> Function()? environment,
    bool Function()? webSearchAllowed,
  })  : _environment = environment ?? _platformEnvironment,
        _webSearchAllowed = webSearchAllowed;

  /// Settings store. Without one (tests, embedded use) defaults apply.
  final StorageService? storage;
  final AppSecretService secrets;
  final Map<String, String> Function() _environment;
  final bool Function()? _webSearchAllowed;
  final _changes = StreamController<void>.broadcast();

  static const settingsKey = 'web_search_settings_v1';
  static const mcpSecretName = 'SEARCH_MCP_SERVERS';

  static Map<String, String> _platformEnvironment() {
    try {
      return Platform.environment;
    } catch (_) {
      return const {};
    }
  }

  @override
  Stream<void> get changes => _changes.stream;

  SearchSettings readSettings() {
    final raw = storage?.getSetting(settingsKey);
    if (raw is Map) {
      try {
        return SearchSettings.fromJson(Map<String, dynamic>.from(raw));
      } catch (_) {
        // Fall through to defaults when an old value is malformed.
      }
    }
    final env = _environment();
    return SearchSettings(
      routingMode: parseRoutingMode(env['SEARCH_ROUTING_MODE']),
      preferredProvider: env['SEARCH_PREFERRED_PROVIDER'],
    );
  }

  Future<void> saveSettings(SearchSettings settings) async {
    final store = storage;
    if (store == null) {
      throw StateError('Search settings have no storage to save to.');
    }
    await store.saveSetting(settingsKey, settings.toJson());
    _changes.add(null);
  }

  Future<String?> readCredential(String envVar) =>
      secrets.readSearchSecret(envVar);

  Future<void> saveCredential(String envVar, String value) async {
    await secrets.writeSearchSecret(envVar, value);
    _changes.add(null);
  }

  Future<List<McpServerConfig>> readMcpServers() async {
    final raw = await secrets.readSearchSecret(mcpSecretName);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => McpServerConfig.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } on FormatException {
      return const [];
    }
  }

  Future<void> saveMcpServers(List<McpServerConfig> servers) async {
    await secrets.writeSearchSecret(
      mcpSecretName,
      servers.isEmpty
          ? ''
          : jsonEncode(servers.map((s) => s.toJson()).toList()),
    );
    _changes.add(null);
  }

  @override
  Future<SearchRuntimeConfig> load() async {
    final env = _environment();
    final credentials = <String, String>{};
    for (final name in searchEnvVars) {
      final stored = await secrets.readSearchSecret(name);
      final value =
          (stored != null && stored.trim().isNotEmpty) ? stored : env[name];
      if (value != null && value.trim().isNotEmpty) {
        credentials[name] = value.trim();
      }
    }
    return SearchRuntimeConfig(
      settings: readSettings(),
      credentials: credentials,
      mcpServers: await readMcpServers(),
      webSearchAllowed: _webSearchAllowed?.call() ?? true,
    );
  }
}
