# Web search & content extraction

PocketLLM's agent tools (`web_search`, `fetch_url`, `wikipedia_search`,
`arxiv_search`) go through one router in `lib/services/search/`. It works with
no keys at all and uses any keys, self-hosted servers or MCP servers you add.

## Layout

| File | What it holds |
| --- | --- |
| `search_schema.dart` | `SearchRequest`, `SearchResult`, `SearchResponse`, `ProviderConfig`, enums |
| `base.dart` | `WebSearchProvider` (timeout, one retry with backoff for 5xx/timeouts, error classification), `ContentExtractor`, `SearchHttp`, errors (`AuthError`, `RateLimitError`, `ProviderUnavailableError`, …) |
| `router.dart` | `SearchRouter`: credential discovery, ordering, health cache, failover, page enrichment, model-facing text |
| `search_settings.dart` | Settings (Hive), keys (secure storage), env-var fallback |
| `providers/tier1_free/` | SearXNG, DuckDuckGo, Wikipedia, arXiv, Crawl4AI reader |
| `providers/tier2_ai_native/` | Tavily, Brave (web + LLM Context), Exa, Firecrawl v2, Jina (search + reader), TinyFish (search + fetch) |
| `providers/tier3_serp_grounding/` | Serper, SerpApi, Perplexity Search, You.com, Parallel, native grounding planner |
| `providers/tier4_browser/` | Bright Data SERP, Browserbase Fetch reader |
| `mcp/mcp_search_provider.dart` | MCP Streamable HTTP client and MCP-backed provider |

## Routing

`auto` (default):

1. The active search the person chose (Settings › Connectors, or the chat's
   web search sheet), if usable.
2. Keyed AI-native APIs (Tier 2), by priority.
3. Keyed SERP APIs (Tier 3), then Bright Data (Tier 4).
4. Self-hosted servers (SearXNG; servers you set come before the
   `http://localhost:8080` default).
5. Keyless fallbacks: DuckDuckGo, then arXiv for academic queries, then
   Wikipedia.

`free_only` keeps steps 4–5. `byok_first` puts every keyed provider first.

Failover happens on 401/403 (`AuthError`), 429/402 and DuckDuckGo's 202
anomaly page (`RateLimitError`, never retried), 5xx/timeouts/unreachable
(`ProviderUnavailableError`, retried once when transient), unparseable
responses and empty results. Failures are remembered: rate limits for their
`Retry-After` (default 60 s), auth errors for 15 minutes or until the key
changes, outages for 30 s–10 min. Cooling providers move to the end of the
chain rather than being dropped.

Domain allow/block lists are sent natively where supported (Tavily, Exa,
Firecrawl, Perplexity, You.com, Parallel), as `site:` operators elsewhere, and
always enforced on the results.

## Page content

With `include_content`, results that came back without text are read by the
first working reader: Crawl4AI (if an address is set) → Jina Reader (keyless)
→ TinyFish Fetch (key) → Browserbase (key; only when the others return almost
nothing). Content is capped at 6,000 characters per page.

## MCP

Add Streamable HTTP servers in Connectors › MCP servers with a preset
(Tavily, Brave, Exa, Firecrawl, Bright Data, SearXNG) or custom tool and
argument names. Plain `http://` is allowed only on the phone or a private
network. stdio servers (`npx …`) cannot run on a phone.

## Native grounding

The app talks to remote models through OpenAI-compatible Chat Completions. Of
the three vendors, only OpenAI documents search there (its search models,
via `web_search_options`); Gemini and Anthropic need their own APIs, so
nothing is sent for them. Tool JSON for those APIs is available from
`NativeGroundingPlanner` for other runtimes.

## Privacy

Every search and page read asks for confirmation, names the first host it will
contact and the fallbacks, and is blocked by Strict Offline. Keys are stored in
the platform's secure storage and sent only to their provider. Turning off web
search in Privacy & Network blocks all providers.

## Not verified

The adapters were built from each provider's documentation (November 2026)
and tested with mocked HTTP. They were not run against the live services.
Shapes marked unverified in the docs research (Crawl4AI `/md` response, Jina
JSON fields, Bright Data parsed output, Perplexity filter fields) are parsed
defensively.
