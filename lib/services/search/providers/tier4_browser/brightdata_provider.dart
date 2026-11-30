import 'dart:convert';

import '../../base.dart';
import '../../search_schema.dart';
import '../tier3_serp_grounding/serper_provider.dart' show parseGoogleSerp;

/// Bright Data SERP API through the Web Unlocker request endpoint
/// (https://docs.brightdata.com/scraping-automation/serp-api/introduction).
///
/// Needs an API key and the name of a SERP zone. The Google URL carries
/// `brd_json=1` so Bright Data returns parsed JSON instead of HTML.
class BrightDataProvider extends WebSearchProvider {
  BrightDataProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'brightdata',
    name: 'Bright Data SERP',
    tier: SearchTier.browser,
    priority: 10,
    blurb: 'Enterprise Google results that get past blocks.',
    keyEnvVar: 'BRIGHTDATA_API_KEY',
    extraEnvVars: {'zone': 'BRIGHTDATA_SERP_ZONE'},
    keyRequired: true,
    hosts: ['api.brightdata.com'],
    docsUrl:
        'https://docs.brightdata.com/scraping-automation/serp-api/introduction',
    signupUrl: 'https://brightdata.com/cp/start',
    capabilities: ProviderCapabilities(region: true, timeRange: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  @override
  bool isConfigured(ProviderConfig config) =>
      config.hasKey && config.extra('zone') != null;

  Uri googleUrl(SearchRequest request) =>
      Uri.https('www.google.com', '/search', {
        'q': request.queryWithSiteOperators(),
        'num': '${request.maxResults}',
        'hl': regionLocale(request.region)?.split('-').first ?? 'en',
        if (request.region != null) 'gl': request.region!,
        if (googleTbs(request.timeRange) != null)
          'tbs': googleTbs(request.timeRange)!,
        'brd_json': '1',
      });

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final decoded = await http.postJson(
      id,
      Uri.https('api.brightdata.com', '/request'),
      {
        'zone': config.extra('zone'),
        'url': googleUrl(request).toString(),
        'format': 'raw',
      },
      headers: {'Authorization': 'Bearer ${config.apiKey!.trim()}'},
    );
    var data = asMap(decoded);
    // format "json" wraps the page as {status_code, headers, body}.
    if (data['body'] is String) {
      try {
        data = asMap(jsonDecode(data['body'] as String));
      } on FormatException {
        throw InvalidResponseError(
            id, 'Zone returned HTML; enable parsed JSON');
      }
    }
    final organic = asMapList(data['organic']).isNotEmpty
        ? asMapList(data['organic'])
        : asMapList(data['results']);
    return SearchResponse(
      provider: id,
      results: parseGoogleSerp(
        organic: organic,
        knowledgeGraph: asMap(data['knowledge']),
        limit: request.maxResults,
      ),
      latencyMs: 0,
    );
  }
}
