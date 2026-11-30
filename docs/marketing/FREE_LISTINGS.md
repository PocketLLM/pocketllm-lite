# Free listing and submission kit

Prepared 2026-11-30 for PocketLLM Lite v1.0.58. This is a copy-and-checklist
document, not a record of submissions. Nothing here has been posted unless
noted.

**No paid placements.** Listings that charge for review, ranking, expedite
queues, or a "featured" slot are excluded—including TAAFT (TheresAnAIForThat,
$49) and Toolify ($99). If a directory offers a free queue next to a paid
fast-track, use the free queue and decline every upsell.

**Canonical website URL:** `https://pocketllm-lite.vercel.app` (we are using
the Vercel production domain; do not submit `pocketllm.app` or Vercel preview
URLs).

Companion documents:

- `docs/GROWTH_STRATEGY.md` and `docs/GROWTH_CHANNELS_2026.md` — channel
  priorities and the "do not launch before R1" rule.
- `docs/marketing/LAUNCH_ASSETS.md` — older claim register, Show HN and Reddit
  drafts.
- `docs/marketing/PLAY_LISTING_COPY.md` — Google Play copy, Data Safety draft
  and asset checklist.
- `docs/KNOWN_LIMITATIONS.md` — the source of every limit repeated below.

## 0. The gate

The GitHub APKs are **debug-signed engineering builds**. There is no production
signing key and no Play listing. The growth plan calls the signing decision R1,
and says not to launch before it lands. That rule still applies.

Use this split:

| Channel type | Can it go now? | Why |
| --- | --- | --- |
| Project directories that link the repository (OpenAlternative, LibHunt, awesome lists) | Yes, after re-reading the list rules | They list open-source software, not an installable store app. The README and this site already disclose the signing caveat. |
| Existing listings to claim/update (AltStack, PromptQuorum) | Yes | Both already list PocketLLM Lite; updating to v1.0.58 + canonical `pocketllm-lite.vercel.app` corrects stale info. |
| Product directories that present an Android download (AlternativeTo, SaaSHub, TopAI, FutureTools, Dang.ai, etc.) | **Hold until R1** | The first impression would be a debug-signed APK with no update channel. |
| Community launch posts (Hacker News, Reddit, XDA, Product Hunt, BetaList, Uneed, Microlaunch, Peerlist) | **Hold until R1** | Same reason; the growth plan explicitly sequences these after signing. Product Hunt is better held for the v2.0 milestone. |
| Articles (DEV, Hashnode, Medium) | Yes | Each article links back with `rel="canonical"` to `https://pocketllm-lite.vercel.app/blog/...`. It is documentation, not an install pitch. |

A directory listing is a promise. If the only download is an engineering build,
the honest listing has to say so, and that undermines the listing's purpose.
Wait for the key.

## 1. GitHub repository & Obtainium setup (do now)

- **Repository topics to set on GitHub:**
  `flutter`, `offline-ai`, `ollama`, `local-llm`, `privacy`, `gguf`, `llama-cpp`, `android`, `rag`, `open-source`
- **Files added at repo root:**
  - `obtainium.json` — lets Obtainium users track GitHub `arm64-v8a` APK releases directly.
  - `AUTHORS.md` — attributes creator/maintainer Prashant C (`@Mr-Dark-debug`) and contributors.
  - `SECURITY.md` — already present at repo root.

## 2. Approved copy blocks

Use these verbatim. They are checked against the repository and the site. Do not
add adjectives ("blazing fast", "military-grade", "#1") or claims that are not in
the evidence list in section 3.

### Name

`PocketLLM Lite`

### One-liner (71 characters, fits most directory taglines)

`Offline AI chat for Android. GGUF models on-device. No account. No ads.`

### Short description (72 characters, under the 80-character Play limit)

`Run GGUF AI models offline on Android. No account, no ads, no analytics.`

### 50-word description

