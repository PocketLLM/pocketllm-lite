import '../../base.dart';
import '../../search_schema.dart';

/// Exa neural search (https://docs.exa.ai/reference/search).
class ExaProvider extends WebSearchProvider {
  ExaProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'exa',
    name: 'Exa',
    tier: SearchTier.aiNative,
    priority: 30,
    blurb: 'Meaning-based search with page text and highlights.',
    keyEnvVar: 'EXA_API_KEY',
    keyRequired: true,
    hosts: ['api.exa.ai'],
    docsUrl: 'https://docs.exa.ai/reference/search',
    signupUrl: 'https://dashboard.exa.ai',
    freeTierNote: 'Free starter credits',
    capabilities: ProviderCapabilities(
      content: true,
      domainFilters: true,
      region: true,
      timeRange: true,
      deep: true,
    ),
  );

  static const int maxTextChars = 6000;

  @override
  ProviderInfo get info => staticInfo;

  Map<String, dynamic> buildBody(SearchRequest request) => {
        'query': request.query,
        'numResults': request.maxResults,
        'type': request.searchDepth == SearchDepth.deep ? 'deep' : 'auto',
        if (request.domainsAllow != null)
          'includeDomains': request.domainsAllow,
        if (request.domainsBlock != null)
          'excludeDomains': request.domainsBlock,
        if (startDateFor(request.timeRange) != null)
          'startPublishedDate': startDateFor(request.timeRange),
        if (request.region != null)
          'userLocation': request.region!.toUpperCase(),
        'contents': {
          'highlights': true,
          if (request.includeContent) 'text': {'maxCharacters': maxTextChars},
        },
      };

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final data = asMap(
      await http.postJson(
        id,
        Uri.https('api.exa.ai', '/search'),
        buildBody(request),
        headers: {'x-api-key': config.apiKey!.trim()},
      ),
    );
    final results = tidyResults(
      asMapList(data['results']).map((item) {
        final highlights =
            (item['highlights'] as List?)?.whereType<String>().toList() ??
                const <String>[];
        final text = asString(item['text']);
        final summary = asString(item['summary']);
        final snippet = highlights.isNotEmpty
            ? highlights.join(' … ')
            : summary.isNotEmpty
                ? summary
                : (text.length > 300 ? '${text.substring(0, 297)}...' : text);
        return SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: snippet,
          content: text.trim().isEmpty ? null : text,
          publishedDate: item['publishedDate'] as String?,
          score: asDouble(item['score']),
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {
        if (data['requestId'] != null) 'request_id': data['requestId'],
        if (data['resolvedSearchType'] != null)
          'search_type': data['resolvedSearchType'],
      },
    );
  }
}
