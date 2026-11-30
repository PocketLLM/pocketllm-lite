import '../../base.dart';
import '../../search_schema.dart';

/// Tavily search API (https://docs.tavily.com).
class TavilyProvider extends WebSearchProvider {
  TavilyProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'tavily',
    name: 'Tavily',
    tier: SearchTier.aiNative,
    priority: 10,
    blurb: 'Search built for AI agents, with page content and an answer.',
    keyEnvVar: 'TAVILY_API_KEY',
    keyRequired: true,
    hosts: ['api.tavily.com'],
    docsUrl:
        'https://docs.tavily.com/documentation/api-reference/endpoint/search',
    signupUrl: 'https://app.tavily.com',
    freeTierNote: 'Free plan: 1,000 searches a month',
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
    final country =
        request.region == null ? null : isoCountryNames[request.region];
    return {
      'query': request.query,
      'search_depth':
          request.searchDepth == SearchDepth.deep ? 'advanced' : 'basic',
      'max_results': request.maxResults,
      'include_answer': true,
      if (request.includeContent) 'include_raw_content': 'markdown',
      if (request.timeRange != null) 'time_range': request.timeRange!.name,
      if (request.domainsAllow != null) 'include_domains': request.domainsAllow,
      if (request.domainsBlock != null) 'exclude_domains': request.domainsBlock,
      if (country != null) ...{'topic': 'general', 'country': country},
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
        Uri.parse(config.baseUrl ?? 'https://api.tavily.com/search'),
        buildBody(request),
        headers: {'Authorization': 'Bearer ${config.apiKey!.trim()}'},
      ),
    );
    final results = tidyResults(
      asMapList(data['results']).map(
        (item) => SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: asString(item['content']),
          content: item['raw_content'] is String &&
                  (item['raw_content'] as String).trim().isNotEmpty
              ? item['raw_content'] as String
              : null,
          publishedDate: item['published_date'] as String?,
          score: asDouble(item['score']),
        ),
      ),
      limit: request.maxResults,
    );
    final answer = asString(data['answer']);
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {
        if (answer.isNotEmpty) 'answer': answer,
        if (data['request_id'] != null) 'request_id': data['request_id'],
      },
    );
  }
}
