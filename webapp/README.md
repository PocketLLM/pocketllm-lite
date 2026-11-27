<div align="center">

<img src="public/pocketllm-website/assets/logo.png" width="76" alt="PocketLLM Lite logo" />

# PocketLLM Lite Web Edition

**Your AI, on your terms.** The complete web app with a local-first AI workspace in one Next.js project.

![Next.js 16](https://img.shields.io/badge/Next.js-16-black) ![TypeScript](https://img.shields.io/badge/TypeScript-5-3178C6) ![Tailwind CSS](https://img.shields.io/badge/Tailwind-4-38BDF8) ![shadcn/ui](https://img.shields.io/badge/shadcn%2Fui-New%20York-18181B)

<img src="public/pocketllm-website/assets/hero-local-ai.webp" alt="PocketLLM Lite — local AI hero" width="880" />

</div>

---

## What's in this folder

The website lives in `src/features/site` (hero halftone field, fluid stat cards, footer landscape, pages). It loads nothing from third parties and sends strict security headers (`next.config.ts`).


One Next.js app, two surfaces:

| URL | What you get |
|---|---|
| `/` | The marketing website — hero, features, runtime journey, docs, downloads, releases, changelog, terms & privacy |
| `#/features`, `#/docs`, `#/releases`, `#/changelog` | Product pages, documentation, downloads (from a build-time GitHub snapshot) and version history |
| `#/app` | **Coming soon.** The web chat is not offered yet; this route shows a coming-soon page. The workspace code stays in `src/features/app` but is not routed. |

Everything runs from a single page — hash routing keeps the app client-side and fully static-safe, with no AI backend — the only server route is a Hugging Face search proxy (`/api/hf`).

## Run it locally (2 minutes)

**Prerequisites:** [Node.js 20+](https://nodejs.org) (or [Bun](https://bun.sh) 1.1+).

```bash
cd webapp

# install dependencies (any one of these)
npm install          # or: bun install | pnpm install

# start the dev server
npm run dev          # or: bun run dev

# open
http://localhost:3000
```

Optional environment:

```bash
cp .env.example .env
```

**No database required.** All app data (chats, documents, settings, memories) lives in your **browser's IndexedDB** — that's the local-first design.

## Deploy to Vercel

### Option A — via GitHub (recommended, ~5 minutes)

```bash
cd webapp
git init
git add -A
git commit -m "PocketLLM Lite web edition"
git remote add origin https://github.com/<your-user>/pocketllm-web.git
git push -u origin main
```

Then:

1. Open [vercel.com/new](https://vercel.com/new) and **Import** the repository.
2. Framework preset is auto-detected as **Next.js** — keep the defaults.
3. *(Optional)* Add the environment variable `DATABASE_URL=file:./db/custom.db` (see note above — the app runs fine without it).
4. Click **Deploy**. Every future push to `main` auto-deploys; PRs get preview URLs.

### Option B — via the Vercel CLI

```bash
npm i -g vercel
cd webapp
vercel          # first run: link the project, confirm defaults
vercel --prod   # promote to production
```

### What works on Vercel — honest notes

- ✅ **Marketing site** — fully static, CDN-served, instant.
- ✅ **The `#/app` workspace** — all views, IndexedDB persistence, model discovery via `/api/hf`, PWA offline support.
- ✅ **AI runs on runtimes you control** — there is no hosted model and no AI backend. Connect Ollama or any OpenAI-compatible endpoint in *Providers*. Chat, titles, follow-ups, prompt enhancement and memory extraction all call that runtime directly from the browser (through the policy-checked NetworkGateway).
- ✅ **Web search** — runs in the browser: Wikipedia by default, Tavily if you add your own key (*Settings → Tools*).
- ✅ **Speech-to-text** — on-device Whisper (Transformers.js in a Web Worker). A ~40 MB model downloads once from Hugging Face, then works offline.
- ℹ️ Until a model is connected, chats use the **Offline Sandbox** (canned replies) and helper features fall back to local templates.

Full guide with custom domains, DNS, and a troubleshooting table: [`docs/VERCEL_DEPLOYMENT.md`](docs/VERCEL_DEPLOYMENT.md).

## The `#/app` workspace — feature map

- 💬 **Chats** — streaming replies, branches, tags, stars, drafts, full-text search, slash commands, follow-up suggestions, jump-to-context, export (Markdown/JSON)
- 🧠 **Knowledge** — import PDF / TXT / Markdown, chunking + embeddings, retrieval tester, scoped "ask your documents" chat
- 📦 **Models** — Hugging Face discovery, downloads with progress, model detail pages, runtime switching
- 🎭 **Personas · Prompts · Skills** — full CRUD, import/export
- 🔬 **Lab** — prompt lab, side-by-side model compare, benchmarks
- 🗒️ **Notes** — markdown editor with live preview
- 🧩 **Memories** — persistent facts with usage tracking
- 📊 **Activity** — usage sparklines and per-day stats
- 🔊 **Audio** — text-to-speech and speech-to-text
- 🌐 **Network** — gateway controls, strict-offline mode, request audit log
- 🔐 **Backup** — encrypted `.pllm` vault (PBKDF2 600k iterations + AES-256-GCM), full export/import
- 🎨 **Appearance** — light / dark / system themes, compact / medium / expanded densities
- ⌨️ **Command palette**, keyboard shortcuts, `pocketllm://` deep links, installable PWA

## Tech stack

| Layer | Tech |
|---|---|
| Framework | Next.js 16 (App Router — one page, hash-routed SPA) |
| Language | TypeScript 5 |
| UI | Tailwind CSS 4 · shadcn/ui (New York) · Lucide icons · Framer Motion |
| State | Zustand + IndexedDB repositories (client-side persistence) |
| AI | Client-side runtimes you connect: Ollama, OpenAI-compatible, Offline Sandbox · on-device Whisper (Transformers.js) |

## Project structure

```
webapp/
├── src/
│   ├── app/                  # the single page + the /api/hf proxy
│   │   ├── page.tsx          # everything mounts here
│   │   └── api/              # hf (Hugging Face search proxy)
│   ├── features/
│   │   ├── marketing/        # landing, docs, releases, legal pages
│   │   └── app/              # the #/app workspace (25+ views)
│   ├── components/ui/        # shadcn/ui primitives
│   ├── hooks/                # use-toast, use-mobile
│   └── lib/                  # hash router, event bus, repositories, services, crypto
├── public/                   # logo, manifest, sw.js, marketing images (webp)
├── docs/                     # deployment, integration & marketing guides
├── .env.example              # env template (optional vars only)
└── README.md                 # you are here
```

## Scripts

| Command | What it does |
|---|---|
| `npm run dev` | Dev server on [localhost:3000](http://localhost:3000) |
| `npm run build` | Production build (standalone output) |
| `npm start` | Serve the production build |
| `npm run lint` | ESLint (Next.js rules) |
| `npm test` | Unit tests (Vitest) |
| `npm run test:e2e` | Browser tests (Playwright; run `npx playwright install chromium` once) |

> Using Bun? Swap `npm run X` for `bun run X`. The included `bun.lock` pins the exact dependency versions this app was built and tested with — Vercel picks it up automatically and installs with Bun. If you prefer npm, delete `bun.lock` and commit `package-lock.json` instead.

## Documentation

| Doc | What's inside |
|---|---|
| [`docs/VERCEL_DEPLOYMENT.md`](docs/VERCEL_DEPLOYMENT.md) | Vercel hosting (static marketing site **or** this full web edition), env vars, custom domain, troubleshooting |
| [`docs/INTEGRATION_GUIDE.md`](docs/INTEGRATION_GUIDE.md) | Keep the static site and this web edition in sync — exact diffs, plain-HTML snippets, smoke-test checklist |
| [`docs/MARKETING_PLAYBOOK.md`](docs/MARKETING_PLAYBOOK.md) | Positioning, voice rules, ready-to-post LinkedIn/X/Reddit copy, 2-week launch calendar |

## FAQ

**Do I need a database or an account system?**
No. PocketLLM Lite is local-first: your data stays in your browser, exportable as encrypted `.pllm` backups. No sign-up, no server state.

**Can I chat with a real model?**
Yes. Run [Ollama](https://ollama.com) locally and point the app to it (*Models → Runtime*), or configure any OpenAI-compatible endpoint. There is no built-in hosted model, so you always bring your own runtime; until then the Offline Sandbox lets you explore the app.

**I only want the static marketing site.**
That's the separate `pocketllm-website.zip` (plain HTML/CSS, zero build step). This zip is the full web edition.

**Why does the first load feel instant on repeat visits?**
The app registers a service worker (`public/sw.js`) and is an installable PWA — it works offline once visited.

---

<div align="center">

Made with ☕ &nbsp;·&nbsp; PocketLLM Lite — *Your AI, on your terms.*

</div>
