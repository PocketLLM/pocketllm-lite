import 'package:http/http.dart' as http_pkg;

import '../../base.dart';
import '../../search_schema.dart';

/// Crawl4AI (https://docs.crawl4ai.com) running as its Docker REST server.
///
/// Used as the local content-extraction companion: when a search asks for
/// page content and the provider returned only snippets, the router sends
/// the top URLs here. It tries `POST /md` first and falls back to
/// `POST /crawl`, reading markdown from either response shape.
class Crawl4AiExtractor extends ContentExtractor {
  Crawl4AiExtractor(this.http);

  final SearchHttp http;

  static const defaultBaseUrl = 'http://localhost:11235';

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'crawl4ai',
    name: 'Crawl4AI',
    tier: SearchTier.free,
    priority: 30,
    blurb: 'Your own crawler. Turns result pages into clean Markdown.',
    baseUrlEnvVar: 'CRAWL4AI_BASE_URL',
    keyEnvVar: 'CRAWL4AI_API_TOKEN',
    keyOptional: true,
    selfHosted: true,
    docsUrl: 'https://docs.crawl4ai.com/core/docker-deployment/',
    capabilities: ProviderCapabilities(content: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  Map<String, String> _auth(ProviderConfig config) =>
      config.hasKey ? {'Authorization': 'Bearer ${config.apiKey}'} : const {};

  @override
  Future<String> extract(Uri url, ProviderConfig config) async {
    final base = config.baseUrl ?? defaultBaseUrl;
    final md = await http.post(
      id,
      joinBase(base, '/md'),
      jsonBody: {'url': url.toString(), 'f': 'fit', 'c': '0'},
      headers: {'Accept': 'application/json', ..._auth(config)},
      infoSent: 'Address of the page to read',
    );
    if (md.statusCode != 404 && md.statusCode != 405 && md.statusCode != 422) {
      final text = markdownFrom(SearchHttp.decodeJsonOrThrow(id, md));
      if (text != null) return text;
    }
    final crawl = await http.post(
      id,
      joinBase(base, '/crawl'),
      jsonBody: {
        'urls': [url.toString()],
        'crawler_config': {
          'type': 'CrawlerRunConfig',
          'params': {'cache_mode': 'bypass'},
        },
      },
      headers: {'Accept': 'application/json', ..._auth(config)},
      infoSent: 'Address of the page to read',
    );
    final text = markdownFrom(SearchHttp.decodeJsonOrThrow(id, crawl));
    if (text == null) {
      throw InvalidResponseError(id, 'No markdown in the Crawl4AI response');
    }
    return text;
  }

  /// Accepts `{"markdown": "..."}`, `{"markdown": {"fit_markdown": ...}}`,
  /// `{"results": [{"markdown": ...}]}` and `{"result": {...}}`.
  static String? markdownFrom(dynamic data) {
    if (data is! Map) return null;
    final markdown = data['markdown'];
    if (markdown is String && markdown.trim().isNotEmpty) return markdown;
    if (markdown is Map) {
      for (final key in [
        'fit_markdown',
        'markdown_with_citations',
        'raw_markdown'
      ]) {
        final value = markdown[key];
        if (value is String && value.trim().isNotEmpty) return value;
      }
    }
    final results = data['results'];
    if (results is List && results.isNotEmpty) {
      return markdownFrom(results.first);
    }
    if (data['result'] is Map) return markdownFrom(data['result']);
    return null;
  }

  /// Cheap reachability probe for the settings screen.
  Future<bool> isReachable(ProviderConfig config) async {
    try {
      final response = await http.get(
        id,
        joinBase(config.baseUrl ?? defaultBaseUrl, '/health'),
        infoSent: 'Nothing (health check)',
      );
      return response.statusCode == 200;
    } on SearchProviderException {
      return false;
    } on http_pkg.ClientException {
      return false;
    }
  }
}
