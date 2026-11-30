import '../../base.dart';
import '../../search_schema.dart';

/// Firecrawl `/v2/search` (https://docs.firecrawl.dev/api-reference/endpoint/search).
///
/// With `include_content` it asks Firecrawl to scrape each hit to Markdown
/// (`scrapeOptions.formats = ["markdown"]`, main content only).
class FirecrawlProvider extends WebSearchProvider {
  FirecrawlProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'firecrawl',
    name: 'Firecrawl',
    tier: SearchTier.aiNative,
    priority: 40,
    blurb: 'Search plus full-page Markdown scraping in one call.',
    keyEnvVar: 'FIRECRAWL_API_KEY',
    keyRequired: true,
    hosts: ['api.firecrawl.dev'],
    docsUrl: 'https://docs.firecrawl.dev/features/search',
    signupUrl: 'https://www.firecrawl.dev/app',
    freeTierNote: 'Free credits to start',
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
        'limit': request.maxResults,
        if (request.region != null) 'country': request.region!.toUpperCase(),
        if (googleTbs(request.timeRange) != null)
          'tbs': googleTbs(request.timeRange),
        // Firecrawl treats include and exclude as mutually exclusive.
        if (request.domainsAllow != null)
          'includeDomains': request.domainsAllow
        else if (request.domainsBlock != null)
          'excludeDomains': request.domainsBlock,
        if (request.includeContent)
          'scrapeOptions': {
            'formats': ['markdown'],
            'onlyMainContent': true,
          },
      };

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final decoded = asMap(
      await http.postJson(
        id,
        Uri.https('api.firecrawl.dev', '/v2/search'),
        buildBody(request),
        headers: {'Authorization': 'Bearer ${config.apiKey!.trim()}'},
      ),
    );
    if (decoded['success'] == false) {
      throw InvalidResponseError(
        id,
        asString(decoded['error']).isEmpty
            ? 'Search failed'
            : asString(decoded['error']),
      );
    }
    // v2 returns data.web[]; v1 returned data[] directly.
    final data = decoded['data'];
    final items =
        data is List ? asMapList(data) : asMapList(asMap(data)['web']);
    final results = tidyResults(
      items.map((item) {
        final metadata = asMap(item['metadata']);
        final markdown = asString(item['markdown']);
        return SearchResult(
          title: asString(item['title']).isNotEmpty
              ? asString(item['title'])
              : asString(metadata['title']),
          url: asString(item['url']),
          snippet: asString(item['description']).isNotEmpty
              ? asString(item['description'])
              : asString(metadata['description']),
          content: markdown.trim().isEmpty ? null : markdown,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {
        if (decoded['creditsUsed'] != null)
          'credits_used': decoded['creditsUsed'],
        if (decoded['warning'] != null) 'warning': decoded['warning'],
      },
    );
  }
}
