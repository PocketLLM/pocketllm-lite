/// Chooses which search provider answers a query and falls back through the
/// rest when one fails.
///
/// Default (`auto`) order:
///   1. the person's preferred provider, if it is usable;
///   2. keyed AI-native search APIs (Tier 2) by priority;
///   3. keyed SERP APIs (Tier 3), then keyed enterprise scrapers (Tier 4);
///   4. self-hosted servers (SearXNG, a SearXNG MCP server);
///   5. keyless public fallbacks: DuckDuckGo, then arXiv for academic
///      queries, then Wikipedia.
///
/// `free_only` keeps steps 4–5. `byok_first` puts every keyed provider ahead
/// of the preferred provider when that one is free.
///
/// Auth errors (401/403), rate limits (429/402, DuckDuckGo's 202 block),
/// server errors and timeouts all move on to the next provider. Failures are
/// remembered for a while (a health cache) so later searches skip a provider
/// that is out of quota or unreachable, without blocking it forever.
library;

import 'dart:async';

import 'base.dart';
import 'mcp/mcp_search_provider.dart';
import 'providers/tier1_free/arxiv_provider.dart';
import 'search_schema.dart';
import 'search_settings.dart';

/// One provider in a routing plan.
class PlannedProvider {
  const PlannedProvider({
    required this.provider,
    required this.config,
    required this.reason,
    this.coolingDown = false,
    this.cooldownReason,
  });

  final WebSearchProvider provider;
  final ProviderConfig config;

  /// Why it is in this position ("Preferred", "Your key · Tier 2").
  final String reason;
  final bool coolingDown;
  final String? cooldownReason;

  String get id => provider.id;
  String get name => provider.info.name;
}

class SearchPlan {
  const SearchPlan(this.providers, {this.blockedReason});

  final List<PlannedProvider> providers;

  /// Set when web search is switched off in Privacy & Network.
  final String? blockedReason;

  bool get isEmpty => providers.isEmpty;

  PlannedProvider? get first => providers.isEmpty ? null : providers.first;

  /// Every host the plan may contact, in order.
  List<String> get hosts {
    final out = <String>[];
    for (final planned in providers) {
      for (final host in planned.provider.hostsFor(planned.config)) {
        if (!out.contains(host)) out.add(host);
      }
    }
    return out;
  }

  /// "Tavily → DuckDuckGo → Wikipedia".
  String describe({int max = 4}) {
    final names = providers.map((p) => p.name).toList();
    if (names.isEmpty) return 'No search provider is available';
    final shown = names.take(max).join(' → ');
    return names.length > max ? '$shown → +${names.length - max} more' : shown;
  }
}

/// One step of a routed search, kept for the UI and the model.
class SearchAttempt {
  const SearchAttempt({
    required this.providerId,
    required this.providerName,
    required this.outcome,
    this.message,
    this.latencyMs = 0,
  });

  final String providerId;
  final String providerName;

  /// `ok`, `empty`, `skipped`, or an error kind (`auth`, `rate_limit`, ...).
  final String outcome;
  final String? message;
  final int latencyMs;

  Map<String, dynamic> toJson() => {
        'provider': providerId,
        'name': providerName,
        'outcome': outcome,
        if (message != null) 'message': message,
        'latency_ms': latencyMs,
      };
}

/// Thrown when every provider failed or none is usable.
class SearchUnavailableError implements Exception {
  const SearchUnavailableError(this.message, this.attempts);

  final String message;
  final List<SearchAttempt> attempts;

  @override
  String toString() {
    if (attempts.isEmpty) return message;
    final detail = attempts
        .map((a) => '${a.providerName}: ${a.message ?? a.outcome}')
        .join('; ');
    return '$message ($detail)';
  }
}

class _Health {
  const _Health(this.until, this.reason, this.keyFingerprint);
  final DateTime until;
  final String reason;
  final int keyFingerprint;
}

/// Result of reading one page.
class FetchedPage {
  const FetchedPage({
    required this.url,
    required this.markdown,
    required this.extractorId,
    this.truncated = false,
  });

  final Uri url;
  final String markdown;
  final String extractorId;
  final bool truncated;
}

