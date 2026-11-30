/// Normalised data types shared by every web-search adapter.
///
/// Every provider (free, bring-your-own-key, self-hosted or MCP) takes a
/// [SearchRequest] and returns a [SearchResponse] made of [SearchResult]s, so
/// the router, the tools and the UI never deal with a provider's own JSON.
library;

/// How hard a provider should look. `deep` maps to "advanced" (Tavily),
/// "deep" (Exa), Brave's LLM context endpoint, and so on.
enum SearchDepth { basic, deep }

/// Recency filter. Providers that cannot filter by time ignore it.
enum SearchTimeRange { day, week, month, year }

/// How the router orders providers.
enum SearchRoutingMode {
  /// Preferred provider, then keys by tier, then free and local sources.
  auto,

  /// Only providers that need no key (SearXNG, DuckDuckGo, Wikipedia, arXiv).
  freeOnly,

  /// Every keyed provider (any tier) before any free source.
  byokFirst,
}

/// Provider tiers in routing priority order of the specification.
enum SearchTier {
  /// Zero-key and self-hosted defaults.
  free(1, 'Free & self-hosted'),

  /// AI-native search APIs with generous free tiers.
  aiNative(2, 'AI-native search'),

  /// SERP APIs and native LLM grounding.
  serpGrounding(3, 'SERP & grounding'),

  /// Enterprise scrapers and browser agents.
  browser(4, 'Scrapers & browsers');

  const SearchTier(this.number, this.label);
  final int number;
  final String label;
}

T? _enumByName<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! String) return null;
  final name = raw.trim().toLowerCase();
  for (final value in values) {
    if (value.name.toLowerCase() == name) return value;
  }
  return null;
}

SearchDepth? parseSearchDepth(Object? raw) {
  if (raw is String && raw.trim().toLowerCase() == 'advanced') {
    return SearchDepth.deep;
  }
  return _enumByName(SearchDepth.values, raw);
}

SearchTimeRange? parseTimeRange(Object? raw) {
  if (raw is String) {
    switch (raw.trim().toLowerCase()) {
      case 'd':
      case '24h':
        return SearchTimeRange.day;
      case 'w':
        return SearchTimeRange.week;
      case 'm':
        return SearchTimeRange.month;
      case 'y':
        return SearchTimeRange.year;
    }
  }
  return _enumByName(SearchTimeRange.values, raw);
}

SearchRoutingMode parseRoutingMode(Object? raw) {
  if (raw is String) {
    switch (raw.trim().toLowerCase()) {
      case 'free_only':
      case 'freeonly':
        return SearchRoutingMode.freeOnly;
      case 'byok_first':
      case 'byokfirst':
        return SearchRoutingMode.byokFirst;
    }
  }
  return _enumByName(SearchRoutingMode.values, raw) ?? SearchRoutingMode.auto;
}

String routingModeWireName(SearchRoutingMode mode) => switch (mode) {
      SearchRoutingMode.auto => 'auto',
      SearchRoutingMode.freeOnly => 'free_only',
      SearchRoutingMode.byokFirst => 'byok_first',
    };

/// Normalises a domain from user or model input: lower case, no scheme, no
/// path, no leading `www.` or `*.`.
String? normalizeDomain(String raw) {
  var value = raw.trim().toLowerCase();
  if (value.isEmpty) return null;
  if (value.contains('://')) {
    final uri = Uri.tryParse(value);
    value = uri?.host ?? value;
  }
  value = value.split('/').first.split('?').first;
  if (value.startsWith('*.')) value = value.substring(2);
  if (value.startsWith('www.')) value = value.substring(4);
  if (value.startsWith('-')) value = value.substring(1);
  if (!RegExp(r'^[a-z0-9.-]+\.[a-z0-9-]{2,}$').hasMatch(value)) return null;
  return value;
}

List<String>? _domainList(Object? raw) {
  final items = raw is List
      ? raw
      : raw is String
          ? raw.split(',')
          : const [];
  final domains = <String>[];
  for (final item in items) {
    if (item is! String) continue;
    final domain = normalizeDomain(item);
    if (domain != null && !domains.contains(domain)) domains.add(domain);
  }
  return domains.isEmpty ? null : List.unmodifiable(domains);
}

