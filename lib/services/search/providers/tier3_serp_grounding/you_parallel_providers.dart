import '../../base.dart';
import '../../search_schema.dart';

/// You.com Search API (https://you.com/docs/api-reference/search/v1-search).
class YouSearchProvider extends WebSearchProvider {
  YouSearchProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'you',
    name: 'You.com',
    tier: SearchTier.serpGrounding,
    priority: 40,
    blurb: 'Web results with LLM-ready snippets and page Markdown.',
    keyEnvVar: 'YDC_API_KEY',
    keyRequired: true,
    hosts: ['ydc-index.io'],
    docsUrl: 'https://you.com/docs/api-reference/search/v1-search',
    signupUrl: 'https://you.com/platform',
    capabilities: ProviderCapabilities(
      content: true,
      domainFilters: true,
      region: true,
      timeRange: true,
    ),
  );

  @override
  ProviderInfo get info => staticInfo;

  Map<String, dynamic> buildBody(SearchRequest request) => {
        'query': request.query,
        'count': request.maxResults,
        if (request.timeRange != null) 'freshness': request.timeRange!.name,
        if (request.region != null) 'country': request.region!.toUpperCase(),
        if (request.domainsAllow != null)
          'include_domains': request.domainsAllow,
        if (request.domainsBlock != null)
          'exclude_domains': request.domainsBlock,
        if (request.includeContent)
          'extraction': {
            'extraction_mode': 'full_page',
            'extraction_formats': ['markdown'],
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
        Uri.https('ydc-index.io', '/v1/search'),
        buildBody(request),
        headers: {'X-API-Key': config.apiKey!.trim()},
      ),
    );
    final web = asMapList(asMap(data['results'])['web']);
    final results = tidyResults(
      web.map((item) {
        final snippets =
            (item['snippets'] as List?)?.whereType<String>().toList() ??
                const <String>[];
        final contents = item['contents'];
        String? markdown;
        if (contents is Map) {
          final value = contents['markdown'];
          if (value is String && value.trim().isNotEmpty) markdown = value;
        }
        return SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: asString(item['description']).isNotEmpty
              ? asString(item['description'])
              : snippets.join(' … '),
          content:
              markdown ?? (snippets.isEmpty ? null : snippets.join('\n\n')),
          publishedDate: item['page_age'] as String?,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(provider: id, results: results, latencyMs: 0);
  }
}

/// Parallel Search API (https://docs.parallel.ai/api-reference/search-beta/search).
/// Returns ranked URLs with Markdown excerpts written for LLMs.
class ParallelSearchProvider extends WebSearchProvider {
  ParallelSearchProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'parallel',
    name: 'Parallel',
    tier: SearchTier.serpGrounding,
    priority: 50,
    blurb: 'Objective-driven search with LLM-ready excerpts.',
    keyEnvVar: 'PARALLEL_API_KEY',
    keyRequired: true,
    hosts: ['api.parallel.ai'],
    docsUrl: 'https://docs.parallel.ai/api-reference/search-beta/search',
    signupUrl: 'https://platform.parallel.ai',
    capabilities: ProviderCapabilities(
      content: true,
      domainFilters: true,
      region: true,
      timeRange: true,
      deep: true,
    ),
  );

  @override
  ProviderInfo get info => staticInfo;

  Map<String, dynamic> buildBody(SearchRequest request) {
    final after = startDateFor(request.timeRange);
    final sourcePolicy = {
      if (request.domainsAllow != null) 'include_domains': request.domainsAllow,
      if (request.domainsBlock != null) 'exclude_domains': request.domainsBlock,
      if (after != null) 'after_date': after.substring(0, 10),
    };
    return {
      'objective': request.query,
      'search_queries': [request.query],
      'mode': request.searchDepth == SearchDepth.deep ? 'advanced' : 'fast',
      'max_chars_total': request.includeContent ? 24000 : 6000,
      'advanced_settings': {
        'max_results': request.maxResults,
        if (request.region != null) 'location': request.region!.toUpperCase(),
        if (sourcePolicy.isNotEmpty) 'source_policy': sourcePolicy,
      },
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
        Uri.https('api.parallel.ai', '/v1/search'),
        buildBody(request),
        headers: {'x-api-key': config.apiKey!.trim()},
      ),
    );
    final results = tidyResults(
      asMapList(data['results']).map((item) {
        final excerpts =
            (item['excerpts'] as List?)?.whereType<String>().toList() ??
                const <String>[];
        final first = excerpts.isEmpty ? '' : excerpts.first;
        return SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: first.length > 400 ? '${first.substring(0, 397)}...' : first,
          content: excerpts.isEmpty ? null : excerpts.join('\n\n'),
          publishedDate: item['publish_date'] as String?,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {
        if (data['search_id'] != null) 'search_id': data['search_id']
      },
    );
  }
}