class SearchRouter {
  SearchRouter({
    required List<WebSearchProvider> providers,
    required List<ContentExtractor> extractors,
    required this.configSource,
    WebSearchProvider Function(McpServerConfig server)? mcpProviderFactory,
    DateTime Function()? clock,
    this.maxContentChars = 6000,
  })  : _providers = {for (final p in providers) p.id: p},
        _extractors = [...extractors]
          ..sort((a, b) => a.info.priority.compareTo(b.info.priority)),
        _mcpFactory = mcpProviderFactory,
        _clock = clock ?? DateTime.now {
    _subscription = configSource.changes.listen((_) {
      // A changed key or setting gets a clean slate.
      _health.clear();
      unawaited(refreshPlan());
    });
  }

  final Map<String, WebSearchProvider> _providers;
  final List<ContentExtractor> _extractors;
  final SearchConfigSource configSource;
  final WebSearchProvider Function(McpServerConfig server)? _mcpFactory;
  final DateTime Function() _clock;
  final int maxContentChars;
  final Map<String, _Health> _health = {};
  final Map<String, WebSearchProvider> _mcpProviders = {};
  StreamSubscription<void>? _subscription;

  SearchPlan _lastPlan = const SearchPlan([]);

  /// The plan from the most recent [refreshPlan], [plan] or [search]. Used
  /// where a synchronous answer is needed (the confirmation dialog text).
  SearchPlan get lastPlan => _lastPlan;

  List<WebSearchProvider> get providers => _providers.values.toList();
  List<ContentExtractor> get extractors => List.unmodifiable(_extractors);
  WebSearchProvider? provider(String id) => _providers[id] ?? _mcpProviders[id];

  void dispose() => _subscription?.cancel();

  List<String> _lastReaderHosts = const [];

  /// Hosts of the page readers [fetchPage] will try, in order, as of the
  /// last [refreshPlan].
  List<String> get lastReaderHosts => _lastReaderHosts;

  Future<SearchPlan> refreshPlan() async {
    final config = await configSource.load();
    _lastReaderHosts = [
      for (final (extractor, extractorConfig) in _extractorChain(config))
        ...(extractor.info.selfHosted
            ? [
                Uri.tryParse(extractorConfig.baseUrl ?? '')?.host ??
                    extractor.id
              ]
            : extractor.info.hosts),
    ];
    return _lastPlan = _buildPlan(config, null);
  }

  Future<SearchPlan> plan([SearchRequest? request]) async {
    final config = await configSource.load();
    return _lastPlan = _buildPlan(config, request);
  }

  // -------------------------------------------------------------------------
  // Configuration
  // -------------------------------------------------------------------------

  ProviderConfig configFor(ProviderInfo info, SearchRuntimeConfig runtime) {
    final settings = runtime.settings;
    final extras = <String, String>{
      for (final entry in info.extraEnvVars.entries)
        if (runtime.credential(entry.value) != null)
          entry.key: runtime.credential(entry.value)!,
      ...?settings.extras[info.id],
    };
    var baseUrl = settings.baseUrls[info.id]?.trim();
    if (baseUrl == null || baseUrl.isEmpty) {
      baseUrl = runtime.credential(info.baseUrlEnvVar);
    }
    if ((baseUrl == null || baseUrl.isEmpty) && info.id == 'searxng') {
      baseUrl = 'http://localhost:8080';
    }
    if ((baseUrl == null || baseUrl.isEmpty) && info.id == 'crawl4ai') {
      baseUrl = null; // Crawl4AI is only used once an address is set.
    }
    return ProviderConfig(
      providerId: info.id,
      enabled: settings.isEnabled(info.id, defaultEnabled: info.defaultEnabled),
      apiKey: runtime.credential(info.keyEnvVar),
      baseUrl: baseUrl,
      extras: extras,
    );
  }

  /// Whether the person deliberately set this up (a key, or an address for
  /// a self-hosted server, as opposed to the localhost default).
  bool _isUserConfigured(ProviderInfo info, SearchRuntimeConfig runtime) {
    if (info.keyRequired) return runtime.credential(info.keyEnvVar) != null;
    if (info.selfHosted) {
      final saved = runtime.settings.baseUrls[info.id]?.trim();
      return (saved != null && saved.isNotEmpty) ||
          runtime.credential(info.baseUrlEnvVar) != null;
    }
    return false;
  }

  void _syncMcpProviders(SearchRuntimeConfig runtime) {
    final factory = _mcpFactory;
    final wanted = {for (final s in runtime.mcpServers) s.providerId: s};
    _mcpProviders.removeWhere((id, _) => !wanted.containsKey(id));
    if (factory == null) return;
    for (final entry in wanted.entries) {
      final existing = _mcpProviders[entry.key];
      if (existing is McpSearchProvider &&
          existing.server.toJson().toString() ==
              entry.value.toJson().toString()) {
        continue;
      }
      _mcpProviders[entry.key] = factory(entry.value);
    }
  }