/// True when [host] is [domain] or a subdomain of it.
bool hostMatchesDomain(String host, String domain) {
  final h = host.toLowerCase();
  return h == domain || h.endsWith('.$domain');
}

class SearchRequest {
  SearchRequest({
    required String query,
    int maxResults = 5,
    this.searchDepth = SearchDepth.basic,
    this.includeContent = false,
    String? region,
    this.timeRange,
    List<String>? domainsAllow,
    List<String>? domainsBlock,
  })  : query = query.trim(),
        maxResults = maxResults.clamp(1, maxAllowedResults),
        region = _normalizeRegion(region),
        domainsAllow = domainsAllow == null ? null : _domainList(domainsAllow),
        domainsBlock = domainsBlock == null ? null : _domainList(domainsBlock);

  static const int maxAllowedResults = 20;

  final String query;
  final int maxResults;
  final SearchDepth searchDepth;
  final bool includeContent;

  /// Two-letter ISO 3166 country code in lower case (for example `de`, `us`).
  final String? region;
  final SearchTimeRange? timeRange;
  final List<String>? domainsAllow;
  final List<String>? domainsBlock;

  static String? _normalizeRegion(String? raw) {
    final value = raw?.trim().toLowerCase();
    if (value == null || value.isEmpty) return null;
    // Accept locale forms like "en-US" / "de_DE" by taking the country part.
    final parts = value.split(RegExp('[-_]'));
    final code = parts.length > 1 ? parts.last : parts.first;
    return RegExp(r'^[a-z]{2}$').hasMatch(code) ? code : null;
  }

  /// Builds a request from tool arguments chosen by a model. Unknown or
  /// malformed values fall back to defaults instead of failing the call.
  factory SearchRequest.fromToolArgs(
    Map<String, dynamic> args, {
    String? defaultRegion,
    bool defaultIncludeContent = false,
  }) {
    final rawMax = args['max_results'];
    final max = rawMax is num
        ? rawMax.toInt()
        : int.tryParse(rawMax?.toString() ?? '') ?? 5;
    final rawInclude = args['include_content'];
    return SearchRequest(
      query: (args['query'] as String?) ?? '',
      maxResults: max,
      searchDepth: parseSearchDepth(args['search_depth']) ?? SearchDepth.basic,
      includeContent: rawInclude is bool ? rawInclude : defaultIncludeContent,
      region: (args['region'] as String?) ?? defaultRegion,
      timeRange: parseTimeRange(args['time_range']),
      domainsAllow: _domainList(args['domains_allow']),
      domainsBlock: _domainList(args['domains_block']),
    );
  }

  bool allowsUrl(String url) {
    final host = Uri.tryParse(url)?.host;
    if (host == null || host.isEmpty) return false;
    final block = domainsBlock;
    if (block != null && block.any((d) => hostMatchesDomain(host, d))) {
      return false;
    }
    final allow = domainsAllow;
    if (allow != null && !allow.any((d) => hostMatchesDomain(host, d))) {
      return false;
    }
    return true;
  }

  /// The query with `site:` / `-site:` operators, for engines that have no
  /// structured domain filters (DuckDuckGo, SearXNG, Google SERP APIs).
  String queryWithSiteOperators() {
    final parts = <String>[query];
    final allow = domainsAllow;
    if (allow != null && allow.isNotEmpty) {
      parts.add(
        allow.length == 1
            ? 'site:${allow.first}'
            : '(${allow.map((d) => 'site:$d').join(' OR ')})',
      );
    }
    for (final domain in domainsBlock ?? const <String>[]) {
      parts.add('-site:$domain');
    }
    return parts.join(' ');
  }