> PocketLLM Lite runs GGUF language models on an Android phone through
> llama.cpp. Chats, documents and memories stay on the device. Connect your own
> Ollama or OpenAI-compatible server if you prefer. Strict Offline blocks
> non-loopback requests, and a network audit shows what the app attempted. MIT
> licensed, no account, no analytics SDKs.

### 150-word description

> PocketLLM Lite is a local-first AI workspace for Android 7.0 and newer.
> Download a GGUF model and it runs on the phone through llama.cpp; chats,
> documents and memories stay on the device. Ten starter models are pinned with
> their byte size and SHA-256, and you can import your own GGUF file.
>
> Ask questions about PDF, TXT, Markdown and CSV files and get answers with page
> or section citations. Personas, skills and confirmed local tools cover notes,
> alarms, files and other device actions. Optional on-device Whisper dictation
> and system text-to-speech are included.
>
> If you already run a model server, connect Ollama or any OpenAI-compatible
> endpoint. Strict Offline refuses non-loopback requests and policy-aware link
> handoffs, and the network audit lists what the app attempted.
>
> There is no account, no advertising, no analytics and no crash-reporting SDK.
> A regression test in the repository enforces that policy. The project is MIT
> licensed and the source is public.

### 300-word description

> PocketLLM Lite is an open-source, local-first AI workspace for Android. It
> runs GGUF language models on the phone through llama.cpp, so a chat does not
> need an account, a cloud service or a connection.
>
> **On-device chat.** Ten starter models are pinned with their size, SHA-256 and
> upstream licence. Downloads are verified byte for byte, and a mismatch is
> rejected. You can also import a GGUF file you already have. The app shows which
> model is answering and whether it is running locally or on a server you
> configured.
>
> **Documents with sources.** Import PDF, TXT, Markdown and CSV files, then ask
> questions and open the page or section a citation points to. Keyword retrieval
> works without an embedding model; semantic and hybrid retrieval use a
> compatible embedding bundle.
>
> **Your runtime, your choice.** Run locally, or connect Ollama or an
> OpenAI-compatible endpoint. The app warns before connecting to a remote host.
>
> **A boundary you can inspect.** Strict Offline blocks non-loopback
> application requests and policy-aware HTTP(S) link handoffs. The network audit
> records what the app attempted. Loopback stays available by design, so a local
> server on the same phone can still work.
>
> **More than chat.** Personas, skills, confirmed local tools, encrypted .pllm
> backups, on-device Whisper dictation and system text-to-speech. An optional
> local OpenAI-compatible API serves other apps on the device with bearer
> authentication.
>
> **No measurement SDKs.** No ads, no analytics, no crash reporting. A regression
> test scans the dependency manifest and source imports for those SDKs.
>
> **Honest limits.** The only measured phone is a Pixel 10 (Tensor G5, 12 GB,
> Android 17, CPU only); five models were benchmarked. Speed on other phones is
> unknown. The GitHub APKs are debug-signed engineering builds, not Play Store
> artifacts. The arm64-v8a build contains the on-device runtime; armeabi-v7a is
> server-only. Android 7.0 or newer. No iOS, web, Wear OS or Android Auto app.
>
> Source, issues and release notes: https://github.com/PocketLLM/pocketllm-lite

### Categories and tags

- Primary category: Productivity
- Secondary: Developer Tools, Utilities
- Tags/keywords: `local llm`, `offline ai`, `on-device ai`, `android`,
  `gguf`, `llama.cpp`, `ollama client`, `private ai`, `open source`,
  `document qa`, `ai chat`, `no analytics`

### Alternative-to fields

Only use these where the directory asks what the app replaces:

- ChatGPT — for offline, on-device chat (not a feature-for-feature replacement)
- PocketPal AI — another on-device GGUF app
- Ollama — if the user wants a local server, PocketLLM Lite is a client
- MLC Chat — another on-device runtime, with a different model format

Do not claim to replace cloud assistants for image generation, web browsing,
voice cloning, team collaboration or sync. PocketLLM Lite does none of those.

## 3. Claims register for listings