  // -------------------------------------------------------------------------
  // Planning
  // -------------------------------------------------------------------------

  int _fingerprint(ProviderConfig config) =>
      Object.hash(config.apiKey, config.baseUrl);

  _Health? _activeHealth(String id, ProviderConfig config) {
    final health = _health[id];
    if (health == null) return null;
    if (_clock().isAfter(health.until) ||
        health.keyFingerprint != _fingerprint(config)) {
      _health.remove(id);
      return null;
    }
    return health;
  }

  SearchPlan _buildPlan(SearchRuntimeConfig runtime, SearchRequest? request) {
    if (!runtime.webSearchAllowed) {
      return const SearchPlan(
        [],
        blockedReason: 'Web search is switched off in Privacy & Network.',
      );
    }
    _syncMcpProviders(runtime);
    final settings = runtime.settings;
    final mode = settings.routingMode;

    final candidates = <(WebSearchProvider, ProviderConfig)>[];
    for (final provider in [..._providers.values, ..._mcpProviders.values]) {
      final config = provider is McpSearchProvider
          ? ProviderConfig(
              providerId: provider.id,
              enabled: provider.server.enabled &&
                  !settings.disabled.contains(provider.id),
            )
          : configFor(provider.info, runtime);
      if (!config.enabled) continue;
      if (!provider.isConfigured(config)) continue;
      candidates.add((provider, config));
    }

    bool keyed(WebSearchProvider p) =>
        p.info.keyRequired ||
        p is McpSearchProvider && p.info.tier != SearchTier.free;
    bool selfHosted(WebSearchProvider p) =>
        p.info.selfHosted ||
        (p is McpSearchProvider && p.info.tier == SearchTier.free);
    bool keyless(WebSearchProvider p) => !keyed(p) && !selfHosted(p);

    int byTier((WebSearchProvider, ProviderConfig) a,
        (WebSearchProvider, ProviderConfig) b) {
      final tier = a.$1.info.tier.number.compareTo(b.$1.info.tier.number);
      return tier != 0
          ? tier
          : a.$1.info.priority.compareTo(b.$1.info.priority);
    }

    final keyedList = candidates.where((c) => keyed(c.$1)).toList()
      ..sort(byTier);
    final selfHostedList = candidates.where((c) => selfHosted(c.$1)).toList()
      // Servers the person set up go before the localhost default.
      ..sort((a, b) {
        final ua = _isUserConfigured(a.$1.info, runtime) ? 0 : 1;
        final ub = _isUserConfigured(b.$1.info, runtime) ? 0 : 1;
        return ua != ub ? ua.compareTo(ub) : byTier(a, b);
      });
    final general = <(WebSearchProvider, ProviderConfig)>[];
    final specialized = <(WebSearchProvider, ProviderConfig)>[];
    if (settings.keylessFallbacks) {
      for (final c in candidates.where((c) => keyless(c.$1))) {
        (c.$1.info.specialized ? specialized : general).add(c);
      }
    }
    general.sort(byTier);
    final academic =
        request != null && ArxivProvider.academicHint.hasMatch(request.query);
    specialized.sort((a, b) {
      // arXiv leads for academic questions, Wikipedia otherwise.
      int rank(WebSearchProvider p) => p.id == 'arxiv' ? (academic ? 0 : 2) : 1;
      return rank(a.$1).compareTo(rank(b.$1));
    });

    final ordered = <PlannedProvider>[];
    final seen = <String>{};
    void add((WebSearchProvider, ProviderConfig) c, String reason) {
      if (!seen.add(c.$1.id)) return;
      final health = _activeHealth(c.$1.id, c.$2);
      ordered.add(
        PlannedProvider(
          provider: c.$1,
          config: c.$2,
          reason: reason,
          coolingDown: health != null,
          cooldownReason: health?.reason,
        ),
      );
    }

    String tierReason(WebSearchProvider p) {
      if (p is McpSearchProvider) return 'MCP server';
      if (p.info.selfHosted) return 'Self-hosted';
      if (p.info.keyRequired) return 'Your key · Tier ${p.info.tier.number}';
      return 'Free fallback';
    }

    final preferredId = settings.preferredProvider;
    final preferred = preferredId == null
        ? null
        : candidates.where((c) => c.$1.id == preferredId).firstOrNull;

    switch (mode) {
      case SearchRoutingMode.freeOnly:
        if (preferred != null && !keyed(preferred.$1)) {
          add(preferred, 'Preferred');
        }
        for (final c in selfHostedList) {
          add(c, tierReason(c.$1));
        }
        for (final c in [...general, ...specialized]) {
          add(c, tierReason(c.$1));
        }
      case SearchRoutingMode.byokFirst:
        if (preferred != null && keyed(preferred.$1)) {
          add(preferred, 'Preferred');
        }
        for (final c in keyedList) {
          add(c, tierReason(c.$1));
        }
        if (preferred != null) add(preferred, 'Preferred');
        for (final c in [...selfHostedList, ...general, ...specialized]) {
          add(c, tierReason(c.$1));
        }
      case SearchRoutingMode.auto:
        if (preferred != null) add(preferred, 'Preferred');
        for (final c in [
          ...keyedList,
          ...selfHostedList,
          ...general,
          ...specialized,
        ]) {
          add(c, tierReason(c.$1));
        }
    }

    // Providers cooling down go last: tried only if everything else fails.
    final healthy = ordered.where((p) => !p.coolingDown).toList();
    final cooling = ordered.where((p) => p.coolingDown).toList();
    return SearchPlan([...healthy, ...cooling]);
  }