  SearchRequest copyWith({
    String? query,
    int? maxResults,
    SearchDepth? searchDepth,
    bool? includeContent,
    String? region,
    SearchTimeRange? timeRange,
    List<String>? domainsAllow,
    List<String>? domainsBlock,
  }) =>
      SearchRequest(
        query: query ?? this.query,
        maxResults: maxResults ?? this.maxResults,
        searchDepth: searchDepth ?? this.searchDepth,
        includeContent: includeContent ?? this.includeContent,
        region: region ?? this.region,
        timeRange: timeRange ?? this.timeRange,
        domainsAllow: domainsAllow ?? this.domainsAllow,
        domainsBlock: domainsBlock ?? this.domainsBlock,
      );

  Map<String, dynamic> toJson() => {
        'query': query,
        'max_results': maxResults,
        'search_depth': searchDepth.name,
        'include_content': includeContent,
        if (region != null) 'region': region,
        if (timeRange != null) 'time_range': timeRange!.name,
        if (domainsAllow != null) 'domains_allow': domainsAllow,
        if (domainsBlock != null) 'domains_block': domainsBlock,
      };
}

class SearchResult {
  const SearchResult({
    required this.title,
    required this.url,
    required this.snippet,
    this.content,
    this.publishedDate,
    this.score,
  });

  final String title;
  final String url;
  final String snippet;

  /// Clean Markdown of the page, when it was fetched.
  final String? content;
  final String? publishedDate;
  final double? score;

  SearchResult copyWith({String? content, String? snippet, double? score}) =>
      SearchResult(
        title: title,
        url: url,
        snippet: snippet ?? this.snippet,
        content: content ?? this.content,
        publishedDate: publishedDate,
        score: score ?? this.score,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'url': url,
        'snippet': snippet,
        if (content != null) 'content': content,
        if (publishedDate != null) 'published_date': publishedDate,
        if (score != null) 'score': score,
      };

  factory SearchResult.fromJson(Map<String, dynamic> json) => SearchResult(
        title: json['title'] as String? ?? '',
        url: json['url'] as String? ?? '',
        snippet: json['snippet'] as String? ?? '',
        content: json['content'] as String?,
        publishedDate: json['published_date'] as String?,
        score: (json['score'] as num?)?.toDouble(),
      );
}

class SearchResponse {
  const SearchResponse({
    required this.provider,
    required this.results,
    required this.latencyMs,
    this.rawMetadata = const {},
  });

  /// Id of the provider that produced the results (for example `tavily`).
  final String provider;
  final List<SearchResult> results;
  final int latencyMs;

  /// Provider extras (answer boxes, request ids) and, from the router, the
  /// list of attempts made before this provider answered.
  final Map<String, dynamic> rawMetadata;

  SearchResponse copyWith({
    String? provider,
    List<SearchResult>? results,
    int? latencyMs,
    Map<String, dynamic>? rawMetadata,
  }) =>
      SearchResponse(
        provider: provider ?? this.provider,
        results: results ?? this.results,
        latencyMs: latencyMs ?? this.latencyMs,
        rawMetadata: rawMetadata ?? this.rawMetadata,
      );

  Map<String, dynamic> toJson() => {
        'provider': provider,
        'results': results.map((r) => r.toJson()).toList(),
        'latency_ms': latencyMs,
        'raw_metadata': rawMetadata,
      };
}

/// Per-provider runtime configuration: whether the user turned it on, its
/// key, an optional base URL (self-hosted or proxy) and provider extras such
/// as a Bright Data zone or a Browserbase project id.
class ProviderConfig {
  const ProviderConfig({
    required this.providerId,
    this.enabled = true,
    this.apiKey,
    this.baseUrl,
    this.extras = const {},
  });

  final String providerId;
  final bool enabled;
  final String? apiKey;
  final String? baseUrl;
  final Map<String, String> extras;

  bool get hasKey => apiKey != null && apiKey!.trim().isNotEmpty;

  String? extra(String key) {
    final value = extras[key]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  ProviderConfig copyWith({
    bool? enabled,
    String? apiKey,
    String? baseUrl,
    Map<String, String>? extras,
  }) =>
      ProviderConfig(
        providerId: providerId,
        enabled: enabled ?? this.enabled,
        apiKey: apiKey ?? this.apiKey,
        baseUrl: baseUrl ?? this.baseUrl,
        extras: extras ?? this.extras,
      );
}
