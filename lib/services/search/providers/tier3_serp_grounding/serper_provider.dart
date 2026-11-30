import '../../base.dart';
import '../../search_schema.dart';

/// Shared parsing for Google-style SERP payloads (Serper, SerpApi, Bright
/// Data): organic results first, with the answer box and knowledge graph
/// kept in metadata and promoted to a first result when they carry a link.
List<SearchResult> parseGoogleSerp({
  required List<Map<String, dynamic>> organic,
  Map<String, dynamic> answerBox = const {},
  Map<String, dynamic> knowledgeGraph = const {},
  required int limit,
}) {
  final results = <SearchResult>[];
  final answerLink = asString(answerBox['link']);
  final answerText = [
    asString(answerBox['answer']),
    asString(answerBox['snippet']),
  ].where((s) => s.isNotEmpty).join(' — ');
  if (answerLink.isNotEmpty && answerText.isNotEmpty) {
    results.add(
      SearchResult(
        title: asString(answerBox['title']).isEmpty
            ? 'Answer'
            : asString(answerBox['title']),
        url: answerLink,
        snippet: answerText,
      ),
    );
  }
  for (final item in organic) {
    results.add(
      SearchResult(
        title: asString(item['title']),
        url: asString(item['link']).isNotEmpty
            ? asString(item['link'])
            : asString(item['url']),
        snippet: asString(item['snippet']).isNotEmpty
            ? asString(item['snippet'])
            : asString(item['description']),
        publishedDate: item['date'] as String?,
        score: null,
      ),
    );
  }
  final kgLink = asString(knowledgeGraph['descriptionLink']).isNotEmpty
      ? asString(knowledgeGraph['descriptionLink'])
      : asString(knowledgeGraph['website']);
  final kgText = asString(knowledgeGraph['description']);
  if (kgLink.isNotEmpty && kgText.isNotEmpty) {
    results.add(
      SearchResult(
        title: asString(knowledgeGraph['title']),
        url: kgLink,
        snippet: kgText,
      ),
    );
  }
  return tidyResults(results, limit: limit);
}

/// Serper Google SERP API (https://serper.dev).
class SerperProvider extends WebSearchProvider {
  SerperProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'serper',
    name: 'Serper',
    tier: SearchTier.serpGrounding,
    priority: 10,
    blurb: 'Fast, low-cost Google results.',
    keyEnvVar: 'SERPER_API_KEY',
    keyRequired: true,
    hosts: ['google.serper.dev'],
    docsUrl: 'https://serper.dev/',
    signupUrl: 'https://serper.dev/signup',
    freeTierNote: '2,500 free queries',
    capabilities: ProviderCapabilities(region: true, timeRange: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  Map<String, dynamic> buildBody(SearchRequest request) => {
        'q': request.queryWithSiteOperators(),
        'num': request.maxResults,
        if (request.region != null) 'gl': request.region,
        if (googleTbs(request.timeRange) != null)
          'tbs': googleTbs(request.timeRange),
      };

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final data = asMap(
      await http.postJson(
        id,
        Uri.https('google.serper.dev', '/search'),
        buildBody(request),
        headers: {'X-API-KEY': config.apiKey!.trim()},
      ),
    );
    final answerBox = asMap(data['answerBox']);
    final knowledgeGraph = asMap(data['knowledgeGraph']);
    return SearchResponse(
      provider: id,
      results: parseGoogleSerp(
        organic: asMapList(data['organic']),
        answerBox: answerBox,
        knowledgeGraph: knowledgeGraph,
        limit: request.maxResults,
      ),
      latencyMs: 0,
      rawMetadata: {
        if (answerBox.isNotEmpty) 'answer_box': answerBox,
        if (knowledgeGraph.isNotEmpty) 'knowledge_graph': knowledgeGraph,
      },
    );
  }
}