  // -------------------------------------------------------------------------
  // Searching
  // -------------------------------------------------------------------------

  void _remember(PlannedProvider planned, SearchProviderException error) {
    final now = _clock();
    final Duration? cooldown = switch (error) {
      RateLimitError(:final retryAfter) =>
        retryAfter ?? const Duration(seconds: 60),
      AuthError() => const Duration(minutes: 15),
      ProviderUnavailableError(:final transient) =>
        transient ? const Duration(seconds: 30) : const Duration(minutes: 10),
      InvalidResponseError() => const Duration(seconds: 60),
      _ => null,
    };
    if (cooldown == null) return;
    _health[planned.id] = _Health(
      now.add(cooldown),
      _describeError(error),
      _fingerprint(planned.config),
    );
  }

  static String _describeError(SearchProviderException error) =>
      switch (error) {
        AuthError() => 'Key rejected',
        RateLimitError() => 'Rate limited',
        ProviderUnavailableError() => 'Unavailable',
        InvalidResponseError() => 'Bad response',
        ProviderNotConfiguredError() => 'Not set up',
        SearchBlockedError() => 'Blocked by policy',
        _ => 'Failed',
      };

  /// Runs [request] through the plan, failing over on errors. With
  /// [onlyProvider], only that provider is tried (the Settings "Test"
  /// button).
  Future<SearchResponse> search(
    SearchRequest request, {
    String? onlyProvider,
  }) async {
    if (request.query.isEmpty) {
      throw const SearchUnavailableError('The search query is empty.', []);
    }
    final runtime = await configSource.load();
    final plan = _lastPlan = _buildPlan(runtime, request);
    if (plan.blockedReason != null) {
      throw SearchUnavailableError(plan.blockedReason!, const []);
    }
    var steps = plan.providers;
    if (onlyProvider != null) {
      steps = steps.where((p) => p.id == onlyProvider).toList();
      if (steps.isEmpty) {
        final provider = this.provider(onlyProvider);
        if (provider == null) {
          throw SearchUnavailableError(
              'Unknown provider $onlyProvider', const []);
        }
        final config = configFor(provider.info, runtime);
        steps = [
          PlannedProvider(provider: provider, config: config, reason: 'Test'),
        ];
      }
    }
    if (steps.isEmpty) {
      throw const SearchUnavailableError(
        'No web search provider is available. Add a key or turn on a free '
        'provider in Settings › Connectors.',
        [],
      );
    }

    final attempts = <SearchAttempt>[];
    SearchResponse? emptyResponse;
    for (final planned in steps) {
      final stopwatch = Stopwatch()..start();
      try {
        final response = await planned.provider.search(request, planned.config);
        final filtered =
            response.results.where((r) => request.allowsUrl(r.url));
        final results = filtered.take(request.maxResults).toList();
        attempts.add(
          SearchAttempt(
            providerId: planned.id,
            providerName: planned.name,
            outcome: results.isEmpty ? 'empty' : 'ok',
            latencyMs: stopwatch.elapsedMilliseconds,
          ),
        );
        _health.remove(planned.id);
        final shaped = response.copyWith(results: results);
        if (results.isEmpty) {
          emptyResponse ??= shaped;
          continue;
        }
        final enriched = request.includeContent
            ? await _enrich(shaped, request, runtime)
            : shaped;
        return enriched.copyWith(
          rawMetadata: {
            ...enriched.rawMetadata,
            'provider_name': planned.name,
            'attempts': attempts.map((a) => a.toJson()).toList(),
            'fallback_used': attempts.length > 1,
          },
        );
      } on SearchProviderException catch (error) {
        attempts.add(
          SearchAttempt(
            providerId: planned.id,
            providerName: planned.name,
            outcome: error.kind,
            message: error.message,
            latencyMs: stopwatch.elapsedMilliseconds,
          ),
        );
        _remember(planned, error);
      }
    }
    if (emptyResponse != null) {
      return emptyResponse.copyWith(
        rawMetadata: {
          ...emptyResponse.rawMetadata,
          'attempts': attempts.map((a) => a.toJson()).toList(),
          'fallback_used': attempts.length > 1,
        },
      );
    }
    _lastPlan = _buildPlan(runtime, request);
    throw SearchUnavailableError('Every search provider failed.', attempts);
  }

