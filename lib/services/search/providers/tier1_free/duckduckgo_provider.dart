import '../../base.dart';
import '../../search_schema.dart';

/// Keyless DuckDuckGo fallback.
///
/// Dart has no `ddgs` client, so this does what that library does: it posts
/// the query to the HTML endpoint and parses the result list. When DuckDuckGo
/// throttles automated traffic it answers HTTP 202 with an "anomaly" page (or
/// 429); both raise [RateLimitError] at once so the router falls through
/// without hammering the service. If the HTML page parses to nothing, the
/// Instant Answer API is tried for an abstract and related topics.
class DuckDuckGoProvider extends WebSearchProvider {
  DuckDuckGoProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'duckduckgo',
    name: 'DuckDuckGo',
    tier: SearchTier.free,
    priority: 20,
    blurb: 'Works with no key. Rate limited when used heavily.',
    hosts: ['html.duckduckgo.com', 'api.duckduckgo.com'],
    docsUrl: 'https://duckduckgo.com/duckduckgo-help-pages/',
    capabilities: ProviderCapabilities(region: true, timeRange: true),
  );

  /// DuckDuckGo serves the lightweight HTML page to normal browsers only.
  static const _browserAgent = 'Mozilla/5.0 (Linux; Android 14; Mobile) '
      'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Mobile Safari/537.36';

  @override
  ProviderInfo get info => staticInfo;

  static String regionParam(String? region) {
    final locale = regionLocale(region);
    if (locale == null) return 'wt-wt';
    final parts = locale.toLowerCase().split('-');
    final country = parts[1] == 'gb' ? 'uk' : parts[1];
    return '$country-${parts[0]}';
  }

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final form = <String, String>{
      'q': request.queryWithSiteOperators(),
      'kl': regionParam(request.region),
      'b': '',
      if (request.timeRange != null) 'df': request.timeRange!.name[0],
    };
    final response = await http.post(
      id,
      Uri.parse('https://html.duckduckgo.com/html/'),
      formBody: Uri(queryParameters: form).query,
      headers: {
        'User-Agent': _browserAgent,
        'Accept': 'text/html',
        'Referer': 'https://html.duckduckgo.com/',
      },
    );
    final body = response.body;
    if (response.statusCode == 202 || isBlockPage(body)) {
      throw RateLimitError(
        id,
        'DuckDuckGo is throttling automated searches right now',
        statusCode: response.statusCode,
      );
    }
    SearchHttp.throwForStatus(id, response);

    var results = parseHtmlResults(body, limit: request.maxResults);
    var source = 'html';
    if (results.isEmpty) {
      results = await _instantAnswers(request);
      source = 'instant_answer';
    }
    return SearchResponse(
      provider: id,
      results: results,
      latencyMs: 0,
      rawMetadata: {'source': source},
    );
  }

  static bool isBlockPage(String body) =>
      body.contains('anomaly-modal') ||
      body.contains('anomaly.js') ||
      body.contains('bots use DuckDuckGo too');

  /// Parses `html.duckduckgo.com/html` markup. Ads (`result--ad`) are skipped
  /// and the `/l/?uddg=` redirect is unwrapped to the real URL.
  static List<SearchResult> parseHtmlResults(String html, {int limit = 10}) {
    final out = <SearchResult>[];
    final blocks = html.split(RegExp(r'<div[^>]+class="[^"]*?\bresult\b'));
    final link = RegExp(
      r'<a[^>]+class="[^"]*result__a[^"]*"[^>]*href="([^"]+)"[^>]*>([\s\S]*?)</a>',
    );
    final snippet = RegExp(
      r'class="[^"]*result__snippet[^"]*"[^>]*>([\s\S]*?)</(?:a|div|td)>',
    );
    for (final block in blocks.skip(1)) {
      final head = block.length > 120 ? block.substring(0, 120) : block;
      if (head.contains('result--ad') || head.startsWith('--ad')) continue;
      final linkMatch = link.firstMatch(block);
      if (linkMatch == null) continue;
      final url = unwrapRedirect(linkMatch.group(1)!);
      if (url == null) continue;
      out.add(
        SearchResult(
          title: linkMatch.group(2)!,
          url: url,
          snippet: snippet.firstMatch(block)?.group(1) ?? '',
        ),
      );
    }
    return tidyResults(out, limit: limit);
  }

  static String? unwrapRedirect(String raw) {
    var href = raw.replaceAll('&amp;', '&');
    if (href.startsWith('//')) href = 'https:$href';
    final uri = Uri.tryParse(href);
    if (uri == null) return null;
    if (uri.host.endsWith('duckduckgo.com')) {
      if (uri.path.startsWith('/y.js')) return null; // ad click tracker
      final target = uri.queryParameters['uddg'];
      return target == null || target.isEmpty ? null : target;
    }
    return uri.hasScheme ? href : null;
  }

  Future<List<SearchResult>> _instantAnswers(SearchRequest request) async {
    final data = asMap(
      await http.getJson(
        id,
        Uri.https('api.duckduckgo.com', '/', {
          'q': request.query,
          'format': 'json',
          'no_html': '1',
          'skip_disambig': '1',
          't': 'pocketllm',
        }),
      ),
    );
    final out = <SearchResult>[];
    final abstractText = asString(data['AbstractText']);
    final abstractUrl = asString(data['AbstractURL']);
    if (abstractText.isNotEmpty && abstractUrl.isNotEmpty) {
      out.add(
        SearchResult(
          title: asString(data['Heading']),
          url: abstractUrl,
          snippet: abstractText,
        ),
      );
    }
    void addTopics(List<Map<String, dynamic>> topics) {
      for (final topic in topics) {
        if (topic['Topics'] is List) {
          addTopics(asMapList(topic['Topics']));
          continue;
        }
        final text = asString(topic['Text']);
        final url = asString(topic['FirstURL']);
        if (text.isEmpty || url.isEmpty) continue;
        final dash = text.indexOf(' - ');
        out.add(
          SearchResult(
            title: dash > 0 ? text.substring(0, dash) : text,
            url: url,
            snippet: text,
          ),
        );
      }
    }

    addTopics(asMapList(data['Results']));
    addTopics(asMapList(data['RelatedTopics']));
    return tidyResults(out, limit: request.maxResults);
  }
}
