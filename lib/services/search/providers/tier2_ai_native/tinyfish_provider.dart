import '../../base.dart';
import '../../search_schema.dart';

/// TinyFish TinySearch (https://docs.tinyfish.ai/tinysearch.md).
///
/// Free plan, but every request needs an `X-API-Key`, so it sits with the
/// keyed providers.
class TinyFishSearchProvider extends WebSearchProvider {
  TinyFishSearchProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'tinyfish',
    name: 'TinyFish',
    tier: SearchTier.aiNative,
    priority: 60,
    blurb: 'Free live search and page fetch. Needs a free key.',
    keyEnvVar: 'TINYFISH_API_KEY',
    keyRequired: true,
    hosts: ['api.search.tinyfish.ai', 'api.fetch.tinyfish.ai'],
    docsUrl: 'https://docs.tinyfish.ai/tinysearch.md',
    signupUrl: 'https://www.tinyfish.ai',
    freeTierNote: 'Free: 30 searches/min, 500/hour',
    capabilities: ProviderCapabilities(timeRange: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  static int? recencyMinutes(SearchTimeRange? range) => switch (range) {
        SearchTimeRange.day => 60 * 24,
        SearchTimeRange.week => 60 * 24 * 7,
        SearchTimeRange.month => 60 * 24 * 31,
        SearchTimeRange.year => 60 * 24 * 365,
        null => null,
      };

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final recency = recencyMinutes(request.timeRange);
    final data = asMap(
      await http.getJson(
        id,
        Uri.https('api.search.tinyfish.ai', '/', {
          'query': request.queryWithSiteOperators(),
          if (recency != null) 'recency_minutes': '$recency',
        }),
        headers: {'X-API-Key': config.apiKey!.trim()},
      ),
    );
    final results = tidyResults(
      asMapList(data['results']).map(
        (item) => SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: asString(item['snippet']),
        ),
      ),
      limit: request.maxResults,
    );
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {
        if (data['total_results'] != null)
          'total_results': data['total_results'],
      },
    );
  }
}

/// TinyFish TinyFetch: any URL to Markdown (https://docs.tinyfish.ai/tinyfetch.md).
class TinyFishFetchExtractor extends ContentExtractor {
  TinyFishFetchExtractor(this.http);

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'tinyfish_fetch',
    name: 'TinyFish Fetch',
    tier: SearchTier.aiNative,
    priority: 61,
    blurb: 'Reads pages as Markdown with your TinyFish key.',
    keyEnvVar: 'TINYFISH_API_KEY',
    keyRequired: true,
    hosts: ['api.fetch.tinyfish.ai'],
    docsUrl: 'https://docs.tinyfish.ai/tinyfetch.md',
    freeTierNote: 'Free: 150 pages/min, 1,000/day',
    capabilities: ProviderCapabilities(content: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  @override
  Future<String> extract(Uri url, ProviderConfig config) async {
    final data = asMap(
      await http.postJson(
        id,
        Uri.https('api.fetch.tinyfish.ai', '/'),
        {
          'urls': [url.toString()],
          'format': 'markdown',
        },
        headers: {'X-API-Key': config.apiKey!.trim()},
        infoSent: 'Address of the page to read',
      ),
    );
    final results = asMapList(data['results']);
    final text = results.isEmpty ? '' : asString(results.first['text']);
    if (text.trim().isEmpty) {
      final errors = asMapList(data['errors']);
      throw InvalidResponseError(
        id,
        errors.isEmpty
            ? 'No content returned'
            : asString(errors.first['error'] ?? errors.first['message']),
      );
    }
    return text;
  }
}