  // -------------------------------------------------------------------------
  // Content extraction
  // -------------------------------------------------------------------------

  List<(ContentExtractor, ProviderConfig)> _extractorChain(
    SearchRuntimeConfig runtime,
  ) {
    final chain = <(ContentExtractor, ProviderConfig)>[];
    for (final extractor in _extractors) {
      final config = configFor(extractor.info, runtime);
      if (!config.enabled || !extractor.isConfigured(config)) continue;
      if (extractor.info.keyless && !runtime.settings.keylessFallbacks) {
        continue;
      }
      if (_activeHealth(extractor.id, config) != null) continue;
      chain.add((extractor, config));
    }
    return chain;
  }

  String _clip(String text) {
    final trimmed = text.trim();
    if (trimmed.length <= maxContentChars) return trimmed;
    return '${trimmed.substring(0, maxContentChars)}\n\n…(truncated)';
  }

  /// Reads one page as Markdown with the first extractor that works:
  /// Crawl4AI (if set up), keyed readers, Jina Reader, and Browserbase as a
  /// last resort for pages that came back nearly empty.
  Future<FetchedPage> fetchPage(Uri url) async {
    final runtime = await configSource.load();
    if (!runtime.webSearchAllowed) {
      throw const SearchUnavailableError(
        'Web access is switched off in Privacy & Network.',
        [],
      );
    }
    if (!runtime.settings.allowsReadUrl(url)) {
      throw SearchUnavailableError(
        'Reading "${url.host}" is blocked by your Page Reader domain allowlist.',
        const [],
      );
    }
    return _fetchWith(url, _extractorChain(runtime));
  }

  /// Reads [url] with one specific reader (the Settings "Test" button).
  Future<FetchedPage> fetchPageWith(String extractorId, Uri url) async {
    final runtime = await configSource.load();
    final extractor = _extractors.where((e) => e.id == extractorId).firstOrNull;
    if (extractor == null) {
      throw SearchUnavailableError(
          'Unknown page reader $extractorId', const []);
    }
    final config = configFor(extractor.info, runtime);
    if (!extractor.isConfigured(config)) {
      throw SearchUnavailableError(
        '${extractor.info.name} needs a key or address first.',
        const [],
      );
    }
    return _fetchWith(url, [(extractor, config)]);
  }