| Claim | Evidence | Use? |
| --- | --- | --- |
| Runs GGUF models on-device through llama.cpp | `llamadart` 0.21.0; Pixel 10 benchmark, 2026-11-26 | Yes |
| Ten starter models pinned with size and SHA-256 | `lib/services/gguf_starter_catalog.dart` | Yes |
| Document Q&A with page/section citations | `rag_service.dart`, ingestion tests | Yes |
| Keyword search works without an embedding model | `docs/KNOWN_LIMITATIONS.md` | Yes |
| Semantic/hybrid search needs a compatible embedding bundle | `docs/KNOWN_LIMITATIONS.md` | Yes |
| Strict Offline blocks non-loopback requests and link handoffs | network policy service and tests | Yes, with "application-level, not a device firewall" |
| Network audit records attempts | `network_audit` implementation and tests | Yes |
| No ads, analytics or crash-reporting SDKs | regression test `no_ads_or_analytics_test.dart` | Yes |
| Optional local OpenAI-compatible API with bearer auth | `openai_server_service.dart` and tests | Yes |
| Encrypted .pllm backups | backup service and tests | Yes |
| On-device Whisper dictation | Cactus Whisper bundle; **quality not verified on a phone** | Yes, with that caveat if the field is long enough |
| Pixel 10 speeds: 27.6 tok/s SmolLM2 360M; 18.8 Qwen3 0.6B; 18.3 Gemma 3 1B; 19.4 Llama 3.2 1B; 14.9 Qwen3 1.7B | `docs/DEVICE_COMPATIBILITY.md` | Yes, always with device and CPU-only context |
| "100% offline" | false in general: downloads, web search and remote servers exist | **No** |
| "End-to-end encrypted" | not true; local data is not E2E encrypted | **No** |
| "Anonymous" | not a supported claim | **No** |
| "Audited" | no third-party security audit exists | **No** |
| "Production-signed" | false today | **No** |
| "Runs on any Android phone" | armeabi-v7a has no local runtime | **No** |
| "Works on iOS" | no iOS build | **No** |
| Speed or battery numbers for other phones | none measured | **No** |

## 4. Complete free directory matrix

Costs are the listing's own; verify the current form before submitting. Never
pay for expedited review or featured slots.

### Claim / update existing pages (Ready now)

| Channel | Action | Copy / template | Notes |
| --- | --- | --- | --- |
| AltStack | Claim + update to v1.0.58 | 150-word description + `https://pocketllm-lite.vercel.app` | Update runtime note to `llama.cpp` (GGUF) + legacy Cactus support. |
| PromptQuorum | Reply + request re-review | Note v1.0.58 updates (`llama.cpp` GGUF, Liquid Glass UI, benchmarks, `/privacy`, `/terms`, `/security`) | Link directly to `/benchmarks` and `/download`. |

### Free open-source & article channels (Ready now)

| Channel | Cost | What it needs | Notes |
| --- | --- | --- | --- |
| OpenAlternative (`openalternative.co`) | Free queue | Repository URL, name, description, logo | Decline featured placement. |
| LibHunt (`libhunt.com`) | Free | Repository URL + GitHub topics | Claim existing project rather than creating a duplicate. |
| Awesome lists | Free | One-line entry and a PR | Drafts: `docs/pr_submissions/PR_awesome_ollama.md`, `PR_awesome_local_ai.md`. Also check Awesome Flutter, Awesome Privacy, Awesome Android FOSS. |
| GitLab mirror | Free | Public mirror of repo | Secondary index; keep README pointing to GitHub releases. |
| DEV (`dev.to`) | Free | Article + canonical URL | Syndicate all 8 `/blog/*` posts with `canonical_url` pointing to `https://pocketllm-lite.vercel.app/blog/...`. |
| Hashnode | Free | Article + canonical URL | Mirror DEV posts with canonical set to `https://pocketllm-lite.vercel.app/blog/...`. |
| Medium | Free | Opinion / privacy angle + canonical URL | Syndicate privacy/no-analytics/offline posts with canonical pointing back to the site. |

