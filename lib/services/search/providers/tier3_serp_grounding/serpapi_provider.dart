import '../../base.dart';
import '../../search_schema.dart';
import 'serper_provider.dart' show parseGoogleSerp;

/// SerpApi Google engine (https://serpapi.com/search-api).
class SerpApiProvider extends WebSearchProvider {
  SerpApiProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'serpapi',
    name: 'SerpApi',
    tier: SearchTier.serpGrounding,
    priority: 20,
    blurb: 'Structured Google results with answer boxes.',
    keyEnvVar: 'SERPAPI_API_KEY',
    keyRequired: true,
    hosts: ['serpapi.com'],
    docsUrl: 'https://serpapi.com/search-api',
    signupUrl: 'https://serpapi.com/users/sign_up',
    freeTierNote: 'Free plan: 100 searches a month',
    capabilities: ProviderCapabilities(region: true, timeRange: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  Map<String, String> buildQuery(SearchRequest request, String apiKey) => {
        'engine': 'google',
        'q': request.queryWithSiteOperators(),
        'api_key': apiKey,
        'num': '${request.maxResults}',
        if (request.region != null) 'gl': request.region!,
        if (googleTbs(request.timeRange) != null)
          'tbs': googleTbs(request.timeRange)!,
        'output': 'json',
      };

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final data = asMap(
      await http.getJson(
        id,
        Uri.https(
          'serpapi.com',
          '/search.json',
          buildQuery(request, config.apiKey!.trim()),
        ),
      ),
    );
    final error = asString(data['error']);
    if (error.isNotEmpty) {
      final lower = error.toLowerCase();
      if (lower.contains('api key') || lower.contains('invalid key')) {
        throw AuthError(id, error);
      }
      if (lower.contains('run out') || lower.contains('limit')) {
        throw RateLimitError(id, error);
      }
      // "Google hasn't returned any results" is a normal empty answer.
      if (!lower.contains('returned any results')) {
        throw InvalidResponseError(id, error);
      }
    }
    final answerBox = asMap(data['answer_box']);
    final knowledgeGraph = asMap(data['knowledge_graph']);
    return SearchResponse(
      provider: id,
      results: parseGoogleSerp(
        organic: asMapList(data['organic_results']),
        answerBox: answerBox,
        knowledgeGraph: {
          ...knowledgeGraph,
          if (knowledgeGraph['source'] is Map)
            'descriptionLink': asMap(knowledgeGraph['source'])['link'],
        },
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