  Future<FetchedPage> _fetchWith(
    Uri url,
    List<(ContentExtractor, ProviderConfig)> chain,
  ) async {
    final attempts = <SearchAttempt>[];
    String? thin;
    String? thinBy;
    for (final (extractor, config) in chain) {
      // The cloud browser is only worth it when lighter readers came back
      // empty or almost empty (client-side rendered pages).
      if (extractor.info.tier == SearchTier.browser &&
          thin != null &&
          thin.trim().length >= 400) {
        continue;
      }
      final stopwatch = Stopwatch()..start();
      try {
        final markdown = await extractor
            .extract(url, config)
            .timeout(const Duration(seconds: 25));
        attempts.add(
          SearchAttempt(
            providerId: extractor.id,
            providerName: extractor.info.name,
            outcome: 'ok',
            latencyMs: stopwatch.elapsedMilliseconds,
          ),
        );
        if (markdown.trim().length < 400) {
          thin = markdown;
          thinBy = extractor.id;
          continue;
        }
        return FetchedPage(
          url: url,
          markdown: _clip(markdown),
          extractorId: extractor.id,
          truncated: markdown.trim().length > maxContentChars,
        );
      } on SearchProviderException catch (error) {
        attempts.add(
          SearchAttempt(
            providerId: extractor.id,
            providerName: extractor.info.name,
            outcome: error.kind,
            message: error.message,
          ),
        );
        if (error is RateLimitError || error is AuthError) {
          _health[extractor.id] = _Health(
            _clock().add(
              error is RateLimitError
                  ? (error.retryAfter ?? const Duration(seconds: 60))
                  : const Duration(minutes: 15),
            ),
            _describeError(error),
            _fingerprint(config),
          );
        }
      } on TimeoutException {
        attempts.add(
          SearchAttempt(
            providerId: extractor.id,
            providerName: extractor.info.name,
            outcome: 'unavailable',
            message: 'Timed out',
          ),
        );
      }
    }
    if (thin != null && thin.trim().isNotEmpty) {
      return FetchedPage(url: url, markdown: _clip(thin), extractorId: thinBy!);
    }
    throw SearchUnavailableError(
      chain.isEmpty
          ? 'No page reader is available. Turn on Jina Reader or add one in '
              'Settings › Connectors.'
          : 'Could not read the page.',
      attempts,
    );
  }

  Future<SearchResponse> _enrich(
    SearchResponse response,
    SearchRequest request,
    SearchRuntimeConfig runtime,
  ) async {
    final chain = _extractorChain(runtime);
    final pages = runtime.settings.contentPages;
    var fetched = 0;
    final futures = <Future<SearchResult>>[];
    for (var i = 0; i < response.results.length; i++) {
      final result = response.results[i];
      if (result.content != null && result.content!.trim().isNotEmpty) {
        futures.add(
            Future.value(result.copyWith(content: _clip(result.content!))));
        continue;
      }
      if (fetched >= pages || chain.isEmpty) {
        futures.add(Future.value(result));
        continue;
      }
      fetched++;
      final uri = Uri.tryParse(result.url);
      if (uri == null) {
        futures.add(Future.value(result));
        continue;
      }
      futures.add(
        _fetchWith(uri, chain)
            .then((page) => result.copyWith(content: page.markdown))
            .catchError((Object _) => result),
      );
    }
    final results = await Future.wait(futures);
    return response.copyWith(
      results: results,
      rawMetadata: {
        ...response.rawMetadata,
        if (fetched > 0) 'pages_read': fetched,
      },
    );
  }

  // -------------------------------------------------------------------------
  // Model-facing text
  // -------------------------------------------------------------------------

  /// Plain text for the model. Result URLs come first in each block so the
  /// chat's source chips show the sites that were found.
  static String formatForModel(SearchResponse response, String query) {
    final buffer = StringBuffer();
    final name = response.rawMetadata['provider_name'] ?? response.provider;
    final answer = response.rawMetadata['answer'];
    if (answer is String && answer.trim().isNotEmpty) {
      buffer.writeln('Summary Answer: ${answer.trim()}\n');
    }
    if (response.results.isEmpty) {
      buffer.writeln('No results found for "$query" (searched with $name).');
      return buffer.toString();
    }
    buffer.writeln('Search Results for "$query" (via $name):');
    for (var i = 0; i < response.results.length; i++) {
      final r = response.results[i];
      buffer.writeln('[Source ${i + 1}] Title: ${r.title}');
      buffer.writeln('URL: ${r.url}');
      if (r.publishedDate != null) {
        buffer.writeln('Published: ${r.publishedDate}');
      }
      if (r.snippet.isNotEmpty) buffer.writeln('Snippet: ${r.snippet}');
      if (r.content != null && r.content!.trim().isNotEmpty) {
        buffer.writeln('Content:\n${r.content!.trim()}');
      }
      buffer.writeln();
    }
    final attempts = response.rawMetadata['attempts'];
    if (attempts is List && attempts.length > 1) {
      final skipped = attempts
          .whereType<Map>()
          .where((a) => a['outcome'] != 'ok')
          .map((a) => '${a['name']} (${a['outcome']})')
          .join(', ');
      if (skipped.isNotEmpty) {
        buffer.writeln('Fallback note: skipped $skipped.');
      }
    }
    return buffer.toString();
  }
}
