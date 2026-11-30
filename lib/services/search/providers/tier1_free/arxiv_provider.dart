import '../../base.dart';
import '../../search_schema.dart';

/// arXiv paper search through the public Atom API. Keyless.
///
/// Used as the `arxiv_search` tool and as a fallback for academic queries.
/// arXiv asks clients to keep to about one request every three seconds; the
/// router only calls it once per search.
class ArxivProvider extends WebSearchProvider {
  ArxivProvider(this.http, {super.delay, super.maxRetries = 1});

  final SearchHttp http;

  static const ProviderInfo staticInfo = ProviderInfo(
    id: 'arxiv',
    name: 'arXiv',
    tier: SearchTier.free,
    priority: 45,
    blurb: 'Research papers and abstracts. No key.',
    hosts: ['export.arxiv.org'],
    docsUrl: 'https://info.arxiv.org/help/api/user-manual.html',
    capabilities: ProviderCapabilities(content: true, timeRange: true),
    specialized: true,
  );

  @override
  ProviderInfo get info => staticInfo;

  /// Words that suggest the person wants papers rather than web pages.
  static final RegExp academicHint = RegExp(
    r'\b(arxiv|paper|papers|preprint|study|studies|research|journal|'
    r'abstract|theorem|dataset|benchmark|neural|transformer|quantum|'
    r'algorithm|survey of|state of the art|sota|citation)\b',
    caseSensitive: false,
  );

  static String buildQuery(String raw, SearchTimeRange? range,
      {DateTime? now}) {
    final words = raw
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s.-]', unicode: true), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 1)
        .take(10)
        .toList();
    var query = words.isEmpty
        ? 'all:${raw.trim()}'
        : words.map((w) => 'all:$w').join(' AND ');
    if (range != null) {
      final end = (now ?? DateTime.now()).toUtc();
      final start = DateTime.parse(startDateFor(range, now: end)!);
      String stamp(DateTime d) =>
          '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}'
          '${d.day.toString().padLeft(2, '0')}0000';
      query = '($query) AND submittedDate:[${stamp(start)} TO ${stamp(end)}]';
    }
    return query;
  }

  @override
  Future<SearchResponse> performSearch(
    SearchRequest request,
    ProviderConfig config,
  ) async {
    final response = await http.get(
      id,
      Uri.https('export.arxiv.org', '/api/query', {
        'search_query': buildQuery(request.query, request.timeRange),
        'start': '0',
        'max_results': '${request.maxResults}',
        'sortBy': 'relevance',
      }),
      headers: {'Accept': 'application/atom+xml'},
    );
    SearchHttp.throwForStatus(id, response);
    final results = parseAtom(response.body, includeAbstract: true);
    return SearchResponse(
      provider: id,
      results: tidyResults(
        request.includeContent
            ? results
            : results.map((r) => SearchResult(
                  title: r.title,
                  url: r.url,
                  snippet: r.snippet,
                  publishedDate: r.publishedDate,
                )),
        limit: request.maxResults,
      ),
      latencyMs: 0,
    );
  }

  static List<SearchResult> parseAtom(String xml,
      {bool includeAbstract = true}) {
    String? tag(String block, String name) {
      final match =
          RegExp('<$name[^>]*>([\\s\\S]*?)</$name>').firstMatch(block);
      return match == null ? null : cleanText(match.group(1)!);
    }

    final out = <SearchResult>[];
    for (final entry in RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(xml)) {
      final block = entry.group(1)!;
      final rawId = tag(block, 'id') ?? '';
      if (rawId.isEmpty) continue;
      final url = rawId.replaceFirst('http://', 'https://');
      final summary = tag(block, 'summary') ?? '';
      final authors = RegExp(r'<name>([\s\S]*?)</name>')
          .allMatches(block)
          .map((m) => cleanText(m.group(1)!))
          .take(6)
          .toList();
      final published = tag(block, 'published');
      final snippet =
          summary.length > 320 ? '${summary.substring(0, 317)}...' : summary;
      out.add(
        SearchResult(
          title: tag(block, 'title') ?? url,
          url: url,
          snippet:
              authors.isEmpty ? snippet : '${authors.join(', ')} — $snippet',
          publishedDate: published,
          content: includeAbstract && summary.isNotEmpty
              ? [
                  '# ${tag(block, 'title') ?? ''}',
                  if (authors.isNotEmpty) '**Authors:** ${authors.join(', ')}',
                  if (published != null) '**Published:** $published',
                  '',
                  '## Abstract',
                  summary,
                ].join('\n')
              : null,
        ),
      );
    }
    return out;
  }
}
