/// Web search and content extraction for PocketLLM's agent tools.
///
/// See `docs/WEB_SEARCH.md` for the routing rules and `.env.example` for
/// every variable.
library;

import '../network_gateway.dart';
import 'base.dart';
import 'mcp/mcp_search_provider.dart';
import 'providers/tier1_free/arxiv_provider.dart';
import 'providers/tier1_free/crawl4ai_extractor.dart';
import 'providers/tier1_free/duckduckgo_provider.dart';
import 'providers/tier1_free/searxng_provider.dart';
import 'providers/tier1_free/wikipedia_provider.dart';
import 'providers/tier2_ai_native/brave_provider.dart';
import 'providers/tier2_ai_native/exa_provider.dart';
import 'providers/tier2_ai_native/firecrawl_provider.dart';
import 'providers/tier2_ai_native/jina_provider.dart';
import 'providers/tier2_ai_native/tavily_provider.dart';
import 'providers/tier2_ai_native/tinyfish_provider.dart';
import 'providers/tier3_serp_grounding/perplexity_provider.dart';
import 'providers/tier3_serp_grounding/serpapi_provider.dart';
import 'providers/tier3_serp_grounding/serper_provider.dart';
import 'providers/tier3_serp_grounding/you_parallel_providers.dart';
import 'providers/tier4_browser/brightdata_provider.dart';
import 'providers/tier4_browser/browserbase_extractor.dart';
import 'router.dart';
import 'search_settings.dart';

export 'base.dart';
export 'mcp/mcp_search_provider.dart';
export 'providers/tier3_serp_grounding/native_grounding.dart';
export 'router.dart';
export 'search_schema.dart';
export 'search_settings.dart';

/// Every search adapter, in tier and priority order.
List<WebSearchProvider> buildSearchProviders(
  SearchHttp http, {
  Future<void> Function(Duration)? delay,
}) =>
    [
      SearxngProvider(http, delay: delay),
      DuckDuckGoProvider(http, delay: delay),
      WikipediaProvider(http, delay: delay),
      ArxivProvider(http, delay: delay),
      TavilyProvider(http, delay: delay),
      BraveProvider(http, delay: delay),
      ExaProvider(http, delay: delay),
      FirecrawlProvider(http, delay: delay),
      JinaSearchProvider(http, delay: delay),
      TinyFishSearchProvider(http, delay: delay),
      SerperProvider(http, delay: delay),
      SerpApiProvider(http, delay: delay),
      PerplexityProvider(http, delay: delay),
      YouSearchProvider(http, delay: delay),
      ParallelSearchProvider(http, delay: delay),
      BrightDataProvider(http, delay: delay),
    ];

/// Every page reader, tried in priority order.
List<ContentExtractor> buildContentExtractors(SearchHttp http) => [
      Crawl4AiExtractor(http),
      JinaReaderExtractor(http),
      TinyFishFetchExtractor(http),
      BrowserbaseExtractor(http),
    ];

SearchRouter buildSearchRouter({
  required NetworkGateway gateway,
  required SearchConfigSource configSource,
  Future<void> Function(Duration)? delay,
  DateTime Function()? clock,
}) {
  final http = SearchHttp(gateway);
  return SearchRouter(
    providers: buildSearchProviders(http, delay: delay),
    extractors: buildContentExtractors(http),
    configSource: configSource,
    mcpProviderFactory: (server) =>
        McpSearchProvider(http, server, delay: delay),
    clock: clock,
  );
}

/// Static info for every provider and reader, for Settings and docs.
const List<ProviderInfo> searchProviderCatalog = [
  SearxngProvider.staticInfo,
  DuckDuckGoProvider.staticInfo,
  Crawl4AiExtractor.staticInfo,
  JinaReaderExtractor.staticInfo,
  WikipediaProvider.staticInfo,
  ArxivProvider.staticInfo,
  TavilyProvider.staticInfo,
  BraveProvider.staticInfo,
  ExaProvider.staticInfo,
  FirecrawlProvider.staticInfo,
  JinaSearchProvider.staticInfo,
  TinyFishSearchProvider.staticInfo,
  TinyFishFetchExtractor.staticInfo,
  SerperProvider.staticInfo,
  SerpApiProvider.staticInfo,
  PerplexityProvider.staticInfo,
  YouSearchProvider.staticInfo,
  ParallelSearchProvider.staticInfo,
  BrightDataProvider.staticInfo,
  BrowserbaseExtractor.staticInfo,
];

/// Ids of page readers (not search engines).
const Set<String> contentExtractorIds = {
  'crawl4ai',
  'jina_reader',
  'tinyfish_fetch',
  'browserbase',
};
