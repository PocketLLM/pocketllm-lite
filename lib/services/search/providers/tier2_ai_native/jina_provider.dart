import 'dart:convert';

import '../../base.dart';
import '../../search_schema.dart';

/// Jina AI search (`s.jina.ai`). Needs a key; the free key allows about
/// 100 requests a minute.
class JinaSearchProvider extends WebSearchProvider {
  JinaSearchProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'jina',
    name: 'Jina Search',
    tier: SearchTier.aiNative,
    priority: 50,
    blurb: 'Search that returns each result as LLM-ready text.',
    keyEnvVar: 'JINA_API_KEY',
    keyRequired: true,
    hosts: ['s.jina.ai'],
    docsUrl: 'https://jina.ai/reader/',
    signupUrl: 'https://jina.ai/api-dashboard',
    freeTierNote: 'Free key with starter tokens',
    capabilities: ProviderCapabilities(content: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final data = asMap(
      await http.getJson(
        id,
        Uri.https('s.jina.ai', '/', {'q': request.queryWithSiteOperators()}),
        headers: {
          'Authorization': 'Bearer ${config.apiKey!.trim()}',
          // Skip page bodies unless asked; they are large.
          if (!request.includeContent) 'X-Respond-With': 'no-content',
        },
      ),
    );
    final results = tidyResults(
      asMapList(data['data']).map((item) {
        final content = asString(item['content']);
        return SearchResult(
          title: asString(item['title']),
          url: asString(item['url']),
          snippet: asString(item['description']),
          content: content.trim().isEmpty ? null : content,
          publishedDate: item['date'] as String?,
        );
      }),
      limit: request.maxResults,
    );
    return SearchResponse(provider: id, results: results, latencyMs: 0);
  }
}

/// Jina Reader (`r.jina.ai/<url>`): any URL to Markdown. Works without a key
/// at a low rate (about 20 a minute) and faster with one.
class JinaReaderExtractor extends ContentExtractor {
  JinaReaderExtractor(this.http);

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'jina_reader',
    name: 'Jina Reader',
    tier: SearchTier.free,
    priority: 35,
    blurb: 'Reads any page as Markdown. Works without a key.',
    keyEnvVar: 'JINA_API_KEY',
    keyOptional: true,
    hosts: ['r.jina.ai'],
    docsUrl: 'https://jina.ai/reader/',
    capabilities: ProviderCapabilities(content: true),
  );

  @override
  ProviderInfo get info => staticInfo;

  @override
  Future<String> extract(Uri url, ProviderConfig config) async {
    final response = await http.get(
      id,
      Uri.parse('https://r.jina.ai/${url.toString()}'),
      headers: {
        'Accept': 'application/json',
        if (config.hasKey) 'Authorization': 'Bearer ${config.apiKey!.trim()}',
      },
      infoSent: 'Address of the page to read',
    );
    SearchHttp.throwForStatus(id, response);
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    try {
      final decoded = jsonDecode(body);
      final content = asString(asMap(asMap(decoded)['data'])['content']);
      if (content.trim().isNotEmpty) return content;
    } on FormatException {
      // Older deployments answer with plain Markdown.
    }
    if (body.trim().isEmpty) {
      throw InvalidResponseError(id, 'Empty page');
    }
    return body;
  }
}