### Free AI tool & software directories (Hold until R1 signing lands)

| Channel | Cost | Notes |
| --- | --- | --- |
| AlternativeTo (`alternativeto.net`) | Free | List as alternative to ChatGPT, PocketPal AI, Ollama, MLC Chat. |
| SaaSHub (`saashub.com`) | Free | Decline paid promotion; verify backlink rules against CSP. |
| TopAI.tools | Free queue | Use free queue only; skip paid fast-track. |
| FutureTools (`futuretools.io`) | Free | Manual review. |
| Futurepedia | Free tier (if open) | Skip paid expedite. |
| AIToolsRecap | Free | Free listing + comparison placement. |
| Dang.ai | Free | Check badge requirements against CSP before adding any badge. |
| Supertools / AIToolHunt / GoodAITools / AIBase / AI Valley | Free | Free queues only. |
| OpenFuture.AI | Free | Open-source focused directory. |
| Turbo0 / Twelve.tools / Fazier | Free | Free dofollow queues only. |
| Slant | Free | Answer / add to "Best offline AI app for Android". |
| Capterra / G2 | Free profile | Create free profile once R1 / store listing is ready. |

### Free launch boards & community (Hold until R1 signing lands)

| Channel | Cost | Notes |
| --- | --- | --- |
| Hacker News — Show HN | Free | Existing draft in `docs/marketing/LAUNCH_ASSETS.md`. Disclose you are the maintainer. |
| Indie Hackers | Free | Founder story post linking `https://pocketllm-lite.vercel.app`. |
| BetaList / Uneed / Microlaunch / TinyLaunch / Peerlist | Free queue | Free launch queues only; hold until R1. |
| Reddit / XDA / Stack Overflow | Free | Help-first answers (`r/LocalLLaMA`, `r/Ollama`, `r/privacy`, `r/degoogle`, `r/fossdroid`, `r/FlutterDev`), 90/10 non-promotional. |
| Product Hunt | Free | Hold for v2.0 milestone. |

### Blocked / Excluded

| Channel | Status | Reason |
| --- | --- | --- |
| F-Droid / IzzyOnDroid | **Blocked** | `llamadart` fetches native archives at build time (non-reproducible), plus Syncfusion community licence and proprietary ML Kit OCR (`docs/KNOWN_LIMITATIONS.md`). |
| Google Play | **Blocked** | Needs production signing key, Play flavor without `READ_SMS`/`SEND_SMS`/`REQUEST_INSTALL_PACKAGES`/`ota_update`, and closed testing (`docs/marketing/PLAY_LISTING_COPY.md`). |
| TAAFT ($49) / Toolify ($99) / paid queues | **Excluded** | Paid placements are explicitly excluded. |

## 5. Blog syndication canonical checklist (DEV.to & Hashnode)

Publish on `https://pocketllm-lite.vercel.app/blog/...` first (already live),
then syndicate 2+ days later with the exact canonical URL:

1. `https://pocketllm-lite.vercel.app/blog/ollama-on-android-termux`
2. `https://pocketllm-lite.vercel.app/blog/airplane-mode-ai-android-2026`
3. `https://pocketllm-lite.vercel.app/blog/gguf-vs-cactus-bundles`
4. `https://pocketllm-lite.vercel.app/blog/local-rag-pdf-android`
5. `https://pocketllm-lite.vercel.app/blog/local-openai-api-android`
6. `https://pocketllm-lite.vercel.app/blog/building-flutter-on-device-llm-app`
7. `https://pocketllm-lite.vercel.app/blog/how-we-benchmark-on-real-phones`
8. `https://pocketllm-lite.vercel.app/blog/audit-network-traffic-netguard`
9. `https://pocketllm-lite.vercel.app/blog/no-analytics-policy`
10. `https://pocketllm-lite.vercel.app/blog/pixel-10-llama-cpp-benchmark`
11. `https://pocketllm-lite.vercel.app/blog/debug-signed-apks`
12. `https://pocketllm-lite.vercel.app/blog/strict-offline-is-not-airplane-mode`

