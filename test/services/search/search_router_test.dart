import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/search/search_module.dart';

/// Routes mocked requests by host (and path) to canned responses.
class _Net {
  final List<http.Request> sent = [];
  final Map<String, http.Response Function(http.Request)> routes = {};

  void on(String hostOrPrefix, http.Response Function(http.Request) handler) =>
      routes[hostOrPrefix] = handler;

  MockClient get client => MockClient((request) async {
        sent.add(request);
        final key = routes.keys.firstWhere(
          (k) => '${request.url.host}${request.url.path}'.startsWith(k),
          orElse: () => '',
        );
        if (key.isEmpty) {
          return http.Response('no route for ${request.url}', 599);
        }
        return routes[key]!(request);
      });

  List<String> get hosts => sent.map((r) => r.url.host).toList();
}

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _ddgHtml = '''
<div class="serp__results">
<div class="result results_links results_links_deep result--ad">
  <a class="result__a" href="https://duckduckgo.com/y.js?ad=1">Ad</a>
</div>
<div class="result results_links results_links_deep web-result ">
  <div class="links_main links_deep result__body">
    <h2 class="result__title"><a rel="nofollow" class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fflutter.dev%2Frelease&amp;rut=abc">Flutter &amp; Dart release</a></h2>
    <a class="result__snippet" href="//duckduckgo.com/l/?uddg=x">The <b>latest</b> Flutter release notes.</a>
  </div>
</div>
<div class="result results_links results_links_deep web-result ">
  <div class="links_main links_deep result__body">
    <h2 class="result__title"><a rel="nofollow" class="result__a" href="//duckduckgo.com/l/?uddg=https%3A%2F%2Fdart.dev%2Fnews">Dart news</a></h2>
    <a class="result__snippet" href="x">News about Dart.</a>
  </div>
</div>
</div>
''';

SearchRouter _router(
  _Net net,
  SearchRuntimeConfig config, {
  DateTime Function()? clock,
}) {
  return buildSearchRouter(
    gateway: NetworkGateway(
      client: net.client,
      policy: NetworkPolicyService.test(),
    ),
    configSource: StaticSearchConfigSource(config),
    delay: (_) async {},
    clock: clock,
  );
}

SearchRuntimeConfig _config({
  Map<String, String> keys = const {},
  SearchSettings settings = const SearchSettings(),
  List<McpServerConfig> mcp = const [],
}) =>
    SearchRuntimeConfig(settings: settings, credentials: keys, mcpServers: mcp);

