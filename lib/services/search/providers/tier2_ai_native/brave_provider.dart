import '../../base.dart';
import '../../search_schema.dart';

/// Brave Search API.
///
/// Basic searches use `/res/v1/web/search`. Deep searches, or searches that
/// want page content, use the agent-oriented `/res/v1/llm/context` endpoint,
/// which returns grounding snippets per URL; when that endpoint is not part
/// of the key's plan the adapter quietly falls back to web search.
class BraveProvider extends WebSearchProvider {
  BraveProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'brave',
    name: 'Brave Search',
    tier: SearchTier.aiNative,
    priority: 20,
    blurb: 'Independent web index, with an LLM context endpoint.',
    keyEnvVar: 'BRAVE_SEARCH_API_KEY',
    keyRequired: true,
    hosts: ['api.search.brave.com'],
    docsUrl: 'https://api-dashboard.search.brave.com/app/documentation',
    signupUrl: 'https://api-dashboard.search.brave.com',
    freeTierNote: 'Free credits each month',
    capabilities: ProviderCapabilities(
      content: true,
      region: true,
      timeRange: true,
      deep: true,
    ),
  );

  static const _host = 'api.search.brave.com';

  @override
  ProviderInfo get info => staticInfo;

  static String? freshness(SearchTimeRange? range) => switch (range) {
        SearchTimeRange.day => 'pd',
        SearchTimeRange.week => 'pw',
        SearchTimeRange.month => 'pm',
        SearchTimeRange.year => 'py',
        null => null,
      };

  Map<String, String> _common(SearchRequest request) => {
        'q': request.queryWithSiteOperators(),
        if (request.region != null) 'country': request.region!.toUpperCase(),
        if (freshness(request.timeRange) != null)
          'freshness': freshness(request.timeRange)!,
        'safesearch': 'moderate',
      };

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final headers = {
      'X-Subscription-Token': config.apiKey!.trim(),
      'Accept-Encoding': 'gzip',
    };
    final wantsContext =
        request.searchDepth == SearchDepth.deep || request.includeContent;
    if (wantsContext) {
      try {
        return await _llmContext(request, headers);
      } on SearchProviderException catch (error) {
        // 404/403 here usually means the plan has no LLM Context access.
        final planIssue = error is AuthError ||
            (error is ProviderUnavailableError && !error.transient);
        if (!planIssue) rethrow;
      }
    }
    return _webSearch(request, headers);
  }

  Future<SearchResponse> _webSearch(
    SearchRequest request,
    Map<String, String> headers,
  ) async {
    final data = asMap(
      await http.getJson(
        id,
        Uri.https(_host, '/res/v1/web/search', {
          ..._common(request),
          'count': '${request.maxResults}',
        }),
        headers: headers,
      ),
    );
    final web = asMap(data['web']);
    final results = tidyResults(
      asMapList(web['results']).map((item) {
        final extra = (item['extra_snippets'] as List?)?.whereType<String>();
        final snippet = [
          asString(item['description']),
          ...?extra?.take(2),
        ].where((s) => s.isNotEmpty).join(' … ');
        return SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: snippet,
          publishedDate: (item['page_age'] ?? item['age']) as String?,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: const {'endpoint': 'web/search'},
    );
  }

  Future<SearchResponse> _llmContext(
    SearchRequest request,
    Map<String, String> headers,
  ) async {
    final data = asMap(
      await http.getJson(
        id,
        Uri.https(_host, '/res/v1/llm/context', {
          ..._common(request),
          'count': '${request.maxResults.clamp(1, 50)}',
          'maximum_number_of_urls': '${request.maxResults}',
          'maximum_number_of_tokens': '8192',
        }),
        headers: headers,
      ),
    );
    final sources = asMap(data['sources']);
    final results = tidyResults(
      asMapList(asMap(data['grounding'])['generic']).map((item) {
        final url = asString(item['url']);
        final snippets = (item['snippets'] as List?)
                ?.whereType<String>()
                .where((s) => s.trim().isNotEmpty)
                .toList() ??
            const <String>[];
        final source = asMap(sources[url]);
        final age = source['age'];
        return SearchResult(
          title: asString(item['title']).isNotEmpty
              ? asString(item['title'])
              : asString(source['title']),
          url: url,
          snippet: snippets.isNotEmpty
              ? snippets.first
              : asString(source['snippet']),
          content: snippets.isEmpty ? null : snippets.join('\n\n'),
          publishedDate: age is List && age.isNotEmpty ? '${age.first}' : null,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: const {'endpoint': 'llm/context'},
    );
  }
}
