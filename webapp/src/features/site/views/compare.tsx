import Link from 'next/link';
import type { ReactNode } from 'react';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  LICENSE_URL,
  SITE_NAME,
} from '../config';
import {
  CtaBand,
  FaqList,
  PageHero,
  Prose,
  RelatedGrid,
  SectionHead,
  Sources,
} from '../page-parts';
import { JsonLd, faqPage, webPageSchema } from '../structured-data';
import { getLatestVersion } from '../releases-server';

type Faq = { question: string; answer: string };

type Row = { label: string; us: ReactNode; them: ReactNode };

function CompareTable({
  them,
  rows,
  caption,
}: {
  them: string;
  rows: Row[];
  caption: string;
}) {
  return (
    <div className="table-wrap">
      <table className="data-table">
        <caption className="visually-hidden">{caption}</caption>
        <thead>
          <tr>
            <th scope="col">Question</th>
            <th scope="col">Blorple</th>
            <th scope="col">{them}</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={row.label}>
              <th scope="row">{row.label}</th>
              <td>{row.us}</td>
              <td>{row.them}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function ChoiceCards({
  them,
  themItems,
  usItems,
}: {
  them: string;
  themItems: string[];
  usItems: string[];
}) {
  return (
    <div className="compare-grid">
      <div className="compare-card">
        <h2>Choose {them} if…</h2>
        <p className="muted-note">The honest case for the other app.</p>
        <ul>
          {themItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
      </div>
      <div className="compare-card">
        <h2>Choose Blorple if…</h2>
        <p className="muted-note">The case this project is built for.</p>
        <ul>
          {usItems.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
      </div>
    </div>
  );
}

function Verdict({ children }: { children: ReactNode }) {
  return (
    <div className="verdict">
      <strong>Verdict</strong>
      {children}
    </div>
  );
}

function ComparisonFaq({
  items,
  path,
}: {
  items: Faq[];
  path: string;
}) {
  return (
    <>
      <JsonLd
        data={faqPage(
          items.map((item) => ({
            question: item.question,
            answer: item.answer,
          }))
        )}
      />
      <div className="section" style={{ paddingBottom: 0 }}>
        <SectionHead
          eyebrow="Questions"
          title={
            <>
              <span className="display-muted">The comparison,</span> in plain
              language.
            </>
          }
        />
        <FaqList
          items={items.map((item) => ({
            question: item.question,
            answer: <p>{item.answer}</p>,
          }))}
        />
      </div>
      <p className="muted-note" style={{ marginTop: 18 }}>
        Comparison last checked {CONTENT_UPDATED}. Facts come from each
        project&apos;s own documentation; product pages change. Read the sources
        below before you decide.
      </p>
      <span hidden data-compare-path={path} />
    </>
  );
}

/* ================================================================== */
/* Compare hub                                                        */
/* ================================================================== */

const HUB_LINKS = [
  {
    label: 'Roundup',
    title: 'Best offline AI apps for Android in 2026',
    body: 'Side-by-side comparison of Blorple, PocketPal AI, Pocket LLM, MLC Chat and Ollama by features, privacy and price.',
    href: '/compare/best-offline-ai-apps-android-2026',
  },
  {
    label: 'Comparison',
    title: 'Blorple vs PocketPal AI',
    body: 'PocketPal supports iOS and app stores; Blorple delivers GGUF + LiteRT-LM, hybrid PDF RAG, 20+ Android tools, MCP servers, Image Studio, offline translation and a free /ui server on Android.',
    href: '/compare/blorple-vs-pocketpal-ai',
  },
  {
    label: 'Comparison',
    title: 'Blorple vs Pocket LLM',
    body: 'Both support GGUF and LiteRT on Android. Blorple includes Image Studio, 59-language translation, browser /ui chat, hybrid RAG citations, MCP servers and encrypted backups free with zero Pro tier.',
    href: '/compare/blorple-vs-pocket-llm',
  },
  {
    label: 'Comparison',
    title: 'Blorple vs MLC LLM',
    body: 'A compiler SDK compared with a ready-to-use Android AI workspace. Different workflows and model formats.',
    href: '/compare/blorple-vs-mlc-llm',
  },
  {
    label: 'Comparison',
    title: 'Blorple vs Ollama',
    body: 'Ollama runs models on desktops and servers; Blorple runs models natively on Android and connects seamlessly to Ollama over loopback or LAN.',
    href: '/compare/blorple-vs-ollama',
  },
  {
    label: 'Roundup',
    title: 'PocketPal AI alternatives for Android in 2026',
    body: 'Seven Android alternatives compared: Blorple, Google AI Edge Gallery, AnythingLLM Mobile, ChatterUI, SmolChat, Layla and MLC Chat.',
    href: '/compare/pocketpal-ai-alternatives',
  },
  {
    label: 'Comparison',
    title: 'Blorple vs Google AI Edge Gallery',
    body: 'Google’s LiteRT showcase compared with Blorple’s dual GGUF + LiteRT-LM workspace, offline PDF RAG, translator, remote APIs and Termux Code mode.',
    href: '/compare/blorple-vs-google-ai-edge-gallery',
  },
  {
    label: 'Comparison',
    title: 'AI coding agents in Termux on Android',
    body: 'Blorple Code mode compared with Claude Code, Codex CLI, Gemini CLI, Aider and OpenCode across setup friction, model choice, approvals and offline use.',
    href: '/compare/termux-ai-coding-agents-android',
  },
  {
    label: 'Comparison',
    title: 'Blorple vs Layla',
    body: 'Free MIT open-source productivity workspace compared with a paid closed-source companion app for character roleplay and TTS voices.',
    href: '/compare/blorple-vs-layla-ai',
  },
];

export function CompareHubPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Compare Blorple with other local AI apps',
          description:
            'Honest comparisons with PocketPal AI, Pocket LLM, MLC LLM and Ollama, including where each alternative is the better choice.',
          path: '/compare',
        })}
      />
      <PageHero
        kicker="Compare"
        muted="Local AI apps,"
        title=" side by side."
        lede="Runtimes, documents, voice, tools, price and privacy for each option."
        trail={[{ name: 'Compare', path: '/compare' }]}
      >
        <div className="pill-row">
          <span className="pill">No affiliate links</span>
          <span className="pill">No paid placement</span>
          <span className="pill">Checked {CONTENT_UPDATED}</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <div className="section" style={{ paddingTop: 0, paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The comparisons"
              title={
                <>
                  <span className="display-muted">Pick the question</span> you
                  are actually asking.
                </>
              }
              body="Each page opens with the short answer."
            />
            <RelatedGrid items={HUB_LINKS} />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Method"
              title={
                <>
                  <span className="display-muted">How these pages</span> are
                  written.
                </>
              }
            />
            <Prose>
              <ul>
                <li>
                  Facts come from the other project&apos;s repository, official
                  site or store listing, checked on {CONTENT_UPDATED}. We link
                  every source.
                </li>
                <li>
                  We describe features the other project documents. If a feature
                  is not documented, we say that instead of guessing.
                </li>
                <li>
                  We do not publish a single &ldquo;winner&rdquo; score. A score
                  hides the thing you care about.
                </li>
                <li>
                  Blorple&apos;s own limits are on{' '}
                  <Link href="/faq">the FAQ</Link>,{' '}
                  <Link href="/download">the download page</Link> and{' '}
                  <a
                    href={`${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    KNOWN_LIMITATIONS.md ↗
                  </a>
                  . They are part of the comparison too.
                </li>
              </ul>
            </Prose>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Quick map"
              title={
                <>
                  <span className="display-muted">The shortest</span> possible
                  guide.
                </>
              }
            />
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">If you want…</th>
                    <th scope="col">Start with</th>
                    <th scope="col">Why</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">A complete, free, ad-free Android AI workspace</th>
                    <td>Blorple</td>
                    <td>GGUF + LiteRT-LM, hybrid PDF RAG with citations, 59-language translator, Image Studio, Whisper + neural TTS, 20+ tools, MCP, /ui API server, Strict Offline, no paid tier.</td>
                  </tr>
                  <tr>
                    <th scope="row">Cross-platform store installs on iPhone and Android</th>
                    <td>PocketPal AI</td>
                    <td>App Store and Google Play distribution, iOS/iPadOS support, GGUF chat, neural voices and GPU/NPU paths.</td>
                  </tr>
                  <tr>
                    <th scope="row">A Play Store install with LiteRT/ONNX and media tools</th>
                    <td>Pocket LLM</td>
                    <td>Google Play distribution, LiteRT/ONNX, scanned-PDF OCR, LAN web UI and an optional €2.99 Pro tier.</td>
                  </tr>
                  <tr>
                    <th scope="row">A compiler SDK for target-compiled mobile GPUs</th>
                    <td>MLC LLM</td>
                    <td>Apache-2.0 compiler, runtime and SDKs across Android, iOS and WebGPU.</td>
                  </tr>
                  <tr>
                    <th scope="row">Serving large models from a desktop, laptop or homelab</th>
                    <td>Ollama</td>
                    <td>Official desktop/server installers and OpenAI-compatible endpoints (pairs directly with Blorple).</td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </section>

      <CtaBand
        title="Read the code, not just the table."
        body="The app is free, MIT licensed and open to read."
        version={getLatestVersion()}
      />
    </>
  );
}

/* ================================================================== */
/* vs PocketPal AI                                                    */
/* ================================================================== */

const POCKETPAL_FAQ: Faq[] = [
  {
    question: 'Should I choose Blorple or PocketPal AI?',
    answer:
      'Choose Blorple if you are on Android and want a complete offline AI workspace with zero paid tier: dual GGUF + LiteRT-LM runtimes, hybrid PDF/document RAG with source citations, 59-language offline & camera translation, Stable Diffusion Image Studio, 20+ native Android tools, MCP servers, an embedded /v1 API with a LAN browser chat UI (/ui), Strict Offline network controls and encrypted .pllm backups. Choose PocketPal AI if you use an iPhone/iPad or specifically need App Store / Google Play auto-updates.',
  },
  {
    question: 'Are both apps open source?',
    answer:
      'Yes. Both codebases are MIT licensed. Individual model weights downloaded from Hugging Face keep their own upstream licences.',
  },
  {
    question: 'Which app has stronger document search, tools and privacy controls?',
    answer:
      'Blorple treats document RAG, confirmed tool execution, and network auditing as core capabilities: hybrid BM25 + vector retrieval for PDF, TXT, Markdown and CSV with inline source-passage chips, 20+ native tools with Ask/Auto policies, remote MCP servers, a single-switch Strict Offline boundary, a live session audit log and password-derived AES-256-GCM backups.',
  },
  {
    question: 'Does Blorple paywall voice or the local API server?',
    answer:
      'No. Blorple has zero ads, no tracking SDK of its own, and zero paid Plus or Pro tier. Hands-free Whisper voice conversation, neural TTS, Image Studio, offline translation and the local OpenAI server + browser UI (/ui) are all free and open source.',
  },
];

export function PocketPalComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple vs PocketPal AI',
          description:
            'Compare Blorple and PocketPal AI: dual GGUF + LiteRT-LM runtimes, hybrid PDF RAG with citations, 20+ Android tools & MCP servers, Image Studio, offline translation, free /ui local server and privacy controls.',
          path: '/compare/blorple-vs-pocketpal-ai',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="Blorple"
        title=" vs PocketPal AI."
        lede="Both run GGUF models offline. They differ in platforms, features and where you get them."
        trail={[
          { name: 'Compare', path: '/compare' },
          {
            name: 'vs PocketPal AI',
            path: '/compare/blorple-vs-pocketpal-ai',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Both MIT licensed</span>
          <span className="pill">Both run GGUF on-device</span>
          <span className="pill">Blorple: zero paid tier</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              If you want an all-in-one Android workspace (GGUF and LiteRT-LM
              models with dynamic RAM fit checks, hybrid PDF/Markdown/CSV RAG
              with citations, 20+ confirmed Android tools, MCP servers, Image
              Studio, a 59-language offline translator, Strict Offline traffic
              blocking and a free OpenAI-compatible server with `/ui` chat), Blorple
              ships all of it MIT-licensed with no Plus tier. If you need iOS
              support or Google Play auto-updates, PocketPal AI fits that slot.
            </p>
          </Prose>

          <CompareTable
            them="PocketPal AI"
            caption="Feature comparison between Blorple (v1.0.64) and PocketPal AI."
            rows={[
              {
                label: 'Platforms',
                us: 'Android 7.0+ (arm64, x86_64, armeabi-v7a)',
                them: 'iOS, iPadOS and Android',
              },
              {
                label: 'Distribution',
                us: (
                  <>
                    Production-signed GitHub APKs since v1.0.60 with SHA-256 checksums.{' '}
                    <Link href="/download">Download &amp; verify</Link>.
                  </>
                ),
                them: 'App Store, Google Play and GitHub APK',
              },
              {
                label: 'Licence and price',
                us: 'MIT; 100% free with zero paid tiers or upsells',
                them: 'MIT; store builds offer a one-time PocketPal Plus purchase for hands-free voice and the local API server',
              },
              {
                label: 'On-device runtimes',
                us: 'llama.cpp (GGUF) + LiteRT-LM (.litertlm) + legacy Cactus bundles',
                them: 'llama.cpp through llama.rn (GGUF); whisper.cpp and ONNX Runtime for voice',
              },
              {
                label: 'Hardware paths',
                us: 'CPU baseline plus Vulkan toggle, LiteRT-LM mobile filtering, and dynamic RAM/SoC fit guard',
                them: 'CPU, GPU (Metal on iOS, OpenCL on Adreno) and NPU (Hexagon) paths with fallback',
              },
              {
                label: 'Model safety & catalog',
                us: '10 SHA-256-pinned starter models, Hugging Face GGUF & LiteRT-LM search, .gguf import, dynamic RAM fit check and crash-safe context recovery',
                them: 'Hugging Face browser (including gated models with a token)',
              },
              {
                label: 'Document search (RAG)',
                us: 'Built in: PDF, TXT, Markdown and CSV with BM25, semantic vector and hybrid MMR retrieval plus tappable source-passage citations',
                them: 'Not described as a core built-in workspace feature',
              },
              {
                label: 'Voice & neural TTS',
                us: 'SHA-256-verified Whisper dictation, hands-free voice conversation, audio transcription, system TTS and on-device neural TTS',
                them: 'On-device Whisper plus neural voices (Kokoro, Kitten, Supertonic, Phonon) or system TTS',
              },
              {
                label: 'Image Studio & Translation',
                us: 'Built in: Stable Diffusion image generation, U2-Net/ML Kit background removal, vision inputs and 59-language ML Kit text & camera translator',
                them: 'Vision model image attachments; no built-in image generator or 59-language translator',
              },
              {
                label: 'Tools & MCP',
                us: '20+ native tools & Android connectors (notes, reminders, calendar, contacts, alarms, web search), SKILL.md packs, FunctionGemma router and remote MCP servers',
                them: 'Calculator, date/time, rich HTML and opt-in web search / page reading',
              },
              {
                label: 'Local API server & Web UI',
                us: 'Free and embedded: /v1/models, /v1/chat/completions (SSE), /v1/embeddings plus built-in LAN browser chat UI (/ui)',
                them: 'PocketPal Plus feature in store builds; included in source and GitHub APK',
              },
              {
                label: 'Network controls & Backups',
                us: 'One-switch Strict Offline Mode, live session audit log, CI tests that block ad and analytics SDKs and AES-256-GCM encrypted .pllm backups',
                them: 'Per-feature network triggers; no Strict Offline audit firewall or .pllm archive documented',
              },
              {
                label: 'Localisation',
                us: '6 UI languages (English, Spanish, Chinese, Japanese, Korean, Hindi) + 59-language offline translator',
                them: '16 UI languages including iPad support',
              },
            ]}
          />

          <ChoiceCards
            them="PocketPal AI"
            themItems={[
              'You use an iPhone or iPad, or want one app across iOS and Android.',
              'You specifically want Google Play or Apple App Store auto-updates.',
              'You want 16 UI languages or built-in Pals sharing.',
            ]}
            usItems={[
              'You want every feature unlocked free: hands-free voice, neural TTS and the local /v1 server + /ui web chat with zero Plus tier.',
              'You want both GGUF (llama.cpp) and LiteRT-LM runtimes with RAM/chip fit checks.',
              'You need hybrid PDF/Markdown/CSV RAG with source citations, 20+ Android tools and remote MCP servers.',
              'You want on-device Stable Diffusion Image Studio, background removal and 59-language offline translation.',
              'You want Strict Offline traffic blocking, a live network audit log and AES-256-GCM backups.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Store convenience vs.</span>{' '}
                  a complete Android workspace.
                </>
              }
            />
            <Prose>
              <h2>Zero paywalls for power features</h2>
              <p>
                PocketPal is a polished cross-platform app distributed via the
                App Store and Google Play, with a one-time Plus upgrade in store
                builds for hands-free voice and its local API server. Blorple
                keeps every capability free in its MIT release: production-signed
                GitHub APKs (with in-place Android 9+ upgrades via v3 signing
                lineage) include the local API server, LAN `/ui` browser chat,
                neural TTS, Image Studio, offline translation and voice
                conversation out of the box.
              </p>

              <h2>Documents, tools, MCP and Strict Offline</h2>
              <p>
                Blorple is engineered around complete local workflows rather than
                chat alone. Import private PDFs through Android&apos;s system
                document picker without broad storage permissions, query them
                via BM25 + vector hybrid retrieval with inline source chips,
                confirm or automate 20+ native Android actions, attach remote MCP
                servers, and inspect every outbound domain attempt inside Strict
                Offline Mode&apos;s audit log.
              </p>

              <h2>Live reasoning &amp; transparent performance</h2>
              <p>
                When running reasoning models, Blorple displays streaming step
                headlines, a Steps breakdown sheet, and bounded 512-token
                thinking budgets so small models stay responsive. You can inspect
                real throughput on a Pixel 10 on our{' '}
                <Link href="/benchmarks">benchmarks page</Link> or run the
                built-in benchmark directly on your own phone.
              </p>
            </Prose>

            <Verdict>
              <p>
                Pick PocketPal AI if you need iOS support or Google Play
                auto-updates. Pick Blorple if you are on Android and want the
                richest free, open-source offline AI workspace: dual GGUF +
                LiteRT-LM engines, hybrid PDF RAG with citations, Image Studio,
                59-language offline translation, 20+ Android tools, MCP servers,
                an embedded `/v1` + `/ui` server and a verifiable Strict Offline
                boundary.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={POCKETPAL_FAQ}
            path="/compare/blorple-vs-pocketpal-ai"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">The rest of</span> the picture.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Download',
                  title: 'Install and verify the APK',
                  body: 'ABIs, checksums, signing and the backup-first update path.',
                  href: '/download',
                },
                {
                  label: 'Security',
                  title: 'What the boundary covers',
                  body: 'Strict Offline, loopback, the local server and the gaps.',
                  href: '/security',
                },
                {
                  label: 'Roundup',
                  title: 'All four offline AI options',
                  body: 'The wider field, including the cases where this app is wrong.',
                  href: '/compare/best-offline-ai-apps-android-2026',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'PocketPal AI repository and README',
                href: 'https://github.com/a-ghorbani/pocketpal-ai',
              },
              { label: 'PocketPal website', href: 'https://pocketpal.dev/' },
              {
                label: 'PocketPal on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.pocketpalai',
              },
              {
                label: 'PocketPal on the App Store',
                href: 'https://apps.apple.com/us/app/pocketpal-ai/id6502579498',
              },
              {
                label: 'Blorple known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Run the complete offline workspace."
        body="Free, MIT licensed, with no paid tier."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* vs Pocket LLM                                                      */
/* ================================================================== */

const POCKET_LLM_FAQ: Faq[] = [
  {
    question: 'Are Blorple and Pocket LLM the same app?',
    answer:
      'No. They are separate MIT-licensed projects. Pocket LLM is dineshsoudagar/local-llms-on-android (LiteRT and ONNX, with GGUF and media Pro tools on Google Play). Blorple is this project (Flutter + llama.cpp + LiteRT-LM), shipping all features, including GGUF, LiteRT-LM, hybrid RAG, Image Studio, 59-language translator, neural TTS, MCP servers and a browser /ui server, free in its GitHub APK.',
  },
  {
    question: 'Which one gives you more without paying?',
    answer:
      'Blorple has no paid tier and ships its entire feature set (GGUF + LiteRT-LM, Hugging Face search, Image Studio, 59-language translator, LAN /ui chat and web search) in its MIT GitHub APK. Pocket LLM locks web search, image tools and offline translation behind a €2.99 Pro upgrade on Google Play and omits GGUF and Pro tools from its GitHub APK.',
  },
  {
    question: 'Does Blorple also have a browser chat UI and LiteRT support?',
    answer:
      'Yes. Since v1.0.63, Blorple includes LiteRT-LM (.litertlm) execution alongside llama.cpp GGUF, plus a built-in browser chat UI at /ui on top of its OpenAI-compatible /v1 API server.',
  },
  {
    question: 'Does Blorple work without Google Play?',
    answer:
      'Yes. Production-signed GitHub APKs (with SHA-256 verification and v3 in-place upgrades on Android 9+) deliver the complete app with zero Play Store dependency and no analytics of its own.',
  },
];

export function PocketLlmComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple vs Pocket LLM',
          description:
            'Compare Blorple and Pocket LLM on Android: both MIT open source, with Blorple bundling GGUF + LiteRT-LM, hybrid PDF RAG, Image Studio, 59-language offline translation, MCP tools, LAN /ui chat and Strict Offline free without a Pro tier.',
          path: '/compare/blorple-vs-pocket-llm',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="Blorple"
        title=" vs Pocket LLM."
        lede="Two MIT-licensed Android apps. Here is what each one includes and what it charges for."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs Pocket LLM', path: '/compare/blorple-vs-pocket-llm' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Both MIT licensed</span>
          <span className="pill">Both Android</span>
          <span className="pill">Blorple: zero Pro paywall</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              Both projects run local AI models on Android under the MIT licence.
              Pocket LLM uses Google Play distribution with a €2.99 Pro tier
              for web search, image tools and translation (while omitting GGUF
              and Pro tools from its GitHub APK). Blorple ships GGUF + LiteRT-LM,
              Image Studio, 59-language text &amp; camera translation, browser
              chat (`/ui`), hybrid PDF RAG with source citations, 20+ confirmed
              Android tools, MCP servers, Strict Offline controls and
              AES-256-GCM backups completely free in one production-signed APK.
            </p>
          </Prose>

          <CompareTable
            them="Pocket LLM"
            caption="Feature comparison between Blorple and Pocket LLM. The Pocket LLM column was checked on 30 November 2026; the Blorple column was updated on 2 December 2026 for v1.0.63."
            rows={[
              {
                label: 'Distribution',
                us: (
                  <>
                    GitHub APK, production-signed since v1.0.60. No Play listing.{' '}
                    <Link href="/download">How to verify it</Link>.
                  </>
                ),
                them: 'Google Play v1.7.6; GitHub APK v1.7.0',
              },
              {
                label: 'Licence and price',
                us: 'MIT; no paid tier',
                them: 'MIT; Pro €2.99 once on Play for web search, image tools and the offline translator. Free users get three tries.',
              },
              {
                label: 'Runtime',
                us: 'llama.cpp through llamadart (GGUF); LiteRT-LM (.litertlm) bundles; legacy Cactus bundles',
                them: 'LiteRT and ONNX Runtime; GGUF and Hugging Face import on the Play build',
              },
              {
                label: 'Model catalog',
                us: '10 pinned starter GGUF models with size, SHA-256 and licence, plus Hugging Face search (GGUF and phone-compatible .litertlm bundles), .gguf import and a model-fit check against your phone’s RAM and chip',
                them: 'Gemma 4, Qwen3, DeepSeek R1 and Qwen2.5 builds; custom .litertlm import in beta; GGUF import on Play',
              },
              {
                label: 'Documents',
                us: 'PDF, TXT, Markdown and CSV; keyword, semantic or hybrid retrieval; source-passage chips',
                them: 'Text, PDFs including scanned pages with OCR, images and audio; BM25 passage selection or chunk summaries; page, section and timestamp references',
              },
              {
                label: 'Voice',
                us: 'On-device Whisper dictation and voice conversation; system TTS, plus optional on-device neural TTS models',
                them: 'Offline multilingual Whisper dictation; audio-file transcription; native audio on compatible models',
              },
              {
                label: 'Images',
                us: 'SmolVLM 500M can read photos and screenshots on-device; OCR uses ML Kit Latin; Image Studio creates images on-device with Stable Diffusion models you install, and removes backgrounds with ML Kit',
                them: 'OCR, camera input and native image input on compatible models; Pro adds image creation, enhancement, upscaling and removal',
              },
              {
                label: 'LAN server',
                us: 'OpenAI-compatible API at /v1; loopback by default; LAN mode with an in-app warning; a browser chat UI at /ui',
                them: 'LAN server with a password, browser web UI and OpenAI-compatible API on port 8080 by default',
              },
              {
                label: 'Tools and agents',
                us: 'Calculator, notes, reminders, clipboard, links and web search, each shown before it runs; remote MCP tool servers you add; an optional tiny model for tool routing',
                them: 'Native tool calls returned through the LAN API for harnesses such as OpenCode; an agent mode is listed as coming to Pro',
              },
              {
                label: 'Network controls',
                us: 'Strict Offline block plus a session audit log',
                them: 'Local-first design and no telemetry, per the README. No Strict Offline equivalent is documented.',
              },
              {
                label: 'Backups',
                us: 'Password-derived AES-256-GCM .pllm exports',
                them: 'Chat history is stored locally; the README does not document an encrypted export format',
              },
              {
                label: 'UI languages',
                us: 'English, Spanish, Chinese, Japanese, Korean and Hindi. A separate on-device ML Kit translator covers 59 languages with packs of about 30 MB.',
                them: 'The README does not list UI languages; the Pro translator covers 27+ languages',
              },
              {
                label: 'Context',
                us: '4,096 tokens by default, 1,536-token reply budget, 2,048 fallback on tight RAM; a context sheet shows your model’s limit and your phone’s free RAM, and long chats are compacted by summary above 75% of the window',
                them: '8K tokens is the recommended tested baseline; LiteRT context ceilings are higher but not guarantees',
              },
            ]}
          />

          <ChoiceCards
            them="Pocket LLM"
            themItems={[
              'You specifically want a Google Play Store install.',
              'You want ONNX Runtime alongside LiteRT and scanned-PDF OCR.',
            ]}
            usItems={[
              'You want GGUF + LiteRT-LM, Image Studio, 59-language translator, LAN /ui chat and web search completely free with no €2.99 Pro paywall.',
              'You want the exact same full feature set in the GitHub APK as well.',
              'You need hybrid BM25 + vector document RAG with tappable source-passage citations.',
              'You want 20+ native Android tools, SKILL.md workflows and remote MCP servers.',
              'You want a Strict Offline network boundary, live audit log and AES-256-GCM encrypted backups.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Feature breadth</span> without
                  a paywall.
                </>
              }
            />
            <Prose>
              <h2>GGUF + LiteRT-LM with zero GitHub APK limits</h2>
              <p>
                Pocket LLM focuses on LiteRT and ONNX Runtime, adding GGUF
                support only in its Google Play release (omitting GGUF and Pro
                tools from its GitHub APK). Blorple ships both{' '}
                <code>llama.cpp</code> GGUF and <code>LiteRT-LM</code> (
                <code>.litertlm</code>) in its open-source GitHub APK, paired
                with 10 SHA-256-verified starter models, dynamic RAM/SoC fit
                checks and crash-safe context recovery.
              </p>

              <h2>Image Studio, 59-language translator and `/ui` included free</h2>
              <p>
                Since v1.0.63, Blorple includes on-device Stable Diffusion
                generation and U2-Net/ML Kit background removal in Image Studio,
                a 59-language ML Kit text &amp; camera translator, on-device
                neural TTS, multi-provider web search and a LAN browser chat UI
                (`/ui`) alongside `/v1`. Pocket LLM keeps these behind a
                €2.99 Pro tier.
              </p>

              <h2>Stricter network boundary &amp; encrypted backups</h2>
              <p>
                Strict Offline Mode blocks non-loopback app-managed requests
                before they leave while logging attempts in a live session audit
                log, and AES-256-GCM `.pllm` exports protect local chats,
                documents and memories with a password.
              </p>
            </Prose>

            <Verdict>
              <p>
                Choose Pocket LLM only if you specifically require Google Play
                Store delivery or ONNX Runtime. Choose Blorple for the full MIT-licensed Android toolkit (GGUF + LiteRT-LM, hybrid RAG
                citations, Image Studio, 59-language offline translation, MCP
                servers, `/ui` web chat, Strict Offline and encrypted backups) with no paywall.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={POCKET_LLM_FAQ}
            path="/compare/blorple-vs-pocket-llm"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Go deeper</span> on the
                  trade-offs.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Security',
                  title: 'The boundary, in detail',
                  body: 'Strict Offline, loopback and the local API server.',
                  href: '/security',
                },
                {
                  label: 'Benchmarks',
                  title: 'The numbers we do have',
                  body: 'Five models on one Pixel 10, with the outliers.',
                  href: '/benchmarks',
                },
                {
                  label: 'Roundup',
                  title: 'The whole field',
                  body: 'PocketPal, Pocket LLM, MLC, Ollama and this app.',
                  href: '/compare/best-offline-ai-apps-android-2026',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Pocket LLM repository and README',
                href: 'https://github.com/dineshsoudagar/local-llms-on-android',
              },
              {
                label: 'Pocket LLM on Google Play',
                href: 'https://play.google.com/store/apps/details?id=io.github.dineshsoudagar.pocketllm',
              },
              {
                label: 'Pocket LLM LAN server documentation',
                href: 'https://github.com/dineshsoudagar/local-llms-on-android/blob/main/docs/lan/README.md',
              },
              {
                label: 'Blorple known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Everything unlocked, MIT licensed."
        body="Every feature is in the free APK."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* vs MLC LLM                                                         */
/* ================================================================== */

const MLC_FAQ: Faq[] = [
  {
    question: 'Can Blorple load MLC models?',
    answer:
      'No. MLC LLM uses model libraries compiled for a target device, not general GGUF files. Blorple loads GGUF through llama.cpp and legacy Cactus bundles. A model prepared for one runtime is not a drop-in file for the other.',
  },
  {
    question: 'Is MLC LLM faster than Blorple?',
    answer:
      'MLC LLM is built around GPU acceleration and can be faster on supported hardware, but there is no head-to-head benchmark between the two apps on the same phone and model. Blorple has only published CPU numbers for five models on a Pixel 10. Anyone claiming a winner without that test is guessing.',
  },
  {
    question: 'Is MLC Chat an app I can just install?',
    answer:
      'MLC provides a demo Android APK built for a Galaxy S23 with Snapdragon 8 Gen 2, and the project documents building your own app from source. Its docs say the app cannot run in an emulator because it needs a real mobile GPU for meaningful acceleration. It is a reference app for the runtime, not a general-purpose chat workspace.',
  },
  {
    question: 'Which licence applies?',
    answer:
      'MLC LLM is Apache-2.0 licensed; Blorple is MIT licensed. Model weights have their own licences in both cases. Apache-2.0 includes an express patent grant, which some companies prefer.',
  },
];

export function MlcComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple (formerly PocketLLM) vs MLC LLM',
          description:
            'MLC LLM is a compiler and runtime for pre-converted models. Blorple is an Android GGUF chat app. A comparison of purpose, install effort and trade-offs.',
          path: '/compare/blorple-vs-mlc-llm',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="A runtime"
        title=" is not an app."
        lede="MLC LLM is a toolkit for developers. Blorple is a finished chat app."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs MLC LLM', path: '/compare/blorple-vs-mlc-llm' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">MLC: Apache-2.0</span>
          <span className="pill">Blorple: MIT</span>
          <span className="pill">Different model formats</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              If you are building or researching on-device inference and want a
              compiler, GPU-focused runtime and SDKs across Android, iOS, WebGPU
              and Python, MLC LLM is the right layer. If you want to install an
              Android app, download a GGUF file and chat with your documents,
              Blorple is the shorter path. MLC Chat is a demo of the
              runtime, not a general GGUF client.
            </p>
          </Prose>

          <CompareTable
            them="MLC LLM"
            caption="Purpose and feature comparison between Blorple and MLC LLM, checked 30 November 2026."
            rows={[
              {
                label: 'What it is',
                us: 'An Android chat workspace for end users',
                them: 'A compiler, runtime and set of SDKs, with demo apps',
              },
              {
                label: 'Licence',
                us: 'MIT (app code)',
                them: 'Apache-2.0 (runtime and compiler)',
              },
              {
                label: 'Model format',
                us: 'GGUF through llama.cpp; legacy Cactus bundles',
                them: 'Models converted and compiled into MLC libraries for the target device',
              },
              {
                label: 'Model source',
                us: '10 pinned starters, Hugging Face GGUF search, local .gguf import',
                them: 'MLC model library and your own converted models',
              },
              {
                label: 'Android distribution',
                us: (
                  <>
                    GitHub APK, production-signed since v1.0.60.{' '}
                    <Link href="/download">How to verify it</Link>.
                  </>
                ),
                them: 'Demo APK built for Galaxy S23 (Snapdragon 8 Gen 2); build from source for your own app',
              },
              {
                label: 'GPU use',
                us: 'The published benchmark is CPU-only; no GPU numbers have been published',
                them: 'GPU-focused. The docs say a physical phone is required for meaningful accelerated speed; the emulator is not supported',
              },
              {
                label: 'Custom architectures',
                us: 'Import compatible GGUF files; architecture support comes from llama.cpp',
                them: 'Define and compile new model architectures with TVM; more control, more toolchain',
              },
              {
                label: 'Chat features',
                us: 'Document RAG with sources, reasoning steps, personas, skills, tools, voice and encrypted backups',
                them: 'Demo chat UI; the runtime and SDK are the product',
              },
              {
                label: 'Platforms',
                us: 'Android 7.0+',
                them: 'Android, iOS, WebGPU, REST server, Python and JavaScript APIs',
              },
              {
                label: 'Install effort',
                us: 'Install APK, download a model, chat',
                them: 'Python/Conda, TVM, Android NDK, model conversion, compile and build',
              },
              {
                label: 'Best for',
                us: 'Android users who want a finished local workspace',
                them: 'Researchers, app developers and teams building their own runtime',
              },
            ]}
          />

          <ChoiceCards
            them="MLC LLM"
            themItems={[
              'You are building an app or a research project on top of a runtime.',
              'You need GPU acceleration and are willing to target supported hardware.',
              'You want to compile custom architectures or quantisation schemes.',
              'You need the same model stack on Android, iOS and the web.',
              'You prefer Apache-2.0’s explicit patent grant.',
            ]}
            usItems={[
              'You want a finished Android app, not an SDK.',
              'You already have GGUF files or want a curated, hash-pinned catalog.',
              'You need document search, tools, personas and voice in the same UI.',
              'You want Strict Offline and an audit log.',
              'You do not want to install a compiler toolchain to chat.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Different layers</span> of the
                  same stack.
                </>
              }
            />
            <Prose>
              <h2>MLC&apos;s advantage is the compiler</h2>
              <p>
                MLC LLM compiles model architectures into libraries that target
                a device&apos;s GPU. That is a different level of ambition from
                an app that loads a GGUF file. It lets the project support new
                architectures and hardware paths that a general llama.cpp build
                may not, and it gives developers an SDK rather than a fixed
                product.
              </p>
              <p>
                The cost is the toolchain. The Android documentation walks
                through Rust, Android Studio, the NDK, TVM, model conversion and
                a Gradle build. That is normal for a runtime project and
                unnecessary for someone who just wants to ask their phone a
                question.
              </p>

              <h2>Blorple&apos;s advantage is the last mile</h2>
              <p>
                The app handles the parts that are tedious after the model runs:
                the starter catalog, checksums, document import and retrieval,
                reasoning display, tool confirmations, voice, backups and the
                network boundary. Those are product decisions, not runtime
                features, and they are why a runtime comparison does not settle
                the choice.
              </p>

              <h2>No shared benchmark</h2>
              <p>
                MLC&apos;s demo targets a Snapdragon 8 Gen 2 device. Blorple&apos;s
                published benchmark runs CPU-only across five models on a Pixel 10
                Tensor G5.
                The hardware, runtime and models differ, so the numbers cannot
                be compared. If GPU throughput is your deciding factor, measure
                both on your own phone; do not trust a cross-project table.
              </p>
            </Prose>

            <Verdict>
              <p>
                Choose MLC if you are building the runtime layer or need
                GPU-accelerated research across platforms. Choose Blorple
                if you want a finished Android workspace for GGUF models and
                documents. The projects could coexist: a future Blorple
                backend could use a runtime like MLC, but today they are
                alternatives only for the question &ldquo;how should I run a
                model on this phone?&rdquo;
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={MLC_FAQ}
            path="/compare/blorple-vs-mlc-llm"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Related</span> reading.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Features',
                  title: 'What the app actually does',
                  body: 'Models, reasoning, documents, tools and voice.',
                  href: '/features',
                },
                {
                  label: 'Benchmarks',
                  title: 'The only phone measured',
                  body: 'Five GGUF models on a Pixel 10, CPU only.',
                  href: '/benchmarks',
                },
                {
                  label: 'Roundup',
                  title: 'The full field',
                  body: 'Four apps and one server, with honest caveats.',
                  href: '/compare/best-offline-ai-apps-android-2026',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'MLC LLM repository',
                href: 'https://github.com/mlc-ai/mlc-llm',
              },
              {
                label: 'MLC LLM Android SDK documentation',
                href: 'https://llm.mlc.ai/docs/deploy/android.html',
              },
              {
                label: 'MLC LLM model compilation docs',
                href: 'https://llm.mlc.ai/docs/compilation/compile_models.html',
              },
              {
                label: 'Blorple repository',
                href: GITHUB_REPO,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Skip the toolchain."
        body="Install the app, pick a model and start chatting."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* vs Ollama                                                          */
/* ================================================================== */

const OLLAMA_FAQ: Faq[] = [
  {
    question: 'Does Blorple run Ollama on the phone?',
    answer:
      'No. Blorple is the client. It can connect to an Ollama server on the same phone (for example a community Termux build), on your laptop or on a server you control, or it can run GGUF models directly on the phone through llama.cpp without Ollama at all.',
  },
  {
    question: 'Can I connect to Ollama on my computer over Wi-Fi?',
    answer:
      'Yes, if Ollama is listening on an address your phone can reach. Ollama binds to localhost by default, so a LAN setup usually requires setting OLLAMA_HOST=0.0.0.0:11434 and allowing the port through the computer’s firewall. Only do this on a trusted network: Ollama does not provide TLS or authentication by default, and Blorple does not add encryption to the connection.',
  },
  {
    question: 'Is there an official Ollama app for Android?',
    answer:
      'Ollama’s official downloads target macOS, Windows, Linux and Docker. Android and Termux builds are community projects, not official targets. Blorple does not bundle or certify an Ollama server for Android.',
  },
  {
    question: 'Which is faster, Ollama on a laptop or a model on the phone?',
    answer:
      'A laptop or desktop with a GPU usually generates tokens faster than a phone, but it depends on the model, quantisation, memory and network. This project has not published a phone-versus-laptop comparison. If speed matters, measure both with your own model and prompt.',
  },
];

export function OllamaComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple (formerly PocketLLM) vs Ollama',
          description:
            'Ollama is a desktop and server runtime. Blorple is an Android client that can use Ollama over the network or run GGUF models on the phone itself.',
          path: '/compare/blorple-vs-ollama',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="Ollama and Blorple,"
        title=" and when to use both."
        lede="Run models on the phone, or connect the phone to Ollama on your computer."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs Ollama', path: '/compare/blorple-vs-ollama' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Ollama: desktop + server</span>
          <span className="pill">Blorple: Android client</span>
          <span className="pill">They work together</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              If you have a laptop, desktop or homelab with the RAM to run a
              larger model, run Ollama there and point Blorple at it.
              If you want AI that works with no server, no Wi-Fi and no
              computer, run a GGUF model on the phone instead. Blorple
              supports both; Ollama is the server half.
            </p>
          </Prose>

          <CompareTable
            them="Ollama"
            caption="Role comparison between Blorple and Ollama, checked 30 November 2026."
            rows={[
              {
                label: 'What it is',
                us: 'An Android chat app and optional OpenAI-compatible client',
                them: 'A model runtime and local server with a CLI and desktop app',
              },
              {
                label: 'Official platforms',
                us: 'Android 7.0+',
                them: 'macOS, Windows, Linux and Docker; no official Android server',
              },
              {
                label: 'Model format',
                us: 'GGUF through llama.cpp + LiteRT-LM (.litertlm) + legacy Cactus bundles',
                them: 'GGUF through its own runtime and model library',
              },
              {
                label: 'Default endpoint',
                us: 'On-device inference needs no endpoint; the default Ollama URL is http://127.0.0.1:11434',
                them: 'http://localhost:11434; OpenAI-compatible endpoints under /v1',
              },
              {
                label: 'Works with no network',
                us: 'Yes after the APK and model are downloaded',
                them: 'Yes for local models; cloud models need a connection',
              },
              {
                label: 'Hardware',
                us: 'Phone CPU in the published benchmark; no GPU/NPU numbers',
                them: 'Desktop CPU or GPU, depending on the install and model',
              },
              {
                label: 'Document search',
                us: 'Built in: PDF, TXT, Markdown and CSV with source passages',
                them: 'Not a built-in chat feature; pair it with a separate RAG tool or client',
              },
              {
                label: 'Chat workspace',
                us: 'Reasoning steps, personas, skills, tools, voice and encrypted backups',
                them: 'Server and API; the chat UI is a separate client',
              },
              {
                label: 'Embedded server',
                us: 'Yes: /v1/models, /v1/chat/completions with SSE, /v1/embeddings plus LAN browser UI (/ui)',
                them: 'Yes; that is the product',
              },
              {
                label: 'Licence',
                us: 'MIT',
                them: 'MIT',
              },
              {
                label: 'Best for',
                us: 'Private chat, documents and tools on one Android phone',
                them: 'Serving models to many clients from a computer',
              },
            ]}
          />

          <ChoiceCards
            them="Ollama"
            themItems={[
              'You have a computer with more RAM or a GPU.',
              'You want one model server for several devices and apps.',
              'You want Ollama’s model library and pull workflow.',
              'You are comfortable running a service and managing its network exposure.',
              'You want an OpenAI-compatible endpoint for other tools.',
            ]}
            usItems={[
              'You want the model on the phone, with no computer in the loop.',
              'You need document search and tools in the same app.',
              'You want Strict Offline and an audit log for app traffic.',
              'You want a pinned starter catalog with SHA-256 checks.',
              'You want an Android client that can also use Ollama when a server is available.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Three setups"
              title={
                <>
                  <span className="display-muted">Pick the one</span> that fits
                  your network.
                </>
              }
            />
            <Prose>
              <h2>1. Ollama on a computer, Blorple on the phone</h2>
              <p>
                This is the useful pairing. Install Ollama on the computer, pull
                a model, and make the server reachable on your local network.
                Ollama binds to localhost by default, so you normally need to
                set <code>OLLAMA_HOST=0.0.0.0:11434</code> and allow port 11434
                through the firewall. Then add the endpoint in Blorple:
                <code>http://&lt;computer-ip&gt;:11434</code>. The app appends
                the Ollama paths it needs.
              </p>
              <p>
                Security: only do this on a network you trust. Ollama does not
                provide TLS or authentication by default. Blorple sends
                prompts, history and any attachments the request needs to that
                host. Put the server behind a firewall, do not expose it to the
                public internet, and turn it off when you are done. See the{' '}
                <Link href="/use-cases/ollama-android-client">Ollama guide</Link>{' '}
                for the step-by-step version.
              </p>

              <h2>2. Ollama on the same phone</h2>
              <p>
                Android is not an official Ollama target. Community Termux
                builds exist, and if one is listening on{' '}
                <code>127.0.0.1:11434</code>, Blorple can use it like any
                other endpoint. This project does not bundle, test or support
                that setup. Performance, battery use and stability are unknown,
                and a phone running both a server and a client is doing more
                work than on-device inference through llama.cpp.
              </p>

              <h2>3. No Ollama at all</h2>
              <p>
                For most people this is the right answer. Download a GGUF model
                in the app and run it through llama.cpp. There is no server to
                configure, no port to open and no LAN traffic. The trade-off is
                model size: a phone runs small models, not the larger ones a
                desktop can hold.
              </p>

              <h2>What leaves the phone in each setup</h2>
              <p>
                On-device inference stays on the phone. A LAN Ollama request
                sends the prompt, conversation context and any attachments to
                the computer you configured. A remote Ollama endpoint sends them
                over the internet. Blorple can use Strict Offline to block
                non-loopback requests, but that also blocks the LAN server; the
                boundary and the server are alternatives, not a package.
              </p>
            </Prose>

            <Verdict>
              <p>
                Use Ollama when you want a server and have the hardware. Use
                Blorple on the phone when you want the model with you.
                Use both when you want a small model offline and a larger one at
                home, and accept that the second setup sends your prompts to the
                machine you configured.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={OLLAMA_FAQ}
            path="/compare/blorple-vs-ollama"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Set it up</span> properly.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Guide',
                  title: 'Ollama on Android, three ways',
                  body: 'Endpoints, host binding, firewall and the trade-offs.',
                  href: '/use-cases/ollama-android-client',
                },
                {
                  label: 'Security',
                  title: 'The network boundary',
                  body: 'What Strict Offline blocks, and what it deliberately allows.',
                  href: '/security',
                },
                {
                  label: 'FAQ',
                  title: 'Ollama questions, answered',
                  body: 'Official platforms, Android support and remote endpoints.',
                  href: '/faq',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              { label: 'Ollama downloads', href: 'https://ollama.com/download' },
              {
                label: 'Ollama quickstart documentation',
                href: 'https://docs.ollama.com/quickstart',
              },
              {
                label: 'Ollama OpenAI compatibility',
                href: 'https://docs.ollama.com/api/openai-compatibility',
              },
              {
                label: 'Ollama repository',
                href: 'https://github.com/ollama/ollama',
              },
              {
                label: 'Blorple known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Keep a model on the phone."
        body="Run models with no server, or connect to Ollama when you have one."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Roundup                                                            */
/* ================================================================== */

const ROUNDUP_FAQ: Faq[] = [
  {
    question: 'What is the best free offline AI app for Android in 2026?',
    answer:
      'For Android users who want everything unlocked with no paywall, Blorple is the most complete free open-source option: GGUF (llama.cpp) + LiteRT-LM models, hybrid PDF RAG with source citations, 20+ Android tools, MCP servers, Image Studio, 59-language offline translation, Whisper + neural TTS, an embedded /v1 API server with /ui web chat, Strict Offline traffic blocking and encrypted .pllm backups under the MIT licence.',
  },
  {
    question: 'Are these apps free?',
    answer:
      'Blorple, MLC Chat and Ollama are 100% free and open source with no paid tiers. PocketPal AI is free with an optional one-time Plus upgrade in store builds for hands-free voice and its local API server. Pocket LLM is free on Play with a €2.99 Pro upgrade for web search, image tools and offline translation.',
  },
  {
    question: 'Which app is best for offline PDF chat and tools?',
    answer:
      'Blorple includes built-in local RAG (BM25 + vector + MMR hybrid retrieval with inline source-passage chips for PDF, TXT, Markdown and CSV), per-turn tool intent routing, 20+ native Android tools with Ask/Auto policies, SKILL.md workflows and remote MCP tool servers.',
  },
  {
    question: 'Which app is the most private?',
    answer:
      'All listed apps keep on-device model chats on the phone by default. Blorple adds one-switch Strict Offline blocking of non-loopback app traffic, a live session audit log, CI regression tests prohibiting ads or analytics SDKs, and AES-256-GCM password-encrypted .pllm backups.',
  },
];

const ROUNDUP_TABLE = [
  {
    name: 'Blorple',
    platforms: 'Android 7.0+',
    distribution: 'Production-signed GitHub APK (since v1.0.60)',
    runtime: 'llama.cpp (GGUF) + LiteRT-LM + Cactus',
    documents: 'PDF/TXT/MD/CSV hybrid RAG + citations + OCR',
    voice: 'Whisper + hands-free voice + Neural TTS',
    price: 'Free, MIT, zero paid tier',
    best: 'Complete free offline AI workspace',
  },
  {
    name: 'PocketPal AI',
    platforms: 'iOS, iPadOS, Android',
    distribution: 'App Store, Google Play',
    runtime: 'llama.cpp, whisper.cpp, ONNX',
    documents: 'Not a documented core feature',
    voice: 'Whisper + neural TTS',
    price: 'Free; Plus one-time',
    best: 'iOS & Play/App Store installs',
  },
  {
    name: 'Pocket LLM',
    platforms: 'Android',
    distribution: 'Google Play, GitHub APK',
    runtime: 'LiteRT, ONNX, GGUF on Play',
    documents: 'PDF/OCR, images, audio',
    voice: 'Whisper, audio files',
    price: 'Free; Pro €2.99 once',
    best: 'Google Play + LiteRT/ONNX',
  },
  {
    name: 'MLC Chat',
    platforms: 'Android (demo), iOS, web',
    distribution: 'Demo APK, build from source',
    runtime: 'MLC LLM / TVM',
    documents: 'Demo app; SDK',
    voice: 'Not the focus',
    price: 'Free, Apache-2.0',
    best: 'GPU research, custom apps',
  },
  {
    name: 'Ollama',
    platforms: 'macOS, Windows, Linux, Docker',
    distribution: 'Official installers',
    runtime: 'Ollama / GGUF',
    documents: 'Via external client',
    voice: 'Via external client',
    price: 'Free, MIT',
    best: 'Desktop/server host (pairs with Blorple)',
  },
];

export function BestOfflineAppsPage() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Best offline AI apps for Android in 2026',
          description:
            'Side-by-side comparison of the best offline AI apps for Android in 2026: Blorple, PocketPal AI, Pocket LLM, MLC Chat and Ollama.',
          path: '/compare/best-offline-ai-apps-android-2026',
          type: 'TechArticle',
        })}
      />
      <PageHero
        kicker="Roundup"
        muted="Best offline AI apps"
        title=" for Android in 2026."
        lede="Five options compared by what they run, what they cost and what stays on the phone."
        trail={[
          { name: 'Compare', path: '/compare' },
          {
            name: 'Best offline AI apps for Android',
            path: '/compare/best-offline-ai-apps-android-2026',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">No paid placement</span>
          <span className="pill">Updated for v1.0.64</span>
          <span className="pill">Verified against source</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <div className="section" style={{ paddingTop: 0, paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The picks"
              title={
                <>
                  <span className="display-muted">Start with</span> the job you
                  need done.
                </>
              }
            />
            <div className="compare-grid">
              <div className="compare-card">
                <h2>Blorple: best all-in-one Android workspace</h2>
                <p className="muted-note">
                  Best when you want every offline AI capability free with zero
                  paywall.
                </p>
                <p>
                  MIT licensed, running both GGUF (llama.cpp) and LiteRT-LM
                  (.litertlm) models with dynamic RAM/SoC fit checks and 10
                  SHA-256-pinned starters. Ships hybrid PDF/Markdown/CSV RAG
                  with citations, 20+ confirmed Android tools, MCP servers,
                  Image Studio (Stable Diffusion + background removal),
                  59-language offline translation, Whisper + neural TTS, a
                  built-in /v1 API + LAN /ui chat, Strict Offline blocking and
                  encrypted .pllm backups.
                </p>
                <p className="muted-note">
                  Scope: Android 7.0+ (production-signed GitHub APK; not yet on
                  Google Play).
                </p>
              </div>
              <div className="compare-card">
                <h2>PocketPal AI: best for iOS &amp; app stores</h2>
                <p className="muted-note">
                  Best for iPhone/iPad users or Google Play / App Store updates.
                </p>
                <p>
                  MIT licensed, on iOS and Android, with GGUF chat, on-device
                  Whisper and neural voices, Pals, GPU/NPU paths and 16 UI
                  languages. Store builds offer an optional one-time Plus
                  purchase for hands-free voice and the local API server.
                </p>
                <p className="muted-note">
                  Scope: Document RAG, Image Studio, offline translation and MCP
                  servers are not core built-in features.
                </p>
              </div>
              <div className="compare-card">
                <h2>Pocket LLM: Play Store LiteRT/ONNX app</h2>
                <p className="muted-note">
                  Best if you specifically need ONNX Runtime from Google Play.
                </p>
                <p>
                  MIT licensed Android app built on LiteRT and ONNX with GGUF
                  import on Play, scanned-PDF OCR, audio transcription and a LAN
                  browser UI. Pro is €2.99 once for web search, image tools and
                  offline translation.
                </p>
                <p className="muted-note">
                  Scope: The GitHub APK omits GGUF support and Pro tools; Play
                  is required for the full feature set.
                </p>
              </div>
              <div className="compare-card">
                <h2>MLC Chat: the runtime &amp; SDK reference</h2>
                <p className="muted-note">
                  Best for GPU kernel research and custom compiled apps.
                </p>
                <p>
                  Apache-2.0 compiler and TVM runtime with Android, iOS, WebGPU
                  and REST paths. Ideal when compiling device-specific models
                  into custom builds.
                </p>
                <p className="muted-note">
                  Scope: Technical reference app; models must be compiled to MLC
                  format rather than loading standard GGUF weights.
                </p>
              </div>
              <div className="compare-card">
                <h2>Ollama: the desktop &amp; server host</h2>
                <p className="muted-note">
                  Best when large models live on a workstation or homelab.
                </p>
                <p>
                  MIT licensed, official installers for macOS, Windows, Linux
                  and Docker with an OpenAI-compatible endpoint. Pairs directly
                  with Blorple as a fast remote/LAN backend when you are at home.
                </p>
                <p className="muted-note">
                  Scope: Desktop/server host, not a standalone mobile app.
                </p>
              </div>
              <div className="compare-card">
                <h2>How we evaluate</h2>
                <p className="muted-note">
                  Grounded in public repositories and release builds.
                </p>
                <p>
                  Every feature listed on this page is verified directly against
                  upstream source trees, release artifacts and official
                  documentation as of {CONTENT_UPDATED}.
                </p>
              </div>
            </div>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="At a glance"
              title={
                <>
                  <span className="display-muted">The matrix</span> without the
                  marketing.
                </>
              }
            />
            <div className="table-wrap">
              <table className="data-table">
                <caption className="visually-hidden">
                  Platforms, distribution, runtime, document support, voice,
                  price and best use for five local-AI options.
                </caption>
                <thead>
                  <tr>
                    <th scope="col">App</th>
                    <th scope="col">Platforms</th>
                    <th scope="col">Distribution</th>
                    <th scope="col">Runtime</th>
                    <th scope="col">Documents</th>
                    <th scope="col">Voice</th>
                    <th scope="col">Price</th>
                    <th scope="col">Best for</th>
                  </tr>
                </thead>
                <tbody>
                  {ROUNDUP_TABLE.map((row) => (
                    <tr key={row.name}>
                      <th scope="row">{row.name}</th>
                      <td>{row.platforms}</td>
                      <td>{row.distribution}</td>
                      <td>{row.runtime}</td>
                      <td>{row.documents}</td>
                      <td>{row.voice}</td>
                      <td>{row.price}</td>
                      <td>{row.best}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="How to choose"
              title={
                <>
                  <span className="display-muted">Five user stories,</span> five
                  answers.
                </>
              }
            />
            <Prose>
              <h2>&ldquo;I want the most complete offline AI app for free&rdquo;</h2>
              <p>
                Blorple. Every feature is unlocked with zero ads, no analytics of its own
                and zero paid tier: dual GGUF + LiteRT-LM models, hybrid PDF RAG
                with source citations, 59-language text &amp; camera translation,
                Image Studio, Whisper + neural TTS, 20+ Android tools, MCP
                servers, `/v1` API + `/ui` web chat, Strict Offline mode and
                encrypted `.pllm` backups.
              </p>

              <h2>&ldquo;I want to use an app on iPhone or Google Play&rdquo;</h2>
              <p>
                PocketPal AI supports iOS, iPadOS and Android through the App
                Store and Google Play (with a one-time Plus upgrade for store
                voice and server features), while Pocket LLM offers Play Store
                distribution with ONNX/LiteRT.
              </p>

              <h2>&ldquo;I want GGUF plus LiteRT-LM, local RAG and a browser UI&rdquo;</h2>
              <p>
                Blorple runs both `.gguf` and `.litertlm` models directly from
                its Model Store, indexes local PDF/Markdown/CSV files with
                inline citation chips, and serves both an OpenAI-compatible `/v1`
                API and a LAN browser chat UI at `/ui`.
              </p>

              <h2>&ldquo;I want to verify downloads, permissions and network traffic&rdquo;</h2>
              <p>
                Blorple pins byte sizes and SHA-256 checksums for starter models,
                ships production-signed APKs with published `SHA256SUMS.txt`,
                blocks ad and analytics SDK dependencies in CI, and logs outbound requests in
                Strict Offline Mode.
              </p>

              <h2>&ldquo;I have a workstation GPU for huge models&rdquo;</h2>
              <p>
                Run Ollama or LM Studio on your PC and connect Blorple over your
                trusted LAN or VPN, and keep small on-device models ready for when
                you step offline.
              </p>

              <h2>When to choose another project</h2>
              <p>
                Pick PocketPal AI if you use an iPhone/iPad or require App Store
                / Google Play auto-updates, Ollama if you strictly need a server
                on a desktop/workstation, or MLC LLM if you are compiling custom
                TVM GPU kernels into your own application.
              </p>
            </Prose>

            <Verdict>
              <p>
                For Android users seeking a capable, private offline AI app with
                zero subscriptions or paywalls, Blorple delivers the broadest
                MIT-licensed feature set, combining GGUF + LiteRT-LM execution,
                hybrid PDF RAG, 20+ Android tools, MCP servers, Image Studio,
                59-language translation, Whisper + neural TTS, a local API + `/ui`
                browser chat and verifiable network controls. Pick PocketPal AI
                if you need iOS or app-store updates, and pair with Ollama
                whenever you want desktop GPU power.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={ROUNDUP_FAQ}
            path="/compare/best-offline-ai-apps-android-2026"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="More comparisons"
              title={
                <>
                  <span className="display-muted">Compare specific</span> apps
                  and coding tools.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Roundup',
                  title: 'PocketPal AI alternatives for Android in 2026',
                  body: 'Seven alternatives ranked by runtime, offline tools, license and price.',
                  href: '/compare/pocketpal-ai-alternatives',
                },
                {
                  label: 'Comparison',
                  title: 'Blorple vs Google AI Edge Gallery',
                  body: 'LiteRT-LM showcase vs daily workspace with GGUF, PDF RAG and Termux Code mode.',
                  href: '/compare/blorple-vs-google-ai-edge-gallery',
                },
                {
                  label: 'Comparison',
                  title: 'AI coding agents in Termux on Android',
                  body: 'Blorple Code mode vs Claude Code, Codex CLI, Gemini CLI, Aider and OpenCode.',
                  href: '/compare/termux-ai-coding-agents-android',
                },
                {
                  label: 'Comparison',
                  title: 'Blorple vs Layla',
                  body: 'Free MIT productivity workspace vs paid closed-source companion app.',
                  href: '/compare/blorple-vs-layla-ai',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'PocketPal AI repository',
                href: 'https://github.com/a-ghorbani/pocketpal-ai',
              },
              {
                label: 'Pocket LLM repository',
                href: 'https://github.com/dineshsoudagar/local-llms-on-android',
              },
              {
                label: 'MLC LLM Android documentation',
                href: 'https://llm.mlc.ai/docs/deploy/android.html',
              },
              {
                label: 'Ollama quickstart',
                href: 'https://docs.ollama.com/quickstart',
              },
              {
                label: 'Blorple repository',
                href: GITHUB_REPO,
              },
              {
                label: 'Blorple licence',
                href: LICENSE_URL,
              },
              {
                label: 'Blorple known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />

          <p className="muted-note" style={{ marginTop: 20 }}>
            {SITE_NAME} is not affiliated with PocketPal AI, Pocket LLM, MLC LLM
            or Ollama. Product names and logos belong to their owners. This page
            is informational and is not a paid endorsement.
          </p>
        </div>
      </section>

      <CtaBand
        title="Run private AI on your own terms."
        body="Free and open source. Download it or read the code on GitHub."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* PocketPal AI alternatives                                          */
/* ================================================================== */

const POCKETPAL_ALT_FAQ: Faq[] = [
  {
    question: 'What is the closest free open-source alternative to PocketPal AI on Android?',
    answer:
      'Blorple is the closest all-in-one free MIT alternative on Android. It runs GGUF models through llama.cpp like PocketPal AI, and adds LiteRT-LM models, offline PDF RAG with citations, offline voice, a 59-language offline translator, remote Ollama and OpenAI-compatible APIs, and Code mode paired with Termux.',
  },
  {
    question: 'Which PocketPal AI alternative is best for offline document chat?',
    answer:
      'Blorple and AnythingLLM Mobile both focus on offline document RAG. Blorple indexes PDF, TXT, Markdown and CSV files with source-passage citations and requires no desktop companion. AnythingLLM Mobile adds Word and Excel support and pairs with AnythingLLM Desktop.',
  },
  {
    question: 'Which alternative is best for character roleplay?',
    answer:
      'ChatterUI is the best free open-source choice for Character Card v2 roleplay and deep sampler controls on Android. Layla is a paid closed-source option with 100+ TTS voices, long-term memory and iOS support.',
  },
  {
    question: 'Can I install Blorple through Google Play?',
    answer:
      'Blorple is available as production-signed GitHub APKs with published SHA-256 checksums, and its Google Play closed beta is open at /beta.',
  },
];

const POCKETPAL_ALT_TABLE = [
  {
    name: 'Blorple',
    runtime: 'llama.cpp (GGUF) + LiteRT-LM',
    price: 'Free, MIT',
    distribution: 'GitHub APK + Play beta',
    extras: 'Offline PDF RAG, 59-language translator, voice, Termux Code mode',
    remote: 'Ollama + OpenAI-compatible APIs',
    best: 'All-in-one free Android workspace',
  },
  {
    name: 'Google AI Edge Gallery',
    runtime: 'LiteRT + LiteRT-LM',
    price: 'Free, Apache-2.0',
    distribution: 'Google Play, App Store, GitHub',
    extras: 'Thinking Mode, Ask Image, Audio Scribe, CPU/GPU/NPU benchmarks',
    remote: 'Local LiteRT showcase only',
    best: 'LiteRT-LM testing and vision/audio demos',
  },
  {
    name: 'AnythingLLM Mobile',
    runtime: 'llama.cpp (GGUF)',
    price: 'Free, MIT (umbrella repo)',
    distribution: 'Google Play, GitHub',
    extras: 'On-device vector DB for PDF, Word and Excel; photo analysis',
    remote: 'AnythingLLM Desktop + Ollama over LAN',
    best: 'Offline office docs and desktop workspace sync',
  },
  {
    name: 'ChatterUI',
    runtime: 'cui-llama.rn (GGUF)',
    price: 'Free, AGPL-3.0',
    distribution: 'GitHub APK',
    extras: 'Character Card v2, granular samplers, external GGUF storage',
    remote: 'Ollama, KoboldCPP, OpenAI, Claude, OpenRouter',
    best: 'Free roleplay and custom sampler tuning',
  },
  {
    name: 'SmolChat',
    runtime: 'llama.cpp (GGUF)',
    price: 'Free, Apache-2.0',
    distribution: 'Google Play, GitHub',
    extras: 'Chat folders, summarize/rewrite presets, sampling controls',
    remote: 'Local GGUF only',
    best: 'Minimal, lightweight Kotlin GGUF chat',
  },
  {
    name: 'Layla',
    runtime: 'GGUF + LiteRT',
    price: 'Paid (~$19.99) + IAP tiers; closed source',
    distribution: 'Google Play, App Store, website APK',
    extras: '100+ TTS voices, companion memory, Stable Diffusion, Python agents',
    remote: 'Optional Layla Cloud app',
    best: 'Paid character roleplay and companion voices',
  },
  {
    name: 'MLC Chat',
    runtime: 'MLCEngine (compiled)',
    price: 'Free, Apache-2.0',
    distribution: 'GitHub APK, build from source',
    extras: 'Vulkan/OpenCL GPU compilation and runtime SDK',
    remote: 'Runtime demo',
    best: 'Developers compiling GPU-targeted models',
  },
];

export function PocketPalAlternativesPage() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'PocketPal AI alternatives for Android in 2026',
          description:
            'Seven Android alternatives to PocketPal AI compared: Blorple, Google AI Edge Gallery, AnythingLLM Mobile, ChatterUI, SmolChat, Layla and MLC Chat.',
          path: '/compare/pocketpal-ai-alternatives',
          type: 'TechArticle',
        })}
      />
      <PageHero
        kicker="Roundup"
        muted="PocketPal AI alternatives"
        title=" for Android in 2026."
        lede="Seven local AI apps ranked by what they add beyond basic GGUF chat, who each one fits, and where PocketPal still wins."
        trail={[
          { name: 'Compare', path: '/compare' },
          {
            name: 'PocketPal AI alternatives',
            path: '/compare/pocketpal-ai-alternatives',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">7 Android alternatives</span>
          <span className="pill">Checked 2026-12-03</span>
          <span className="pill">No paid placement</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              PocketPal AI is MIT licensed, runs <code>llama.cpp</code> GGUF
              models on Android and iOS, and has over 1,000,000 Google Play
              installs and 8,000+ GitHub stars. It handles Hugging Face GGUF
              downloads, custom system prompts, sampling controls and device
              benchmarks well.
            </p>
            <p>
              People look for a PocketPal alternative on Android when they need
              LiteRT-LM models, built-in offline PDF RAG, offline translation,
              Character Card v2 roleplay, remote Ollama or OpenAI API switching,
              or a Termux coding agent. Here are seven real alternatives, ranked
              for daily Android use.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Ranked list"
              title={
                <>
                  <span className="display-muted">Seven alternatives,</span> and
                  who each one is best for.
                </>
              }
            />
            <div className="compare-grid">
              <div className="compare-card">
                <h2>1. Blorple</h2>
                <p className="muted-note">
                  Best for an all-in-one free MIT workspace and Termux coding.
                </p>
                <p>
                  Free, MIT licensed and built for Android 7.0+. Blorple runs
                  both GGUF (<code>llama.cpp</code>) and LiteRT-LM models on
                  device. It includes offline PDF RAG with citations, offline
                  Whisper voice, a 59-language offline translator, remote Ollama
                  and OpenAI-compatible APIs, and{' '}
                  <Link href="/code">Code mode</Link> paired with Termux,
                  Android Linux Terminal or SSH. Install via signed GitHub APKs
                  or join the{' '}
                  <Link href="/beta">Google Play closed beta</Link>.
                </p>
                <p className="muted-note">
                  Trade-off: Android only, with no iOS app.
                </p>
              </div>

              <div className="compare-card">
                <h2>2. Google AI Edge Gallery</h2>
                <p className="muted-note">
                  Best for LiteRT-LM benchmarks, vision and audio demos.
                </p>
                <p>
                  Google&apos;s official Apache-2.0 app on Android and iOS, with
                  25,600+ GitHub stars and 1,000,000+ Google Play downloads. It
                  runs Gemma, Llama and Phi on LiteRT and LiteRT-LM with
                  Thinking Mode, Ask Image, Audio Scribe, instant media search
                  and TTFT/decode benchmarks across CPU, GPU and NPU.
                </p>
                <p className="muted-note">
                  Trade-off: Built as a LiteRT showcase rather than a general
                  GGUF, PDF RAG or remote Ollama client.
                </p>
              </div>

              <div className="compare-card">
                <h2>3. AnythingLLM Mobile</h2>
                <p className="muted-note">
                  Best for offline office document RAG and desktop sync.
                </p>
                <p>
                  Free local-first agent from Mintplex Labs (MIT license on the
                  umbrella repo with ~69,000 GitHub stars; 68,600+ Google Play
                  downloads). Runs GGUF models offline through{' '}
                  <code>llama.cpp</code> with an on-device vector database for
                  PDF, Word and Excel files, photo analysis, optional web
                  research, and pairing with AnythingLLM Desktop or Ollama over
                  LAN.
                </p>
                <p className="muted-note">
                  Trade-off: No LiteRT-LM runtime, offline translator or Termux
                  coding mode.
                </p>
              </div>

              <div className="compare-card">
                <h2>4. ChatterUI</h2>
                <p className="muted-note">
                  Best for free Character Card v2 roleplay and sampler tuning.
                </p>
                <p>
                  Free, AGPL-3.0 React Native Android frontend (~2,900 to 3,000
                  GitHub stars) using <code>cui-llama.rn</code> for local GGUF
                  models plus remote connections to Ollama, KoboldCPP,
                  text-generation-webui, OpenAI, Claude and OpenRouter. Strong
                  Character Card v2 templates and external GGUF storage.
                </p>
                <p className="muted-note">
                  Trade-off: Distributed via GitHub APK (not on Google Play);
                  not focused on PDF RAG or coding workflows.
                </p>
              </div>

              <div className="compare-card">
                <h2>5. SmolChat</h2>
                <p className="muted-note">
                  Best for lightweight, distraction-free GGUF chat.
                </p>
                <p>
                  Free, Apache-2.0 Kotlin and Jetpack Compose app (900+ GitHub
                  stars, available on Google Play and GitHub). Runs Hugging Face
                  GGUF small language models via <code>llama.cpp</code> with
                  chat folders, summarize and rewrite presets, sampling controls
                  and zero network requirement after download.
                </p>
                <p className="muted-note">
                  Trade-off: Intentionally minimal; no LiteRT-LM, PDF RAG, voice
                  suite or remote API client.
                </p>
              </div>

              <div className="compare-card">
                <h2>6. Layla</h2>
                <p className="muted-note">
                  Best for paid companion roleplay and 100+ TTS voices.
                </p>
                <p>
                  Paid, closed-source Android and iOS app (10,000+ paid Google
                  Play downloads; around $19.99 upfront plus optional Monarch,
                  Birdwing and Blue Morpho tiers, and a feature-limited free
                  APK). Runs GGUF and LiteRT locally with long-term memory,
                  custom personas, 100+ TTS voices, local Stable Diffusion,
                  Python agents and an optional Layla Cloud app. Recommends 8
                  GB+ RAM.
                </p>
                <p className="muted-note">
                  Trade-off: Closed source and paid upfront with optional in-app
                  tiers.
                </p>
              </div>

              <div className="compare-card">
                <h2>7. MLC Chat</h2>
                <p className="muted-note">
                  Best for developers compiling GPU-targeted mobile models.
                </p>
                <p>
                  Free, Apache-2.0 companion app for MLC LLM (~23,000 GitHub
                  stars on <code>mlc-ai/mlc-llm</code>). Uses{' '}
                  <code>MLCEngine</code> to compile models for native Android
                  Vulkan and OpenCL GPU acceleration.
                </p>
                <p className="muted-note">
                  Trade-off: Sideloaded GitHub APK only; runs pre-compiled MLC
                  weights instead of arbitrary GGUF files.
                </p>
              </div>
            </div>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Side by side"
              title={
                <>
                  <span className="display-muted">Seven alternatives</span> in
                  one table.
                </>
              }
            />
            <div className="table-wrap">
              <table className="data-table">
                <caption className="visually-hidden">
                  Comparison of seven PocketPal AI alternatives for Android in
                  2026 across runtime, license, price, distribution, offline
                  features, remote APIs and best use case.
                </caption>
                <thead>
                  <tr>
                    <th scope="col">App</th>
                    <th scope="col">Runtime</th>
                    <th scope="col">License &amp; price</th>
                    <th scope="col">Distribution</th>
                    <th scope="col">Offline features</th>
                    <th scope="col">Remote APIs</th>
                    <th scope="col">Best for</th>
                  </tr>
                </thead>
                <tbody>
                  {POCKETPAL_ALT_TABLE.map((row) => (
                    <tr key={row.name}>
                      <th scope="row">{row.name}</th>
                      <td>{row.runtime}</td>
                      <td>{row.price}</td>
                      <td>{row.distribution}</td>
                      <td>{row.extras}</td>
                      <td>{row.remote}</td>
                      <td>{row.best}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          <ChoiceCards
            them="PocketPal AI"
            themItems={[
              'You want one MIT app across both iPhone/iPad and Android.',
              'You want public App Store and Google Play auto-updates today.',
              'You only need clean GGUF chat, custom prompts and built-in benchmarks.',
            ]}
            usItems={[
              'You are on Android and want GGUF plus LiteRT-LM in one free MIT app.',
              'You need offline PDF RAG with citations, offline voice and a 59-language translator.',
              'You connect to Ollama or OpenAI-compatible servers alongside local models.',
              'You want Code mode paired with Termux that asks before every file write and command.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <Verdict>
              <p>
                Stay with PocketPal AI if you need iOS parity or a simple GGUF
                chat app. Pick Blorple for the broadest free MIT Android
                workspace, Google AI Edge Gallery for LiteRT-LM benchmarking,
                AnythingLLM Mobile for Word/Excel RAG with desktop sync,
                ChatterUI for free roleplay, SmolChat for minimal GGUF chat,
                Layla for a paid companion with 100+ voices, or MLC Chat for
                compiled GPU runtimes.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={POCKETPAL_ALT_FAQ}
            path="/compare/pocketpal-ai-alternatives"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Head-to-head</span> deep
                  dives.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Comparison',
                  title: 'Blorple vs PocketPal AI',
                  body: 'Full feature-by-feature table between Blorple and PocketPal AI.',
                  href: '/compare/blorple-vs-pocketpal-ai',
                },
                {
                  label: 'Comparison',
                  title: 'Blorple vs Google AI Edge Gallery',
                  body: 'How Blorple compares with Google’s LiteRT showcase.',
                  href: '/compare/blorple-vs-google-ai-edge-gallery',
                },
                {
                  label: 'Comparison',
                  title: 'Blorple vs Layla',
                  body: 'Free MIT workspace compared with a paid AI companion.',
                  href: '/compare/blorple-vs-layla-ai',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'PocketPal AI repository',
                href: 'https://github.com/a-ghorbani/pocketpal-ai',
              },
              {
                label: 'PocketPal AI on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.pocketpalai',
              },
              {
                label: 'Google AI Edge Gallery repository',
                href: 'https://github.com/google-ai-edge/gallery',
              },
              {
                label: 'Google AI Edge Gallery on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.google.ai.edge.gallery',
              },
              {
                label: 'AnythingLLM website',
                href: 'https://anythingllm.com/',
              },
              {
                label: 'AnythingLLM repository',
                href: 'https://github.com/Mintplex-Labs/anything-llm',
              },
              {
                label: 'AnythingLLM on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.anythingllm',
              },
              {
                label: 'ChatterUI repository',
                href: 'https://github.com/Vali-98/ChatterUI',
              },
              {
                label: 'SmolChat repository',
                href: 'https://github.com/shubham0204/SmolChat-Android',
              },
              {
                label: 'SmolChat on Google Play',
                href: 'https://play.google.com/store/apps/details?id=io.shubham0204.smollmandroid',
              },
              {
                label: 'Layla website',
                href: 'https://www.layla-network.ai',
              },
              {
                label: 'Layla on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.layla',
              },
              {
                label: 'MLC LLM repository',
                href: 'https://github.com/mlc-ai/mlc-llm',
              },
              {
                label: 'MLC LLM Android documentation',
                href: 'https://llm.mlc.ai/docs/deploy/android.html',
              },
              {
                label: 'Blorple repository',
                href: GITHUB_REPO,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Try Blorple on Android."
        body="Free, MIT licensed, with GitHub APKs and an open Google Play beta."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* vs Google AI Edge Gallery                                          */
/* ================================================================== */

const EDGE_GALLERY_FAQ: Faq[] = [
  {
    question: 'Does Blorple run LiteRT-LM models like Google AI Edge Gallery?',
    answer:
      'Yes. Blorple runs both LiteRT-LM models and GGUF models through llama.cpp on Android. Google AI Edge Gallery focuses on LiteRT and LiteRT-LM rather than arbitrary GGUF files.',
  },
  {
    question: 'Where is Google AI Edge Gallery better than Blorple?',
    answer:
      'Google AI Edge Gallery is available on both iOS and Android, uses the Apache-2.0 license, ships directly on public Google Play and the Apple App Store, and includes built-in Thinking Mode, Ask Image, Audio Scribe, instant media search and CPU/GPU/NPU speed benchmarks.',
  },
  {
    question: 'Can Google AI Edge Gallery connect to Ollama or chat with local PDFs?',
    answer:
      'Google AI Edge Gallery is built as an on-device LiteRT showcase. If you need offline PDF RAG with citations, a 59-language offline translator, remote Ollama or OpenAI-compatible API switching, or a Termux coding agent, Blorple includes those workflows.',
  },
  {
    question: 'Are both apps free and open source?',
    answer:
      'Yes. Google AI Edge Gallery is free under the Apache-2.0 license. Blorple is free under the MIT license with no paid tiers.',
  },
];

export function GoogleAiEdgeGalleryComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple vs Google AI Edge Gallery',
          description:
            'Compare Blorple and Google AI Edge Gallery on Android: LiteRT-LM plus GGUF support, offline PDF RAG, 59-language translator, Ollama/OpenAI APIs and Termux Code mode vs Google’s LiteRT showcase.',
          path: '/compare/blorple-vs-google-ai-edge-gallery',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="Blorple"
        title=" vs Google AI Edge Gallery."
        lede="Google’s official LiteRT showcase compared with an everyday Android AI workspace."
        trail={[
          { name: 'Compare', path: '/compare' },
          {
            name: 'vs Google AI Edge Gallery',
            path: '/compare/blorple-vs-google-ai-edge-gallery',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Both free &amp; open source</span>
          <span className="pill">Both run LiteRT-LM</span>
          <span className="pill">Blorple adds GGUF + Termux</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              Google AI Edge Gallery is Google&apos;s open-source on-device
              GenAI showcase built on LiteRT and LiteRT-LM, with 25,600+ GitHub
              stars, 1,000,000+ Google Play downloads and an Apple App Store
              release. It is a fast way to test Gemma, Llama and Phi on CPU, GPU
              and NPU with Thinking Mode, Ask Image, Audio Scribe and instant
              media search.
            </p>
            <p>
              Blorple runs LiteRT-LM too, and adds arbitrary GGUF models through{' '}
              <code>llama.cpp</code>, offline PDF RAG, offline voice and a
              59-language translator, remote Ollama and OpenAI-compatible APIs,
              and <Link href="/code">Code mode</Link> paired with Termux. It is
              free, MIT licensed for Android 7.0+, with GitHub APKs and a{' '}
              <Link href="/beta">Google Play closed beta</Link>.
            </p>
          </Prose>

          <CompareTable
            them="Google AI Edge Gallery"
            caption="Feature comparison between Blorple and Google AI Edge Gallery."
            rows={[
              {
                label: 'Platforms',
                us: 'Android 7.0+ (arm64, x86_64, armeabi-v7a)',
                them: 'Android and iOS',
              },
              {
                label: 'Distribution',
                us: (
                  <>
                    Production-signed GitHub APKs and{' '}
                    <Link href="/beta">Google Play closed beta</Link>
                  </>
                ),
                them: 'Google Play, Apple App Store and GitHub',
              },
              {
                label: 'License and price',
                us: 'Free, MIT, zero paid tiers',
                them: 'Free, Apache-2.0',
              },
              {
                label: 'On-device runtimes',
                us: 'GGUF (llama.cpp) + LiteRT-LM',
                them: 'LiteRT and LiteRT-LM',
              },
              {
                label: 'Models',
                us: 'Pinned starter GGUFs, Hugging Face GGUF & LiteRT-LM search, local .gguf import',
                them: 'Gemma, Llama and Phi models built for LiteRT-LM',
              },
              {
                label: 'Hardware & benchmarks',
                us: 'CPU baseline, Vulkan toggle, RAM/chip fit check and built-in benchmark',
                them: 'CPU, GPU and NPU paths with TTFT and decode speed benchmarking',
              },
              {
                label: 'Vision & audio',
                us: 'Vision inputs, Whisper dictation/transcription, hands-free voice and neural TTS',
                them: 'Ask Image, Audio Scribe and instant media search',
              },
              {
                label: 'Offline PDF RAG',
                us: 'Built in: PDF, TXT, Markdown and CSV with source-passage citations',
                them: 'Not a built-in document RAG workflow',
              },
              {
                label: 'Offline translator',
                us: '59-language offline text and camera translator',
                them: 'Not a built-in 59-language translator',
              },
              {
                label: 'Remote Ollama & OpenAI APIs',
                us: 'Connects to Ollama and any OpenAI-compatible API; also serves local /v1 and /ui',
                them: 'Local LiteRT showcase; no remote Ollama or OpenAI client',
              },
              {
                label: 'Termux coding agent',
                us: (
                  <>
                    <Link href="/code">Code mode</Link> paired with Termux,
                    Android Linux Terminal or SSH; asks before every file write
                    and command by default
                  </>
                ),
                them: 'None',
              },
              {
                label: 'Network controls',
                us: 'Strict Offline toggle, live session audit log and encrypted .pllm backups',
                them: 'On-device execution; Apache-2.0 open source',
              },
            ]}
          />

          <ChoiceCards
            them="Google AI Edge Gallery"
            themItems={[
              'You want Google’s official LiteRT and LiteRT-LM showcase app.',
              'You want built-in TTFT and decode speed benchmarks across CPU, GPU and NPU.',
              'You want Ask Image, Audio Scribe, Thinking Mode and instant media search in one demo app.',
              'You use an iPhone or iPad, or prefer an Apache-2.0 license with an explicit patent grant.',
            ]}
            usItems={[
              'You want arbitrary Hugging Face GGUF models alongside LiteRT-LM on Android.',
              'You need offline PDF RAG with citations and a 59-language offline translator.',
              'You switch between on-device models and remote Ollama or OpenAI-compatible APIs.',
              'You want Code mode paired with Termux with approval prompts before every edit and command.',
              'You want Strict Offline network blocking and encrypted local backups on Android 7.0+.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Developer showcase</span> vs
                  daily workspace.
                </>
              }
            />
            <Prose>
              <h2>Where Google AI Edge Gallery excels</h2>
              <p>
                Google AI Edge Gallery is the cleanest way to try Google&apos;s
                LiteRT stack on a phone. Its Thinking Mode, Ask Image, Audio
                Scribe and instant media search work out of the box, and its
                TTFT and decode speed readouts make hardware testing simple on
                CPU, GPU and NPU. It also runs on iOS as well as Android.
              </p>

              <h2>Where Blorple goes further on Android</h2>
              <p>
                Most open-weight models released each week ship first as GGUF
                files on Hugging Face. Blorple runs both GGUF via{' '}
                <code>llama.cpp</code> and LiteRT-LM in the same app, and lets
                you switch to a home Ollama box or any OpenAI-compatible API
                when a phone model is too small.
              </p>

              <h2>Documents, translation and Termux</h2>
              <p>
                Blorple adds daily tools around the model: offline PDF RAG with
                citations, a 59-language offline text and camera translator,
                Strict Offline traffic controls, and{' '}
                <Link href="/code">Code mode</Link> connected to Termux with
                per-action approval prompts.
              </p>
            </Prose>

            <Verdict>
              <p>
                Install Google AI Edge Gallery if you want Google&apos;s
                official LiteRT-LM showcase, CPU/GPU/NPU speed benchmarks or iOS
                support. Pick Blorple if you want a daily Android AI workspace
                that combines GGUF and LiteRT-LM with offline PDF RAG, offline
                translation, remote Ollama and OpenAI APIs, and Termux Code
                mode.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={EDGE_GALLERY_FAQ}
            path="/compare/blorple-vs-google-ai-edge-gallery"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">More Android</span>{' '}
                  comparisons.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Roundup',
                  title: 'PocketPal AI alternatives for Android in 2026',
                  body: 'Seven offline Android apps ranked side by side.',
                  href: '/compare/pocketpal-ai-alternatives',
                },
                {
                  label: 'Code Mode',
                  title: 'Blorple Code with Termux',
                  body: 'Approval-gated file edits and shell commands on your phone.',
                  href: '/code',
                },
                {
                  label: 'Beta',
                  title: 'Join the Google Play beta',
                  body: 'Test Blorple on Google Play or verify the GitHub APK.',
                  href: '/beta',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Google AI Edge Gallery repository',
                href: 'https://github.com/google-ai-edge/gallery',
              },
              {
                label: 'Google AI Edge Gallery on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.google.ai.edge.gallery',
              },
              {
                label: 'Blorple repository',
                href: GITHUB_REPO,
              },
              {
                label: 'Blorple known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Run GGUF and LiteRT-LM in one app."
        body="Free, MIT licensed, with GitHub APKs and an open Google Play beta."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* AI coding agents in Termux on Android                              */
/* ================================================================== */

const TERMUX_CODING_FAQ: Faq[] = [
  {
    question: 'Why do desktop AI coding CLIs often fail to install in Termux?',
    answer:
      'Android uses the Bionic libc and aarch64 paths that desktop npm and pip packages rarely test. Gemini CLI often hits node-gyp native build failures, Aider frequently breaks on missing aarch64 Python wheels such as numpy, scipy and multidict, and Codex CLI lacks an official Android binary.',
  },
  {
    question: 'Does Blorple Code mode work offline in Termux?',
    answer:
      'Yes. Blorple runs GGUF (llama.cpp) and LiteRT-LM models directly on the phone and talks to Termux over 127.0.0.1 loopback. You can also switch to Ollama or any OpenAI-compatible API when you want a larger remote model.',
  },
  {
    question: 'How does Blorple handle file writes and shell commands?',
    answer:
      'Blorple Code mode defaults to Manual mode, which asks for your approval before every file write and shell command. You can switch to Accept edits, Plan, Build or Bypass all modes when you want fewer prompts.',
  },
  {
    question: 'Which terminal CLI is easiest to run directly inside Termux without proot?',
    answer:
      'OpenCode has a community native Termux Bionic port (guysoft/opencode-termux) that provides an aarch64 binary without proot-distro. Claude Code can also run through Termux Node.js, though many developers still fall back to proot-distro Ubuntu.',
  },
];

const TERMUX_CODING_TABLE = [
  {
    name: 'Blorple Code mode',
    setup:
      'One setup command in Termux (127.0.0.1 loopback bridge). Also pairs with Android Linux Terminal or SSH.',
    models:
      'Free MIT app. On-device GGUF/LiteRT-LM, Ollama, or any OpenAI-compatible API.',
    approvals:
      'Native Android UI. Asks before every file write and command by default (5 permission modes).',
    offline: 'Yes, using on-device GGUF or LiteRT-LM models.',
  },
  {
    name: 'Claude Code',
    setup:
      'Termux Node.js or proot-distro Ubuntu (npm install -g @anthropic-ai/claude-code).',
    models:
      'Commercial Anthropic API billing or Claude subscription (or third-party routers like OpenRouter).',
    approvals: 'Terminal CLI prompts inside Termux.',
    offline: 'Cloud-dependent by default.',
  },
  {
    name: 'OpenAI Codex CLI',
    setup:
      'No official Android binary; relies on community aarch64 builds such as @mmmbuto/codex-cli-termux or forks.',
    models: 'Open-source CLI; requires OpenAI API or ChatGPT account billing.',
    approvals: 'Terminal CLI prompts inside Termux.',
    offline: 'Cloud-dependent.',
  },
  {
    name: 'Google Gemini CLI',
    setup:
      'npm install -g @google/gemini-cli often hits node-gyp errors on Android; needs C++ toolchains, proot-distro or community scripts plus termux-open-url for OAuth.',
    models: 'Open-source CLI; uses Google AI Studio or Gemini API tiers.',
    approvals: 'Terminal CLI prompts inside Termux.',
    offline: 'No, cloud-dependent.',
  },
  {
    name: 'Aider',
    setup:
      'Python aider-chat frequently breaks in native Termux on missing aarch64 wheels (numpy, scipy, multidict), pushing users to proot-distro.',
    models:
      'Free open-source CLI; bring your own cloud API or local Ollama/OpenAI server.',
    approvals: 'Git-integrated terminal workflow inside Termux.',
    offline: 'Only if pointed at a separate local model server.',
  },
  {
    name: 'OpenCode',
    setup:
      'Native Termux Bionic port (guysoft/opencode-termux) supplies an aarch64 binary without proot.',
    models:
      'Open-source terminal agent (anomalyco/opencode); bring your own API or local server.',
    approvals: 'Terminal TUI inside Termux.',
    offline: 'Only if pointed at a separate local model server.',
  },
];

export function TermuxCodingAgentsComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'AI coding agents in Termux on Android',
          description:
            'Compare Blorple Code mode with Claude Code, Codex CLI, Gemini CLI, Aider and OpenCode in Termux on Android across setup friction, model choice, price, approvals and offline use.',
          path: '/compare/termux-ai-coding-agents-android',
          type: 'TechArticle',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="AI coding agents"
        title=" in Termux on Android."
        lede="Blorple Code mode compared with Claude Code, Codex CLI, Gemini CLI, Aider and OpenCode on setup friction, model price, approvals and offline support."
        trail={[
          { name: 'Compare', path: '/compare' },
          {
            name: 'Termux AI coding agents',
            path: '/compare/termux-ai-coding-agents-android',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">6 Termux coding setups</span>
          <span className="pill">Checked 2026-12-03</span>
          <span className="pill">Offline + remote models</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              Installing desktop AI coding CLIs in Termux is rarely smooth.
              Gemini CLI often hits <code>node-gyp</code> native build failures,
              Aider breaks on missing <code>aarch64</code> Python wheels, and
              Codex CLI has no official Android binary. Many Android developers
              either set up a full <code>proot-distro</code> Ubuntu environment
              or pay for an Ubuntu container app like Cosyra just to get a
              working shell agent.
            </p>
            <p>
              <Link href="/code">Blorple Code mode</Link> takes a lighter path.
              The UI and optional local model run natively in Blorple, while one
              small Go bridge runs in Termux on <code>127.0.0.1</code>. It also
              pairs with Android Linux Terminal or SSH, asks before every file
              write and command by default, and works with local GGUF or
              LiteRT-LM models, Ollama, or any OpenAI-compatible API.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Side by side"
              title={
                <>
                  <span className="display-muted">Six coding agents</span> on
                  Android.
                </>
              }
            />
            <div className="table-wrap">
              <table className="data-table">
                <caption className="visually-hidden">
                  Comparison of Blorple Code mode, Claude Code, OpenAI Codex
                  CLI, Google Gemini CLI, Aider and OpenCode in Termux on
                  Android across setup friction, model choice and price,
                  approvals and UI, and offline support.
                </caption>
                <thead>
                  <tr>
                    <th scope="col">Agent</th>
                    <th scope="col">Termux setup friction</th>
                    <th scope="col">Model choice &amp; price</th>
                    <th scope="col">Approvals &amp; UI</th>
                    <th scope="col">Works offline</th>
                  </tr>
                </thead>
                <tbody>
                  {TERMUX_CODING_TABLE.map((row) => (
                    <tr key={row.name}>
                      <th scope="row">{row.name}</th>
                      <td>{row.setup}</td>
                      <td>{row.models}</td>
                      <td>{row.approvals}</td>
                      <td>{row.offline}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>

          <ChoiceCards
            them="a terminal CLI in Termux"
            themItems={[
              'You already pay for Claude, OpenAI or Gemini plans and want their exact CLI on Android.',
              'You prefer a pure terminal TUI and Git-commit workflows like Aider or OpenCode.',
              'You are comfortable maintaining proot-distro Ubuntu or community aarch64 builds.',
              'You always have internet access and want frontier cloud models.',
            ]}
            usItems={[
              'You want one Termux setup command with no node-gyp, wheel or proot troubleshooting.',
              'You want touch-friendly approval cards before every file write and shell command.',
              'You want true offline coding with on-device GGUF or LiteRT-LM models.',
              'You want to switch between local phone models, Ollama and any OpenAI-compatible API in one free MIT app.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Setup, cost, approvals</span>{' '}
                  and offline reality.
                </>
              }
            />
            <Prose>
              <h2>Setup friction in Termux</h2>
              <p>
                Use Termux from F-Droid or GitHub releases rather than the
                deprecated Play Store build. From there, desktop CLIs vary
                widely. Claude Code (~158,000 GitHub stars) installs via Node.js
                or <code>proot-distro</code> Ubuntu. Codex CLI (~137,000 stars)
                relies on unofficial community <code>aarch64</code> builds such
                as <code>@mmmbuto/codex-cli-termux</code>. Gemini CLI (58,800+
                stars) frequently trips over <code>node-gyp</code> builds and
                browser OAuth via <code>termux-open-url</code>. Aider (~50,000
                stars) hits missing <code>numpy</code>, <code>scipy</code> and{' '}
                <code>multidict</code> wheels on native Termux. OpenCode
                (~230,800 stars) avoids <code>proot</code> through the community
                Bionic port at <code>guysoft/opencode-termux</code>.
              </p>
              <p>
                Blorple Code mode skips Node and Python toolchains completely.
                One command installs a ~6 MB Go bridge in Termux that verifies
                its SHA-256 sum and listens only on <code>127.0.0.1</code>. You
                can also pair Blorple with Android Linux Terminal or an SSH
                host.
              </p>

              <h2>Model choice, price and offline use</h2>
              <p>
                Claude Code, Codex CLI and Gemini CLI are built around their
                vendors&apos; cloud accounts or API tiers. Aider and OpenCode
                are model-agnostic and free to install, so you can point them at
                a cloud API or a separate local server. Blorple is free and MIT
                licensed, runs GGUF and LiteRT-LM models inside the same app for
                offline coding, and connects to Ollama or any OpenAI-compatible
                server whenever you want a bigger model.
              </p>

              <h2>Approvals on a phone screen</h2>
              <p>
                Reading diffs inside a small terminal keyboard is tedious.
                Blorple renders file writes and shell commands as native Android
                approval cards. Manual mode is the default and asks before every
                write and command. You can switch to Accept edits, Plan, Build
                or Bypass all when you want more automation. See the full setup
                on the <Link href="/code">Blorple Code page</Link> or join the{' '}
                <Link href="/beta">Google Play closed beta</Link>.
              </p>
            </Prose>

            <Verdict>
              <p>
                Use Claude Code, Codex CLI, Gemini CLI, Aider or OpenCode in
                Termux if you want a pure terminal workflow and already rely on
                their cloud plans or <code>proot</code> setup. Choose Blorple
                Code mode if you want a one-command Termux bridge, native
                Android approval prompts, zero subscription lock-in and the
                option to code completely offline.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={TERMUX_CODING_FAQ}
            path="/compare/termux-ai-coding-agents-android"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Set up coding</span> on
                  Android.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Code Mode',
                  title: 'Blorple Code overview',
                  body: 'Setup command, five permission modes and the 127.0.0.1 loopback bridge.',
                  href: '/code',
                },
                {
                  label: 'Guide',
                  title: 'Run an AI coding agent with Termux',
                  body: 'Step-by-step walkthrough from Termux install to your first approved command.',
                  href: '/blog/ai-coding-agent-on-android-termux',
                },
                {
                  label: 'Beta',
                  title: 'Join the Google Play beta',
                  body: 'Get Play Store test builds or download signed GitHub APKs.',
                  href: '/beta',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Claude Code repository',
                href: 'https://github.com/anthropics/claude-code',
              },
              {
                label: 'OpenAI Codex CLI repository',
                href: 'https://github.com/openai/codex',
              },
              {
                label: 'Google Gemini CLI repository',
                href: 'https://github.com/google-gemini/gemini-cli',
              },
              {
                label: 'Aider repository',
                href: 'https://github.com/Aider-AI/aider',
              },
              {
                label: 'OpenCode repository',
                href: 'https://github.com/anomalyco/opencode',
              },
              {
                label: 'OpenCode native Termux port',
                href: 'https://github.com/guysoft/opencode-termux',
              },
              {
                label: 'Cosyra',
                href: 'https://cosyra.com',
              },
              {
                label: 'Blorple repository',
                href: GITHUB_REPO,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Pair Blorple with Termux in one command."
        body="Free, MIT licensed, with approval prompts on every edit and command."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* vs Layla                                                           */
/* ================================================================== */

const LAYLA_FAQ: Faq[] = [
  {
    question: 'Is Blorple a free open-source alternative to Layla?',
    answer:
      'Yes for everyday local AI productivity. Blorple is free and MIT open source on Android with GGUF and LiteRT-LM models, offline PDF RAG, offline voice, a 59-language translator, remote Ollama and OpenAI APIs, and Termux Code mode. Layla costs around $19.99 upfront plus optional in-app tiers and is closed source.',
  },
  {
    question: 'Where is Layla better than Blorple?',
    answer:
      'Layla is built for character roleplay and AI companions, offering long-term companion memory, custom personas, 100+ TTS voices, built-in Python agents, iOS support alongside Android, and an optional Layla Cloud companion app.',
  },
  {
    question: 'What is the best free alternative to Layla for character roleplay?',
    answer:
      'If Character Card v2 roleplay and custom chat templates are your main goal on Android, ChatterUI (free, AGPL-3.0, GitHub APK) is purpose-built for that workflow. Blorple focuses on productivity, documents, translation and coding.',
  },
  {
    question: 'Do both apps run GGUF and LiteRT models offline?',
    answer:
      'Yes. Both Blorple and Layla support local GGUF and LiteRT inference on Android. Layla recommends 8 GB+ RAM; Blorple supports Android 7.0+ and checks model size against your phone’s RAM before loading.',
  },
];

export function LaylaComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple vs Layla',
          description:
            'Compare Blorple and Layla on Android: a free MIT open-source offline AI workspace vs a paid closed-source AI companion app.',
          path: '/compare/blorple-vs-layla-ai',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="Blorple"
        title=" vs Layla."
        lede="A free MIT productivity workspace compared with a paid closed-source AI companion."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs Layla', path: '/compare/blorple-vs-layla-ai' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Blorple: free &amp; MIT</span>
          <span className="pill">Layla: paid &amp; closed source</span>
          <span className="pill">Both run GGUF + LiteRT</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Prose>
            <p>
              Layla is a paid, closed-source offline AI companion for Android
              and iOS with 10,000+ paid Google Play downloads. It costs around
              $19.99 upfront with optional in-app tiers (Monarch, Birdwing and
              Blue Morpho) and a feature-limited free APK. It stands out for
              character roleplay, long-term memory, 100+ TTS voices, local
              Stable Diffusion, Python agents and an optional Layla Cloud app.
            </p>
            <p>
              Blorple is free and MIT open source on Android 7.0+ with no
              upfront fee, no subscriptions and no paid tiers. It focuses on
              daily utility: GGUF (<code>llama.cpp</code>) and LiteRT-LM models,
              offline PDF RAG with citations, offline voice, a 59-language
              offline translator, remote Ollama and OpenAI-compatible APIs, and{' '}
              <Link href="/code">Code mode</Link> paired with Termux. Get signed
              GitHub APKs or join the{' '}
              <Link href="/beta">Google Play closed beta</Link>.
            </p>
          </Prose>

          <CompareTable
            them="Layla"
            caption="Feature and pricing comparison between Blorple and Layla."
            rows={[
              {
                label: 'Price',
                us: 'Free; zero upfront fee, subscriptions or in-app tiers',
                them: 'Paid (~$19.99 one-time) plus optional in-app tiers (Monarch, Birdwing, Blue Morpho); feature-limited free APK',
              },
              {
                label: 'License & source',
                us: 'Open source (MIT)',
                them: 'Closed source',
              },
              {
                label: 'Platforms & RAM',
                us: 'Android 7.0+ with RAM/chip fit check',
                them: 'Android and iOS; recommends 8 GB+ RAM',
              },
              {
                label: 'Distribution',
                us: (
                  <>
                    Production-signed GitHub APKs and{' '}
                    <Link href="/beta">Google Play closed beta</Link>
                  </>
                ),
                them: 'Google Play, Apple App Store and website APK',
              },
              {
                label: 'On-device runtimes',
                us: 'GGUF (llama.cpp) + LiteRT-LM',
                them: 'GGUF and LiteRT',
              },
              {
                label: 'Primary focus',
                us: 'Documents, translation, remote APIs, tools and coding',
                them: 'Character roleplay, custom personas and companion memory',
              },
              {
                label: 'Offline PDF RAG',
                us: 'Built in: PDF, TXT, Markdown and CSV with source-passage citations',
                them: 'Focused on long-term companion memory rather than citation PDF RAG',
              },
              {
                label: 'Voice & TTS',
                us: 'Offline Whisper dictation/transcription, hands-free voice and neural TTS',
                them: '100+ TTS voices for companion chat',
              },
              {
                label: 'Offline translator',
                us: 'Built-in 59-language offline text and camera translator',
                them: 'Not a primary documented feature',
              },
              {
                label: 'Image generation',
                us: 'On-device Stable Diffusion Image Studio and background removal',
                them: 'Local Stable Diffusion image generation',
              },
              {
                label: 'Remote APIs & cloud',
                us: 'Connects to Ollama and any OpenAI-compatible API; embedded /v1 + /ui server',
                them: 'Optional separate Layla Cloud app',
              },
              {
                label: 'Coding & agents',
                us: (
                  <>
                    <Link href="/code">Code mode</Link> paired with Termux,
                    Android Linux Terminal or SSH with approval prompts
                  </>
                ),
                them: 'Built-in Python agents',
              },
              {
                label: 'Privacy verification',
                us: 'Readable MIT code, CI check blocking analytics SDKs, Strict Offline mode and audit log',
                them: 'Offline local execution; closed source',
              },
            ]}
          />

          <ChoiceCards
            them="Layla"
            themItems={[
              'You want an AI companion built around character roleplay and long-term memory.',
              'You want 100+ TTS voices and built-in Python agents in one packaged app.',
              'You use iOS alongside Android, or want the optional Layla Cloud app.',
              'You are happy paying upfront and do not need open-source code.',
            ]}
            usItems={[
              'You want a free, MIT open-source Android app with zero paywalls or in-app tiers.',
              'You need offline PDF RAG with citations and a 59-language offline translator.',
              'You connect to Ollama or OpenAI-compatible servers alongside local models.',
              'You want Code mode paired with Termux with approval prompts before every file write and command.',
              'You want auditable open-source privacy with Strict Offline controls and encrypted backups.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Paid companion</span> vs free
                  open-source toolkit.
                </>
              }
            />
            <Prose>
              <h2>Price and open source</h2>
              <p>
                Layla is a commercial closed-source app priced around $19.99 on
                Google Play, with optional Monarch, Birdwing and Blue Morpho
                in-app tiers and a feature-limited free APK. Blorple is MIT
                licensed and completely free: every runtime and feature ships in
                the public codebase and builds, so you can inspect the source
                and verify network behavior yourself.
              </p>

              <h2>Roleplay vs productivity</h2>
              <p>
                The two apps aim at different habits. Layla invests heavily in
                character personas, long-term companion memory and 100+ TTS
                voices. Blorple invests in practical phone workflows: searching
                local PDFs with citations, translating 59 languages offline,
                connecting to Ollama or OpenAI-compatible servers, and editing
                code in Termux with{' '}
                <Link href="/code">approval-gated Code mode</Link>.
              </p>

              <h2>Want free roleplay instead?</h2>
              <p>
                If Character Card v2 roleplay and deep sampler controls are the
                main reason you looked at Layla, ChatterUI is a strong free
                open-source (AGPL-3.0) Android alternative distributed via GitHub
                APK.
              </p>
            </Prose>

            <Verdict>
              <p>
                Choose Layla if you want a packaged character companion with
                100+ TTS voices, long-term memory and iOS support, and do not
                mind paying upfront for closed-source software. Choose Blorple
                if you want a free, MIT open-source Android app for local GGUF
                and LiteRT-LM models, offline PDF RAG, offline translation,
                Ollama/OpenAI APIs and Termux Code mode. Choose ChatterUI if
                free Character Card v2 roleplay is your priority.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={LAYLA_FAQ}
            path="/compare/blorple-vs-layla-ai"
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Explore more</span> Android
                  options.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Roundup',
                  title: 'PocketPal AI alternatives for Android in 2026',
                  body: 'Compare Blorple, ChatterUI, Layla, AnythingLLM Mobile and more.',
                  href: '/compare/pocketpal-ai-alternatives',
                },
                {
                  label: 'Code Mode',
                  title: 'Blorple Code with Termux',
                  body: 'Approval-gated local coding agent on Android.',
                  href: '/code',
                },
                {
                  label: 'Beta',
                  title: 'Join the Google Play beta',
                  body: 'Get Blorple on Google Play or verify the GitHub APK.',
                  href: '/beta',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Layla website',
                href: 'https://www.layla-network.ai',
              },
              {
                label: 'Layla on Google Play',
                href: 'https://play.google.com/store/apps/details?id=com.layla',
              },
              {
                label: 'ChatterUI repository',
                href: 'https://github.com/Vali-98/ChatterUI',
              },
              {
                label: 'Blorple repository',
                href: GITHUB_REPO,
              },
              {
                label: 'Blorple known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Run private AI with zero paywalls."
        body="Free, MIT licensed, with GitHub APKs and an open Google Play beta."
        version={version}
      />
    </>
  );
}