void main() {
  group('SearchRequest', () {
    test('normalises region, domains and clamps max_results', () {
      final request = SearchRequest.fromToolArgs({
        'query': '  flutter  ',
        'max_results': '50',
        'region': 'en-DE',
        'search_depth': 'advanced',
        'time_range': 'w',
        'domains_allow': ['https://www.Flutter.dev/docs', 'bad domain'],
        'domains_block': 'example.com',
      });
      expect(request.query, 'flutter');
      expect(request.maxResults, SearchRequest.maxAllowedResults);
      expect(request.region, 'de');
      expect(request.searchDepth, SearchDepth.deep);
      expect(request.timeRange, SearchTimeRange.week);
      expect(request.domainsAllow, ['flutter.dev']);
      expect(request.domainsBlock, ['example.com']);
      expect(request.allowsUrl('https://docs.flutter.dev/x'), isTrue);
      expect(request.allowsUrl('https://example.com/x'), isFalse);
      expect(
        request.queryWithSiteOperators(),
        'flutter site:flutter.dev -site:example.com',
      );
    });
  });

  group('schema normalization', () {
    Future<SearchResponse> only(
      String provider,
      _Net net, {
      Map<String, String> keys = const {},
      SearchSettings settings = const SearchSettings(),
      SearchRequest? request,
    }) =>
        _router(net, _config(keys: keys, settings: settings)).search(
          request ?? SearchRequest(query: 'flutter', maxResults: 3),
          onlyProvider: provider,
        );

    void expectNormalized(SearchResponse response, String provider) {
      expect(response.provider, provider);
      expect(response.results, isNotEmpty);
      for (final result in response.results) {
        expect(result.title, isNotEmpty);
        expect(Uri.parse(result.url).scheme, 'https');
        expect(result.snippet, isNot(contains('<')));
      }
    }

    test('Tavily', () async {
      final net = _Net()
        ..on(
            'api.tavily.com',
            (_) => _json({
                  'answer': 'Flutter 4',
                  'results': [
                    {
                      'title': 'Flutter',
                      'url': 'https://flutter.dev',
                      'content': 'UI kit',
                      'score': 0.9,
                      'raw_content': '# Flutter',
                      'published_date': '2026-11-01',
                    },
                  ],
                }));
      final response =
          await only('tavily', net, keys: {'TAVILY_API_KEY': 'tvly-1'});
      expectNormalized(response, 'tavily');
      expect(response.results.single.score, 0.9);
      expect(response.results.single.publishedDate, '2026-11-01');
      expect(response.rawMetadata['answer'], 'Flutter 4');
      expect(net.sent.single.headers['Authorization'], 'Bearer tvly-1');
    });

    test('Brave web search', () async {
      final net = _Net()
        ..on(
            'api.search.brave.com/res/v1/web',
            (_) => _json({
                  'web': {
                    'results': [
                      {
                        'title': 'Flutter',
                        'url': 'https://flutter.dev',
                        'description': 'Build <strong>apps</strong>',
                        'extra_snippets': ['More'],
                        'page_age': '2026-10-01',
                      },
                    ],
                  },
                }));
      final response = await only(
        'brave',
        net,
        keys: {'BRAVE_SEARCH_API_KEY': 'b'},
      );
      expectNormalized(response, 'brave');
      expect(response.results.single.snippet, 'Build apps … More');
      expect(net.sent.single.headers['X-Subscription-Token'], 'b');
    });

    test('Brave LLM context for deep searches', () async {
      final net = _Net()
        ..on(
            'api.search.brave.com/res/v1/llm',
            (_) => _json({
                  'grounding': {
                    'generic': [
                      {
                        'url': 'https://flutter.dev',
                        'title': 'Flutter',
                        'snippets': ['First', 'Second'],
                      },
                    ],
                  },
                  'sources': {
                    'https://flutter.dev': {
                      'age': ['2026-09-09']
                    },
                  },
                }));
      final response = await only(
        'brave',
        net,
        keys: {'BRAVE_SEARCH_API_KEY': 'b'},
        request: SearchRequest(query: 'flutter', searchDepth: SearchDepth.deep),
      );
      expect(response.results.single.content, 'First\n\nSecond');
      expect(response.results.single.publishedDate, '2026-09-09');
    });

    test('Exa', () async {
      final net = _Net()
        ..on(
            'api.exa.ai',
            (_) => _json({
                  'results': [
                    {
                      'title': 'Flutter',
                      'url': 'https://flutter.dev',
                      'highlights': ['Fast UI'],
                      'text': 'Full text',
                      'publishedDate': '2026-01-01',
                    },
                  ],
                }));
      final response = await only('exa', net, keys: {'EXA_API_KEY': 'e'});
      expectNormalized(response, 'exa');
      expect(response.results.single.snippet, 'Fast UI');
      expect(net.sent.single.headers['x-api-key'], 'e');
    });

    test('Firecrawl v2 data.web shape', () async {
      final net = _Net()
        ..on(
            'api.firecrawl.dev',
            (_) => _json({
                  'success': true,
                  'data': {
                    'web': [
                      {
                        'url': 'https://flutter.dev',
                        'title': 'Flutter',
                        'description': 'UI',
                        'markdown': '# Flutter',
                      },
                    ],
                  },
                }));
      final response =
          await only('firecrawl', net, keys: {'FIRECRAWL_API_KEY': 'f'});
      expectNormalized(response, 'firecrawl');
      expect(response.results.single.content, '# Flutter');
    });

    test('Jina search', () async {
      final net = _Net()
        ..on(
            's.jina.ai',
            (_) => _json({
                  'code': 200,
                  'data': [
                    {
                      'title': 'Flutter',
                      'url': 'https://flutter.dev',
                      'description': 'UI',
                    },
                  ],
                }));
      final response = await only('jina', net, keys: {'JINA_API_KEY': 'j'});
      expectNormalized(response, 'jina');
      expect(net.sent.single.headers['X-Respond-With'], 'no-content');
    });

    test('TinyFish', () async {
      final net = _Net()
        ..on(
            'api.search.tinyfish.ai',
            (_) => _json({
                  'results': [
                    {
                      'title': 'Flutter',
                      'url': 'https://flutter.dev',
                      'snippet': 'UI',
                      'position': 1,
                    },
                  ],
                }));
      final response =
          await only('tinyfish', net, keys: {'TINYFISH_API_KEY': 't'});
      expectNormalized(response, 'tinyfish');
      expect(net.sent.single.headers['X-API-Key'], 't');
    });

    test('Serper with answer box and knowledge graph', () async {
      final net = _Net()
        ..on(
            'google.serper.dev',
            (_) => _json({
                  'answerBox': {
                    'answer': '4.0',
                    'title': 'Flutter version',
                    'link': 'https://docs.flutter.dev/release',
                  },
                  'organic': [
                    {
                      'title': 'Flutter',
                      'link': 'https://flutter.dev',
                      'snippet': 'UI',
                      'date': 'Nov 1, 2026',
                    },
                  ],
                  'knowledgeGraph': {
                    'title': 'Flutter',
                    'description': 'Toolkit',
                    'descriptionLink': 'https://en.wikipedia.org/wiki/Flutter',
                  },
                }));
      final response = await only('serper', net, keys: {'SERPER_API_KEY': 's'});
      expectNormalized(response, 'serper');
      expect(response.results.first.url, 'https://docs.flutter.dev/release');
      expect(response.rawMetadata['answer_box'], isNotNull);
      expect(net.sent.single.headers['X-API-KEY'], 's');
    });

    test('SerpApi', () async {
      final net = _Net()
        ..on(
            'serpapi.com',
            (_) => _json({
                  'organic_results': [
                    {
                      'title': 'Flutter',
                      'link': 'https://flutter.dev',
                      'snippet': 'UI'
                    },
                  ],
                }));
      final response =
          await only('serpapi', net, keys: {'SERPAPI_API_KEY': 'k'});
      expectNormalized(response, 'serpapi');
      expect(net.sent.single.url.queryParameters['engine'], 'google');
    });

    test('Perplexity, You.com and Parallel', () async {
      final net = _Net()
        ..on(
            'api.perplexity.ai',
            (_) => _json({
                  'results': [
                    {
                      'title': 'P',
                      'url': 'https://p.example',
                      'snippet': 'text',
                      'date': '2026-01-01'
                    },
                  ],
                }))
        ..on(
            'ydc-index.io',
            (_) => _json({
                  'results': {
                    'web': [
                      {
                        'title': 'Y',
                        'url': 'https://y.example',
                        'description': 'desc',
                        'snippets': ['s1'],
                      },
                    ],
                  },
                }))
        ..on(
            'api.parallel.ai',
            (_) => _json({
                  'search_id': 'x',
                  'results': [
                    {
                      'title': 'Par',
                      'url': 'https://par.example',
                      'excerpts': ['excerpt one'],
                      'publish_date': '2026-02-02',
                    },
                  ],
                }));
      final keys = {
        'PERPLEXITY_API_KEY': 'p',
        'YDC_API_KEY': 'y',
        'PARALLEL_API_KEY': 'pa',
      };
      expectNormalized(await only('perplexity', net, keys: keys), 'perplexity');
      expectNormalized(await only('you', net, keys: keys), 'you');
      final parallel = await only('parallel', net, keys: keys);
      expectNormalized(parallel, 'parallel');
      expect(parallel.results.single.content, 'excerpt one');
    });

    test('Bright Data parsed SERP', () async {
      final net = _Net()
        ..on('api.brightdata.com', (request) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['zone'], 'serp_zone');
          expect(body['url'], contains('brd_json=1'));
          return _json({
            'organic': [
              {
                'title': 'B',
                'link': 'https://b.example',
                'description': 'desc'
              },
            ],
          });
        });
      final response = await only(
        'brightdata',
        net,
        keys: {
          'BRIGHTDATA_API_KEY': 'bd',
          'BRIGHTDATA_SERP_ZONE': 'serp_zone',
        },
      );
      expectNormalized(response, 'brightdata');
    });

    test('SearXNG, DuckDuckGo, Wikipedia and arXiv', () async {
      final net = _Net()
        ..on(
            'localhost/search',
            (_) => _json({
                  'results': [
                    {
                      'title': 'S',
                      'url': 'https://s.example',
                      'content': 'c',
                      'score': 1.5
                    },
                  ],
                }))
        ..on('html.duckduckgo.com', (_) => http.Response(_ddgHtml, 200))
        ..on(
            'en.wikipedia.org/w/rest.php',
            (_) => _json({
                  'pages': [
                    {
                      'key': 'Flutter_(software)',
                      'title': 'Flutter (software)',
                      'excerpt': '<span class="searchmatch">Flutter</span> is',
                      'description': 'UI toolkit',
                    },
                  ],
                }))
        ..on('export.arxiv.org', (_) => http.Response('''
<feed><title>ArXiv Query</title>
<entry><id>http://arxiv.org/abs/2501.00001v1</id><published>2025-01-01T00:00:00Z</published>
<title>On-device LLMs</title><summary>We study small models.</summary>
<author><name>A. Author</name></author></entry></feed>''', 200));
      expectNormalized(await only('searxng', net), 'searxng');

      final ddg = await only('duckduckgo', net);
      expectNormalized(ddg, 'duckduckgo');
      expect(ddg.results.first.url, 'https://flutter.dev/release');
      expect(ddg.results.first.title, 'Flutter & Dart release');
      expect(ddg.results, hasLength(2), reason: 'the ad is skipped');

      final wiki = await only('wikipedia', net);
      expect(wiki.results.single.url,
          'https://en.wikipedia.org/wiki/Flutter_(software)');
      expect(wiki.results.single.snippet, 'UI toolkit — Flutter is');

      final arxiv = await only('arxiv', net);
      expect(arxiv.results.single.url, 'https://arxiv.org/abs/2501.00001v1');
      expect(arxiv.results.single.snippet, startsWith('A. Author'));
    });
  });

  group('fallback chain', () {
    test('rate-limited Tier 2 falls through SearXNG to DuckDuckGo', () async {
      final net = _Net()
        ..on('api.tavily.com', (_) => _json({'detail': 'quota'}, 429))
        ..on('localhost/search', (_) => http.Response('Forbidden', 403))
        ..on('html.duckduckgo.com', (_) => http.Response(_ddgHtml, 200));
      final router = _router(net, _config(keys: {'TAVILY_API_KEY': 'tvly'}));

      final response = await router.search(SearchRequest(query: 'flutter'));

      expect(response.provider, 'duckduckgo');
      expect(net.hosts, ['api.tavily.com', 'localhost', 'html.duckduckgo.com']);
      final attempts = (response.rawMetadata['attempts'] as List).cast<Map>();
      expect(attempts.map((a) => a['outcome']),
          ['rate_limit', 'unavailable', 'ok']);
      expect(response.rawMetadata['fallback_used'], isTrue);

      // The rate-limited and unreachable providers now cool down: the next
      // search goes to DuckDuckGo first and only tries them if it fails.
      net.sent.clear();
      final second = await router.search(SearchRequest(query: 'dart'));
      expect(second.provider, 'duckduckgo');
      expect(net.hosts, ['html.duckduckgo.com']);
      expect(router.lastPlan.providers.last.coolingDown, isTrue);
    });

    test('401 and 5xx fail over; transient errors are retried once', () async {
      var braveCalls = 0;
      final net = _Net()
        ..on('api.tavily.com', (_) => _json({'error': 'bad key'}, 401))
        ..on('api.search.brave.com', (_) {
          braveCalls++;
          return http.Response('down', 503);
        })
        ..on(
            'localhost/search',
            (_) => _json({
                  'results': [
                    {'title': 'S', 'url': 'https://s.example', 'content': 'c'},
                  ],
                }));
      final router = _router(
        net,
        _config(keys: {'TAVILY_API_KEY': 't', 'BRAVE_SEARCH_API_KEY': 'b'}),
      );
      final response = await router.search(SearchRequest(query: 'q'));
      expect(response.provider, 'searxng');
      expect(braveCalls, 2, reason: 'one retry with backoff for 5xx');
      final outcomes = (response.rawMetadata['attempts'] as List)
          .cast<Map>()
          .map((a) => a['outcome'])
          .toList();
      expect(outcomes, ['auth', 'unavailable', 'ok']);
    });

    test('DuckDuckGo 202 anomaly block fails over immediately', () async {
      var ddgCalls = 0;
      final net = _Net()
        ..on('localhost/search', (_) => http.Response('nope', 500))
        ..on('html.duckduckgo.com', (_) {
          ddgCalls++;
          return http.Response('<div class="anomaly-modal"></div>', 202);
        })
        ..on(
            'en.wikipedia.org',
            (_) => _json({
                  'pages': [
                    {'key': 'Dart', 'title': 'Dart', 'excerpt': 'lang'},
                  ],
                }));
      final router = _router(net, _config());
      final response = await router.search(SearchRequest(query: 'dart'));
      expect(response.provider, 'wikipedia');
      expect(ddgCalls, 1, reason: 'rate limits are never retried');
    });

    test('preferred provider goes first; free_only never uses keys', () async {
      final net = _Net()
        ..on(
            'api.tavily.com',
            (_) => _json({
                  'results': [
                    {'title': 'T', 'url': 'https://t.example', 'content': 'c'},
                  ],
                }))
        ..on('html.duckduckgo.com', (_) => http.Response(_ddgHtml, 200));
      final keys = {'TAVILY_API_KEY': 't'};

      final preferred = _router(
        net,
        _config(
          keys: keys,
          settings: const SearchSettings(preferredProvider: 'duckduckgo'),
        ),
      );
      expect((await preferred.search(SearchRequest(query: 'q'))).provider,
          'duckduckgo');

      final freeOnly = _router(
        net,
        _config(
          keys: keys,
          settings:
              const SearchSettings(routingMode: SearchRoutingMode.freeOnly),
        ),
      );
      final plan = await freeOnly.plan();
      expect(plan.providers.map((p) => p.id), isNot(contains('tavily')));
    });

    test('academic queries put arXiv ahead of Wikipedia', () async {
      final router = _router(_Net(), _config());
      final plan =
          await router.plan(SearchRequest(query: 'transformer research paper'));
      final ids = plan.providers.map((p) => p.id).toList();
      expect(ids.indexOf('arxiv'), lessThan(ids.indexOf('wikipedia')));
      final general = await router.plan(SearchRequest(query: 'weather berlin'));
      final gIds = general.providers.map((p) => p.id).toList();
      expect(gIds.indexOf('wikipedia'), lessThan(gIds.indexOf('arxiv')));
    });

    test('web search switched off blocks every provider', () async {
      final net = _Net();
      final router = _router(
        net,
        const SearchRuntimeConfig(
          settings: SearchSettings(),
          credentials: {},
          webSearchAllowed: false,
        ),
      );
      await expectLater(
        router.search(SearchRequest(query: 'q')),
        throwsA(isA<SearchUnavailableError>()),
      );
      expect(net.sent, isEmpty);
    });
  });

  group('parameter forwarding', () {
    final request = SearchRequest(
      query: 'election results',
      maxResults: 7,
      includeContent: true,
      region: 'de',
      timeRange: SearchTimeRange.week,
    );

    test('Tavily body', () async {
      final net = _Net()..on('api.tavily.com', (_) => _json({'results': []}));
      await _router(net, _config(keys: {'TAVILY_API_KEY': 't'}))
          .search(request, onlyProvider: 'tavily');
      final body = jsonDecode(net.sent.single.body) as Map<String, dynamic>;
      expect(body['max_results'], 7);
      expect(body['include_raw_content'], 'markdown');
      expect(body['country'], 'germany');
      expect(body['time_range'], 'week');
    });

    test('Brave, Serper, SerpApi, SearXNG and DuckDuckGo', () async {
      final net = _Net()
        ..on(
            'api.search.brave.com',
            (_) => _json({
                  'web': {'results': []}
                }))
        ..on('google.serper.dev', (_) => _json({'organic': []}))
        ..on('serpapi.com', (_) => _json({'organic_results': []}))
        ..on('localhost/search', (_) => _json({'results': []}))
        ..on('html.duckduckgo.com', (_) => http.Response('<html></html>', 200))
        ..on('api.duckduckgo.com', (_) => _json({}));
      final router = _router(
        net,
        _config(keys: {
          'BRAVE_SEARCH_API_KEY': 'b',
          'SERPER_API_KEY': 's',
          'SERPAPI_API_KEY': 'k',
        }),
      );
      final basic = request.copyWith(includeContent: false);
      for (final id in [
        'brave',
        'serper',
        'serpapi',
        'searxng',
        'duckduckgo'
      ]) {
        await router.search(basic, onlyProvider: id);
      }
      Uri urlFor(String host) =>
          net.sent.firstWhere((r) => r.url.host == host).url;

      final brave = urlFor('api.search.brave.com').queryParameters;
      expect(brave['count'], '7');
      expect(brave['country'], 'DE');
      expect(brave['freshness'], 'pw');

      final serper = jsonDecode(
        net.sent.firstWhere((r) => r.url.host == 'google.serper.dev').body,
      ) as Map<String, dynamic>;
      expect(serper['num'], 7);
      expect(serper['gl'], 'de');
      expect(serper['tbs'], 'qdr:w');

      final serpapi = urlFor('serpapi.com').queryParameters;
      expect(serpapi['num'], '7');
      expect(serpapi['gl'], 'de');

      final searx = urlFor('localhost').queryParameters;
      expect(searx['language'], 'de-DE');
      expect(searx['format'], 'json');

      final ddgBody =
          net.sent.firstWhere((r) => r.url.host == 'html.duckduckgo.com').body;
      expect(Uri.splitQueryString(ddgBody)['kl'], 'de-de');
      expect(Uri.splitQueryString(ddgBody)['df'], 'w');
    });

    test('Exa and Firecrawl ask for page content', () async {
      final net = _Net()
        ..on('api.exa.ai', (_) => _json({'results': []}))
        ..on(
            'api.firecrawl.dev',
            (_) => _json({
                  'success': true,
                  'data': {'web': []}
                }));
      final router = _router(
        net,
        _config(keys: {'EXA_API_KEY': 'e', 'FIRECRAWL_API_KEY': 'f'}),
      );
      await router.search(request, onlyProvider: 'exa');
      await router.search(request, onlyProvider: 'firecrawl');
      final exa = jsonDecode(net.sent[0].body) as Map<String, dynamic>;
      expect(exa['numResults'], 7);
      expect((exa['contents'] as Map)['text'], isNotNull);
      expect(exa['userLocation'], 'DE');
      final firecrawl = jsonDecode(net.sent[1].body) as Map<String, dynamic>;
      expect(firecrawl['limit'], 7);
      expect(firecrawl['country'], 'DE');
      expect(firecrawl['scrapeOptions'], {
        'formats': ['markdown'],
        'onlyMainContent': true,
      });
    });

    test('snippet-only results are enriched through Jina Reader', () async {
      final net = _Net()
        ..on('localhost/search', (_) => http.Response('down', 500))
        ..on('html.duckduckgo.com', (_) => http.Response(_ddgHtml, 200))
        ..on(
            'r.jina.ai',
            (request) => _json({
                  'data': {
                    'content': 'Page body for ${request.url.path} ${'x' * 500}'
                  },
                }));
      final router = _router(
        net,
        _config(settings: const SearchSettings(contentPages: 1)),
      );
      final response = await router.search(
        SearchRequest(query: 'flutter', includeContent: true),
      );
      expect(response.results.first.content, contains('Page body'));
      expect(response.results[1].content, isNull, reason: 'only 1 page read');
      expect(response.rawMetadata['pages_read'], 1);
      final text = SearchRouter.formatForModel(response, 'flutter');
      expect(text, contains('URL: https://flutter.dev/release'));
      expect(text, contains('Content:'));
    });
  });

  group('MCP passthrough', () {
    test('Streamable HTTP handshake and SSE tools/call', () async {
      final methods = <String>[];
      final net = _Net()
        ..on('mcp.example.com', (request) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          methods.add(body['method'] as String);
          switch (body['method']) {
            case 'initialize':
              return http.Response(
                jsonEncode({
                  'jsonrpc': '2.0',
                  'id': body['id'],
                  'result': {'protocolVersion': '2025-06-18'},
                }),
                200,
                headers: {
                  'content-type': 'application/json',
                  'mcp-session-id': 'sess-1',
                },
              );
            case 'notifications/initialized':
              expect(request.headers['Mcp-Session-Id'], 'sess-1');
              return http.Response('', 202);
            default:
              expect(request.headers['Authorization'], 'Bearer tok');
              final args = (body['params'] as Map)['arguments'] as Map;
              expect(args['query'], 'flutter');
              expect(args['max_results'], 2);
              final reply = jsonEncode({
                'jsonrpc': '2.0',
                'id': body['id'],
                'result': {
                  'content': [
                    {
                      'type': 'text',
                      'text': jsonEncode({
                        'results': [
                          {
                            'title': 'Flutter',
                            'url': 'https://flutter.dev',
                            'content': 'UI',
                          },
                        ],
                      }),
                    },
                  ],
                },
              });
              return http.Response(
                'event: message\ndata: $reply\n\n',
                200,
                headers: {'content-type': 'text/event-stream'},
              );
          }
        });
      const server = McpServerConfig(
        id: 'tav',
        name: 'Tavily MCP',
        url: 'https://mcp.example.com/mcp',
        preset: McpSearchPreset.tavily,
        authToken: 'tok',
      );
      final router = _router(net, _config(mcp: [server]));
      final response = await router.search(
        SearchRequest(query: 'flutter', maxResults: 2),
        onlyProvider: server.providerId,
      );
      expect(
          methods, ['initialize', 'notifications/initialized', 'tools/call']);
      expect(response.provider, 'mcp:tav');
      expect(response.results.single.url, 'https://flutter.dev');
    });

    test('text results are parsed and plain http is refused off-LAN', () {
      final results = McpSearchProvider.parseToolResult({
        'content': [
          {
            'type': 'text',
            'text': 'Title: Flutter\nURL: https://flutter.dev\n'
                'Description: UI toolkit\n\nTitle: Dart\n'
                'URL: https://dart.dev\nDescription: Language',
          },
        ],
      }, limit: 5);
      expect(results.map((r) => r.url),
          ['https://flutter.dev', 'https://dart.dev']);
      expect(McpServerConfig.validateUrl('http://example.com/mcp'), isNotNull);
      expect(
          McpServerConfig.validateUrl('http://192.168.1.4:3000/mcp'), isNull);
      expect(McpServerConfig.validateUrl('https://example.com/mcp'), isNull);
    });
  });

  group('native grounding', () {
    const planner = NativeGroundingPlanner();

    test('OpenAI search models get web_search_options', () {
      final plan = planner.planForChatCompletions(
        baseUrl: 'https://api.openai.com/v1',
        modelId: 'gpt-5-search-api',
        region: 'de',
      );
      expect(plan.supported, isTrue);
      expect(
        (plan.bodyPatch['web_search_options'] as Map)['user_location'],
        {
          'type': 'approximate',
          'approximate': {'country': 'DE'},
        },
      );
    });

    test('other models and vendors send nothing', () {
      expect(
        planner
            .planForChatCompletions(
              baseUrl: 'https://api.openai.com/v1',
              modelId: 'gpt-5',
            )
            .supported,
        isFalse,
      );
      for (final base in [
        'https://generativelanguage.googleapis.com/v1beta/openai',
        'https://api.anthropic.com/v1',
        'http://127.0.0.1:1234/v1',
      ]) {
        final plan =
            planner.planForChatCompletions(baseUrl: base, modelId: 'm');
        expect(plan.supported, isFalse);
        expect(plan.bodyPatch, isEmpty);
      }
      expect(NativeGroundingPlanner.anthropicWebSearchTool()['type'],
          'web_search_20250305');
    });
  });
}
