import '../../base.dart';
import '../../search_schema.dart';

/// Perplexity Search API (https://docs.perplexity.ai/docs/search/quickstart).
/// Returns ranked results with extracted page text.
class PerplexityProvider extends WebSearchProvider {
  PerplexityProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'perplexity',
    name: 'Perplexity Search',
    tier: SearchTier.serpGrounding,
    priority: 30,
    blurb: 'Ranked results with extracted page text.',
    keyEnvVar: 'PERPLEXITY_API_KEY',
    keyRequired: true,
    hosts: ['api.perplexity.ai'],
    docsUrl: 'https://docs.perplexity.ai/docs/search/quickstart',
    signupUrl: 'https://www.perplexity.ai/account/api',
    capabilities: ProviderCapabilities(
      content: true,
      domainFilters: true,
      region: true,
      timeRange: true,
    ),
  );

  @override
  ProviderInfo get info => staticInfo;

  Map<String, dynamic> buildBody(SearchRequest request) {
    // Perplexity takes one domain list; a leading "-" excludes a domain.
    final domainFilter = [
      ...?request.domainsAllow,
      ...?request.domainsBlock?.map((d) => '-$d'),
    ];
    return {
      'query': request.query,
      'max_results': request.maxResults.clamp(1, 20),
      'max_tokens_per_page': request.includeContent ? 2048 : 512,
      if (request.region != null) 'country': request.region!.toUpperCase(),
      if (request.timeRange != null)
        'search_recency_filter': request.timeRange!.name,
      if (domainFilter.isNotEmpty) 'search_domain_filter': domainFilter,
    };
  }

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final data = asMap(
      await http.postJson(
        id,
        Uri.https('api.perplexity.ai', '/search'),
        buildBody(request),
        headers: {'Authorization': 'Bearer ${config.apiKey!.trim()}'},
      ),
    );
    final results = tidyResults(
      asMapList(data['results']).map((item) {
        final text = asString(item['snippet']);
        return SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: text.length > 400 ? '${text.substring(0, 397)}...' : text,
          content:
              request.includeContent && text.trim().isNotEmpty ? text : null,
          publishedDate: (item['date'] ?? item['last_updated']) as String?,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {if (data['id'] != null) 'request_id': data['id']},
    );
  }
}
