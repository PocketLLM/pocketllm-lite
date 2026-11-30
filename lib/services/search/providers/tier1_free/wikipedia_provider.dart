import '../../base.dart';
import '../../search_schema.dart';

/// Wikipedia full-text search via the MediaWiki REST API. Keyless.
///
/// Used both as the `wikipedia_search` tool and as a late fallback in the
/// general chain for factual questions.
class WikipediaProvider extends WebSearchProvider {
  WikipediaProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'wikipedia',
    name: 'Wikipedia',
    tier: SearchTier.free,
    priority: 40,
    blurb: 'Encyclopedia articles for factual questions. No key.',
    hosts: ['wikipedia.org'],
    docsUrl: 'https://www.mediawiki.org/wiki/API:REST_API',
    capabilities: ProviderCapabilities(content: true),
    specialized: true,
  );

  static const int maxContentChars = 6000;

  @override
  ProviderInfo get info => staticInfo;

  /// Wikipedia edition to search: the `language` extra, the request's region
  /// language, or English.
  String languageFor(SearchRequest request, ProviderConfig config) {
    final configured = config.extra('language');
    if (configured != null && RegExp(r'^[a-z-]{2,12}$').hasMatch(configured)) {
      return configured;
    }
    final locale = regionLocale(request.region);
    return locale?.split('-').first ?? 'en';
  }

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final lang = languageFor(request, config);
    final host = '$lang.wikipedia.org';
    final data = asMap(
      await http.getJson(
        id,
        Uri.https(host, '/w/rest.php/v1/search/page', {
          'q': request.query,
          'limit': '${request.maxResults}',
        }),
      ),
    );
    final pages = asMapList(data['pages']);
    final results = <SearchResult>[];
    for (final page in pages) {
      final key = asString(page['key']);
      if (key.isEmpty) continue;
      final description = asString(page['description']);
      final excerpt = cleanText(asString(page['excerpt']));
      results.add(
        SearchResult(
          title: asString(page['title']),
          url: 'https://$host/wiki/${Uri.encodeComponent(key)}',
          snippet: [
            if (description.isNotEmpty) description,
            if (excerpt.isNotEmpty) excerpt,
          ].join(' — '),
        ),
      );
    }
    var tidy = tidyResults(results, limit: request.maxResults);
    if (request.includeContent && tidy.isNotEmpty) {
      final enriched = <SearchResult>[];
      for (var i = 0; i < tidy.length; i++) {
        if (i >= 3) {
          enriched.add(tidy[i]);
          continue;
        }
        try {
          final text = await extract(host, tidy[i].title);
          enriched
              .add(text == null ? tidy[i] : tidy[i].copyWith(content: text));
        } on SearchProviderException {
          enriched.add(tidy[i]);
        }
      }
      tidy = enriched;
    }
    return SearchResponse(
      provider: id,
      results: tidy,
      latencyMs: 0,
      rawMetadata: {'language': lang},
    );
  }

  /// Plain-text article body, trimmed to [maxContentChars].
  Future<String?> extract(String host, String title) async {
    final data = asMap(
      await http.getJson(
        id,
        Uri.https(host, '/w/api.php', {
          'action': 'query',
          'prop': 'extracts',
          'explaintext': '1',
          'redirects': '1',
          'format': 'json',
          'formatversion': '2',
          'titles': title,
        }),
      ),
    );
    final pages = asMapList(asMap(data['query'])['pages']);
    if (pages.isEmpty) return null;
    var text = asString(pages.first['extract']).trim();
    if (text.isEmpty) return null;
    // MediaWiki plain text marks headings with "== Heading ==".
    text = text.replaceAllMapped(
      RegExp(r'^(=+)\s*(.+?)\s*=+\s*$', multiLine: true),
      (m) => '${'#' * (m.group(1)!.length.clamp(2, 4))} ${m.group(2)}',
    );
    if (text.length > maxContentChars) {
      text = '${text.substring(0, maxContentChars)}…';
    }
    return text;
  }
}
