## Please read: new signing key

**v1.0.60 is the first release signed with the PocketLLM Lite production key.** Earlier releases used a debug certificate.

- **Android 9 or newer:** install over your current version as usual. The APK carries a signed key-rotation proof from the old certificate, so Android treats it as an update and keeps your data.
- **Android 7 or 8:** these versions still verify the old certificate, so the update also installs in place.

Production certificate SHA-256 (also in [SECURITY.md](https://github.com/PocketLLM/pocketllm-lite/blob/main/SECURITY.md)):
`C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`

Check your download against `SHA256SUMS.txt` below and with `apksigner verify --print-certs`.

## What's new since v1.0.58

### Web search that works without a key (from v1.0.59)
- Turn on web search from the **+** button and choose the search the model uses. DuckDuckGo, Wikipedia and arXiv need no key; Jina Reader reads pages without one.
- Bring your own: Tavily, Brave Search, Exa, Firecrawl, Jina, TinyFish, Serper, SerpApi, Perplexity, You.com, Parallel, Bright Data, Browserbase, your own SearXNG or Crawl4AI server, or an MCP search server.
- If a provider rejects the key, hits its limit or is down, the next one answers automatically.
- New tools: read a web page, Wikipedia search and arXiv search.

### Connectors
- **Tools & Permissions is now Connectors**, with Tools and App permissions tabs, provider logos, a Test button for each provider and a test search that shows every fallback step.

### Terms of Service & privacy
- **Settings › Terms of Service** explains that the app is free, open source and provided as is, and who is responsible for models, providers and AI output.
- The privacy policy (in the app and on the website) lists every web search provider and page reader.

### Website
- [pocketllm-lite.vercel.app](https://pocketllm-lite.vercel.app) now has download, features, privacy, terms, security, FAQ, docs, benchmarks, changelog, articles and comparison pages.

## What was and was not verified

- **Verified:** upgrading the published v1.0.58 APK to this v1.0.60 x86_64 APK on an Android 14 emulator installs as an update and keeps app data. Live keyless web search (DuckDuckGo) worked on an emulator. 600+ Flutter tests and the website's unit and Playwright tests pass.
- **Not verified:** these APKs were not installed on a physical phone; the Android 7/8 upgrade path was not run; providers that need a key (Tavily, Brave, Exa and the rest), Crawl4AI and MCP servers were only tested with simulated responses.
- There is still no Google Play listing.