## 6. Per-channel form answers

These are the fields most directories ask for. Copy them exactly; change only
what the form requires.

- **Product name:** PocketLLM Lite
- **Website:** https://pocketllm-lite.vercel.app
- **Repository:** https://github.com/PocketLLM/pocketllm-lite
- **Author / Maintainer:** Prashant C (`https://github.com/Mr-Dark-debug`)
- **Platform:** Android 7.0 and newer
- **Price:** Free
- **Licence:** MIT
- **Contact:** prashantc592114@gmail.com
- **Privacy policy:** https://pocketllm-lite.vercel.app/privacy
- **Terms:** https://pocketllm-lite.vercel.app/terms
- **Download:** https://pocketllm-lite.vercel.app/download
- **Changelog:** https://pocketllm-lite.vercel.app/changelog
- **Benchmarks:** https://pocketllm-lite.vercel.app/benchmarks
- **Short description:** the 72-character line above
- **Long description:** the 150-word block above (use the 300-word block only
  where the form allows it)

### Suggested screenshots (use only current UI)

Prefer captures from a production Play build on a real phone once R1 lands.
Until then, these repository captures show the current v1.0.58 UI:

1. `docs/screenshots/android/v1-0-58-onboarding-globe-light.png` — 3D onboarding
2. `docs/screenshots/android/v1-0-58-onboarding-shark-ready.png` — Ocean Dark onboarding
3. `docs/screenshots/android/v1-0-58-chat-shark-empty.png` — underwater empty chat
4. `docs/screenshots/android/v1-0-58-model-setup-sheet.png` — 4-path model setup
5. `docs/screenshots/android/v1-0-57-sidebar.png` — frosted Liquid Glass sidebar
6. `docs/screenshots/android/v1-0-50-tools-tab.png` — tools & app permissions

## 7. Submission rules

1. One listing per directory. Claim an existing page instead of creating a duplicate.
2. Always use `https://pocketllm-lite.vercel.app` (never a Vercel preview URL).
3. No paid review, no paid featured slot, no paid "expedite".
4. No invented reviews, ratings, user counts, or download counts.
5. No "#1", "best", "fastest", or "most private" claims.
6. Disclose that the project is open source and that the GitHub APKs are debug-signed where the listing is about the download.
7. Update or remove a listing when the facts change.
8. Never add a directory badge script that breaks CSP or phones home.
9. Keep the submission log below updated.

## 8. Submission log

| Date | Channel | Listing URL | Copy used | Account | Status | Follow-up |
| --- | --- | --- | --- | --- | --- | --- |
|  | AltStack |  | 150-word |  | Claim + update |  |
|  | PromptQuorum |  | Re-review note |  | Reply + re-review |  |
|  | OpenAlternative |  | 150-word |  | Not submitted |  |
|  | LibHunt |  | 50-word |  | Not submitted |  |
|  | DEV |  | 12 articles |  | Ready to syndicate |  |
|  | Hashnode |  | 12 articles |  | Ready to syndicate |  |
|  | SaaSHub |  | 150-word |  | Hold: R1 |  |
|  | AlternativeTo |  | 150-word |  | Hold: R1 |  |
|  | TopAI.tools |  | 72-char + 150-word |  | Hold: R1 |  |
|  | FutureTools |  | 150-word |  | Hold: R1 |  |
|  | Show HN |  | Launch draft |  | Hold: R1 |  |
|  | r/LocalLLaMA |  | Launch draft |  | Hold: R1 |  |
|  | XDA |  | Launch draft |  | Hold: R1 |  |
|  | Product Hunt |  | Launch draft |  | Hold: v2.0 |  |

## 9. What would change the gate

R1 is complete when all of these are true:

- A production keystore exists offline and is not in the repository.
- The certificate fingerprint is published.
- The release APK/AAB is signed with it and the signature is verified.
- The update path from the current debug builds is documented and tested
  (backup, uninstall, install, restore).
- The download page and README say which certificate the current build uses.
