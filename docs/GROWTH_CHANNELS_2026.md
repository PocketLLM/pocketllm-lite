# Growth Channels Playbook — October 2026

Companion to `docs/GROWTH_STRATEGY.md` and the pinned tracker (#376). Written 2026-10-23 after the
F1–F15 + R1–R15 issue filings. Not yet published: every external action is for the maintainer to
execute under their own account. Organic only — no purchased stars, fake accounts, or unverifiable claims.

## 0. The one rule

**Do not launch before R1 lands.** The P0 release issue (#377) is the funnel: every channel below sends
people to `releases/latest`, and today that has no signed APK. One bad first impression per channel is
all a channel gives you (`docs/GROWTH_STRATEGY.md`).

Launch order: **R1 (#377) → R2 (#378 topics/desc/art) → R3 (#379 launch kit) → channels below.**

## 1. Where the PRODUCT gets listed (user acquisition, ranked)

| Priority | Channel | What to do | Effort | Why / expected yield |
| --- | --- | --- | --- | --- |
| 1 | **Reddit r/LocalLLaMA** | "Showcase" post: honest comparison table vs PocketPal/MLC/ChatterUI (RAG, citations, audit log, tool calling = our uniques) | Low | The single densest on-device-LLM audience; previous local-LLM-app posts regularly hit the front page |
| 2 | **Awesome-list PRs** | Ready drafts: `docs/pr_submissions/PR_awesome_ollama.md` (+ awesome-local-ai). New: EndoTheDev/Awesome-Ollama *Mobile Apps* table lists almost nothing for Android — near-certain merge. Also `awesome-local-llms` (11k+ repos, llmrepos.com syndicates it weekly) | Low | Evergreen discovery; drives GitHub Explore + SEO too |
| 3 | **GitHub Topics surface** | R2's 15–20 topics (`local-llm`, `on-device-ai`, `ollama`, `rag`, `gguf`…) — people browse topics more than search | Trivial | Passive but permanent |
| 4 | **Hacker News — Show HN** | Weekday 8–10am ET, factual title ("Show HN: On-device Android AI chat with RAG, tool calling and a visible network audit log"). Disclose new project; never use launch-y adjectives | Medium | Spike of stars + contributors if it hits; high variance |
| 5 | **AlternativeTo entry** | Create the app page, list as alternative to ChatGPT/PocketPal/Ollama apps, request the 3 uniques | Low | "Best free ChatGPT alternative offline android"-style SEO queries land here |
| 6 | **XDA Developers forum thread** | Post in the apps section: sideload audience, tolerant of APK installs, technical reviewers live here | Low | Medium steady trickle; XDA articles on local-LLM apps are frequent (androidpolice 2026-10 example) |
| 7 | **Lemmy (c/local_llama, c/foss), Mastodon #LocalLLM, r/fossdroid, r/deGoogle** | Same showcase post, adapted | Low | Small but FOSS-aligned; thematically perfect for the privacy story |
| 8 | **YouTube mid-tier reviewers** | Pitch the 5-minute setup to mid-size local-AI/privacy channels (not the giant ones); offer the record-me script from #384 device-drive | Medium | One 30k-view video ≈ hundreds of installs; local-LLM mobile reviews exist and are underserved |
| 9 | **Devhunt / Uneed / Product Hunt** | Dev tools deserve Devhunt; save PH for a v2.0 milestone (agentic platform) with an Android-friendly preview page | Medium | Secondary spikes; PH only converts with polished assets (R2) |
| 10 | **IzzyOnDroid → F-Droid** | **Blocked today**: Syncfusion PDF (non-OSI) + Cactus license unclear. R6 (#382) + F13/license clarity are the gate | High | F-Droid audience is the bullseye for "audit log + strict offline"; revisit after R6 |
| — | **Google Play** | Optional later: closed testing → production listing. Needs signing policy clean (R1) + policy review of AI features | High | Largest distribution surface; hold until FOSS posture questions are settled |
| — | **Localization posting** | After R10 (#386): short posts in es/zh/ja/ko communities (V2EX, Qiita, Reddit right-language subs) | Medium | Only worth it after translations are real |

**Works-on-X claims unlock everything:** every R8 (#384) device row is a new honest claim ("runs on a
mid-range 6GB phone at X tok/s") usable in README, Reddit posts, and reviewer pitches.

## 2. Where the ISSUES get listed (contributor acquisition, ranked)

| Priority | Channel | What to do | Why |
| --- | --- | --- | --- |
| 1 | **Hacktoberfest (NOW — it's October)** | Register the repo on hacktoberfest.com, tag #386 translations (+ other labeled docs/code tasks). Translations are perfectly eligible PRs | Monthly inflow of first-timers; the timing window closes ~Oct 31 |
| 2 | **Auto-indexing aggregators** | Claim the repo on: `helpwanted.dev`, `findopensource.dev`, `goodfirstissue.dev`, CodeTriage | They crawl `help wanted`/`good first issue` labels automatically — R/F issues already qualify |
| 3 | **up-for-grabs.net** | Open a listing PR once ≥5 curated issues are stable (we have 10+) | Curated directory with its own PR per project |
| 4 | **README work-for-localhost link** | Link the filtered good-first-issue view: `https://github.com/PocketLLM/pocketllm-lite/issues?q=is%3Aissue+state:open+label%3A%22good+first+issue%22` | GitHub surfaces the "Contribute" button when labels exist |
| 5 | **Device-evidence calls** | r/androiddev + the XDA thread: "18 minutes, no code, your model row in the repo" (#384). Highest conversion contributor funnel this project has | Phone owners far outnumber Flutter devs |
| 6 | **Dev.to / Hashnode** | Publish the "your first PR here in 30 minutes" walkthrough (#381/#390 are ideal warm-ups); keep the AI-claims honesty rules | Crossposts into aggregators; evergreen |
| 7 | **GSSoC / SWoC (student programs)** | Register when the windows open (GSSoC ~Feb–Jun, SWoC winter); R10 translations + R9 a11y fixes are ideal program tasks | Hundreds of student contributors per program; requires active mentorship — only do it if responses stay <48h |
| 8 | **`good first issue` quality bar** | Never open issues "for the tracker"; every GFI must have files-to-touch, checks, and a reviewer within 48h (`CONTRIBUTOR_GROWTH.md` rule) | Dead+abandoned first issues actively repel contributors |

## 3. Where USERS specifically come from (expected funnel shape)

1. **Reddit/HN showcase spikes** → the biggest single-day bursts; quality of first-run (5-minute model
   onboarding + RAM-fit R11) decides the conversion.
2. **Evergreen listings** (topics, awesome lists, AlternativeTo, llmrepos) → the long tail; slow but
   compounding — this is where a 200-star repo earns a 1,000-star year.
3. **Comparison articles** — Pitch tech media that maintains "best local LLM Android app" listicles
   (promptquorum.com and unstore.io formats from the 2026-10 scan). One added row in their comparison
   table is worth more than a tweet-paced cycle.
4. **F-Droid/IzzyOnDroid audiences** — blocked by R6 today; these are our demographic twin (strict
   offline + audit log), so R6 is a distribution issue, not just a licensing one.
5. **Localization + FOSS communities (zh/ja/es)** — after R10 lands, the multilingual post round is the
   cheapest new-audience expansion available.
6. **Reviewer videos** — convert once the "works on" matrix (#384) has 3+ device rows of evidence.

## 4. 30/60/90 execution summary

- **Now → R1 landed:** sign key (#377), topics/description/art (#378), register Hacktoberfest, claim
  aggregators, keep the device-drive (#384) recruiting quietly in r/androiddev.
- **R1 + 30 days:** awesome-list PRs shipped (#379), r/LocalLLaMA showcase + XDA thread, AlternativeTo
  entry, first matrix rows in README.
- **+60 days:** Show HN (with device matrix + R11 fit badges as the demo), reviewer outreach, Lemmy/
  Mastodon round, first translation PRs merged (#386).
- **+90 days:** reassess F-Droid eligibility post-R6, plan Play Store private track, decide the
  Product Hunt/Devhunt moment against the v2.0 agentic release (F8/F9).
