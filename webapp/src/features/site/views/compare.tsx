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
        muted="No scoreboards."
        title=" Just the trade-offs."
        lede="Compare every local AI project by what it actually ships: runtimes, document RAG, tools, voice, local servers, pricing and privacy controls."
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
              body="Going to a store, running a server, compiling a model and reading source code are different needs. Each page starts with the short answer."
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
        body="Blorple is MIT licensed. The APK is free, the source is public, and the known limitations are written down."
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
        lede="Both run GGUF models offline under the MIT licence. PocketPal covers iOS and store distribution; Blorple packs a full Android workspace—dual runtimes, hybrid PDF RAG, tools, MCP, Image Studio, offline translation and a free local server—with zero paywall."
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
              If you want an all-in-one Android workspace—GGUF and LiteRT-LM
              models with dynamic RAM fit checks, hybrid PDF/Markdown/CSV RAG
              with citations, 20+ confirmed Android tools, MCP servers, Image
              Studio, a 59-language offline translator, Strict Offline traffic
              blocking and a free OpenAI-compatible server with `/ui` chat—Blorple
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
        body="Blorple is MIT licensed and 100% free — GGUF + LiteRT-LM, hybrid PDF RAG, 20+ tools, MCP, Image Studio, offline translation and a local API server."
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
      'No. They are separate MIT-licensed projects. Pocket LLM is dineshsoudagar/local-llms-on-android (LiteRT and ONNX, with GGUF and media Pro tools on Google Play). Blorple is this project (Flutter + llama.cpp + LiteRT-LM), shipping all features—including GGUF, LiteRT-LM, hybrid RAG, Image Studio, 59-language translator, neural TTS, MCP servers and a browser /ui server—free in its GitHub APK.',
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
        muted="Two MIT Android apps,"
        title=" zero paywall on Blorple."
        lede="Pocket LLM puts GGUF and media tools behind Google Play and a €2.99 Pro upgrade. Blorple ships GGUF, LiteRT-LM, Image Studio, a 59-language translator, browser /ui chat, hybrid RAG, MCP tools and Strict Offline free in one MIT build."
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
                (`/ui`) alongside `/v1` — features Pocket LLM gates behind a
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
                Store delivery or ONNX Runtime. Choose Blorple for the full
                MIT-licensed Android toolkit—GGUF + LiteRT-LM, hybrid RAG
                citations, Image Studio, 59-language offline translation, MCP
                servers, `/ui` web chat, Strict Offline and encrypted backups—with
                zero paywall.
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
        body="GGUF + LiteRT-LM, hybrid RAG, Image Studio, 59-language translator, MCP tools and /ui browser chat — free with zero Pro tier."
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
        lede="MLC LLM is a compiler, runtime and SDK for running models on many devices. Blorple is an Android chat workspace for GGUF files. Comparing them feature by feature misses the point, so this page compares the jobs they do."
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
        body="Install the APK, pick a pinned model and start a chat. The source is still there when you want to go deeper."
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
        muted="A server and a client"
        title=" walk into a phone."
        lede="Ollama runs models on a computer. Blorple runs them on your phone and can also use Ollama as a server. They are complementary, not interchangeable. Here is when to use which, including the network setup that makes it work."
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
        body="Blorple runs GGUF models with no server, and connects to Ollama when you have one."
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
        lede="No affiliate links and no sponsored placements. Compare every local AI option by runtime, document RAG, tools, voice, local server, pricing and privacy boundary."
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
                <h2>Blorple — best all-in-one Android workspace</h2>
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
                <h2>PocketPal AI — best for iOS &amp; app stores</h2>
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
                <h2>Pocket LLM — Play Store LiteRT/ONNX app</h2>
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
                <h2>MLC Chat — the runtime &amp; SDK reference</h2>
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
                <h2>Ollama — the desktop &amp; server host</h2>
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
                trusted LAN or VPN—keeping small on-device models ready whenever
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
                MIT-licensed feature set—combining GGUF + LiteRT-LM execution,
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
        body="Free, MIT licensed, production-signed and verifiable — download Blorple or inspect the source on GitHub."
        version={version}
      />
    </>
  );
}
