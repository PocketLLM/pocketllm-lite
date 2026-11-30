import '../../base.dart';
import '../../search_schema.dart';

/// Self-hosted SearXNG metasearch (https://docs.searxng.org).
///
/// `GET {base}/search?q=...&format=json`. JSON output must be enabled in the
/// instance's `search.formats`; otherwise the server answers 403, which is
/// treated as "unavailable" (not an auth problem) so the router moves on.
class SearxngProvider extends WebSearchProvider {
  SearxngProvider(this.http, {super.delay, super.maxRetries = 0});

  final SearchHttp http;

  static const defaultBaseUrl = 'http://localhost:8080';

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'searxng',
    name: 'SearXNG',
    tier: SearchTier.free,
    priority: 10,
    blurb: 'Your own metasearch server. Private and free, no key.',
    baseUrlEnvVar: 'SEARXNG_BASE_URL',
    selfHosted: true,
    docsUrl: 'https://docs.searxng.org/dev/search_api.html',
    capabilities: ProviderCapabilities(region: true, timeRange: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  @override
  Duration timeoutFor(SearchRequest request) => const Duration(seconds: 10);

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final base = config.baseUrl ?? defaultBaseUrl;
    // SearXNG only knows day / month / year.
    final range = switch (request.timeRange) {
      SearchTimeRange.day => 'day',
      SearchTimeRange.week => 'month',
      SearchTimeRange.month => 'month',
      SearchTimeRange.year => 'year',
      null => null,
    };
    final uri = joinBase(base, '/search', {
      'q': request.queryWithSiteOperators(),
      'format': 'json',
      'pageno': '1',
      'safesearch': '1',
      'categories': config.extra('categories') ?? 'general',
      if (regionLocale(request.region) != null)
        'language': regionLocale(request.region)!,
      if (range != null) 'time_range': range,
    });
    final response = await http.get(id, uri, headers: {
      'Accept': 'application/json',
    });
    if (response.statusCode == 403) {
      throw ProviderUnavailableError(
        id,
        'JSON output is disabled on this SearXNG instance '
        '(add "json" to search.formats in settings.yml)',
        statusCode: 403,
        transient: false,
      );
    }
    final data = asMap(SearchHttp.decodeJsonOrThrow(id, response));
    final results = tidyResults(
      asMapList(data['results']).map(
        (item) => SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: asString(item['content']),
          publishedDate: item['publishedDate'] is String
              ? item['publishedDate'] as String
              : null,
          score: asDouble(item['score']),
        ),
      ),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {
        if (data['answers'] is List && (data['answers'] as List).isNotEmpty)
          'answers': data['answers'],
        if (data['unresponsive_engines'] is List)
          'unresponsive_engines': data['unresponsive_engines'],
      },
    );
  }
}
