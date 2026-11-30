import Link from 'next/link';
import type { ReactNode } from 'react';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  LICENSE_URL,
  SITE_NAME,
} from '../config';
import {
  Callout,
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
            <th scope="col">PocketLLM Lite</th>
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
        <h2>Choose PocketLLM Lite if…</h2>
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
    label: 'Comparison',
    title: 'PocketLLM Lite vs PocketPal AI',
    body: 'The strongest store app, compared honestly. PocketPal wins on distribution, iOS and voices; PocketLLM Lite wins on documents and auditability.',
    href: '/compare/pocketllm-vs-pocketpal-ai',
  },
  {
    label: 'Comparison',
    title: 'PocketLLM Lite vs Pocket LLM',
    body: 'Two MIT Android apps. Pocket LLM has LiteRT, OCR, a LAN web UI and a €2.99 Pro tier; PocketLLM Lite is GGUF-first with document citations.',
    href: '/compare/pocketllm-vs-pocket-llm',
  },
  {
    label: 'Comparison',
    title: 'PocketLLM Lite vs MLC LLM',
    body: 'A compiler and runtime compared with an end-user app. Different jobs, different install effort, different model formats.',
    href: '/compare/pocketllm-vs-mlc-llm',
  },
  {
    label: 'Comparison',
    title: 'PocketLLM Lite vs Ollama',
    body: 'Ollama runs on your computer. PocketLLM Lite runs on your phone and can use Ollama as a server. They work well together.',
    href: '/compare/pocketllm-vs-ollama',
  },
  {
    label: 'Roundup',
    title: 'Best offline AI apps for Android in 2026',
    body: 'Four picks for four different people, including the cases where PocketLLM Lite is the wrong choice.',
    href: '/compare/best-offline-ai-apps-android-2026',
  },
];

export function CompareHubPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Compare PocketLLM Lite with other local AI apps',
          description:
            'Honest comparisons with PocketPal AI, Pocket LLM, MLC LLM and Ollama, including where each alternative is the better choice.',
          path: '/compare',
        })}
      />
      <PageHero
        kicker="Compare"
        muted="No scoreboards."
        title=" Just the trade-offs."
        lede="Every app here is trying to keep AI on your device. They make different bets about models, platforms and distribution. This section says what each one does better, including when the answer is not PocketLLM Lite."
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
          <Callout title="We build one of these apps" tone="warn">
            <p>
              PocketLLM Lite is this project. We try to compensate by stating
              the other app&apos;s advantages first and linking to their own
              documentation. We have not run a head-to-head speed or quality
              test, so none of these pages claim one.
            </p>
          </Callout>

          <div className="section" style={{ paddingBottom: 0 }}>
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
                  PocketLLM Lite&apos;s own limits are on{' '}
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
                    <th scope="row">An app from a store, on iPhone or Android</th>
                    <td>PocketPal AI</td>
                    <td>App Store and Play Store distribution, neural voices, GPU/NPU paths.</td>
                  </tr>
                  <tr>
                    <th scope="row">A Play Store app with OCR, audio and a LAN web UI</th>
                    <td>Pocket LLM</td>
                    <td>LiteRT/ONNX, scanned-PDF OCR, a browser UI and a one-time Pro tier.</td>
                  </tr>
                  <tr>
                    <th scope="row">A runtime for research or your own app</th>
                    <td>MLC LLM</td>
                    <td>Compiler, runtime and SDKs for pre-converted models.</td>
                  </tr>
                  <tr>
                    <th scope="row">Models on a laptop, desktop or homelab</th>
                    <td>Ollama</td>
                    <td>Official desktop/server installs and an OpenAI-compatible endpoint.</td>
                  </tr>
                  <tr>
                    <th scope="row">An auditable Android workspace with document citations</th>
                    <td>PocketLLM Lite</td>
                    <td>GGUF on-device, pinned starters, RAG with source chips, Strict Offline.</td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </section>

      <CtaBand
        title="Read the code, not just the table."
        body="PocketLLM Lite is MIT licensed. The APK is free, the source is public, and the known limitations are written down."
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
    question: 'Is PocketPal AI better than PocketLLM Lite?',
    answer:
      'For most people who want to install an app from a store, yes. PocketPal is on the App Store and Google Play, works on iOS and Android, ships on-device neural voices and has GPU/NPU acceleration paths. PocketLLM Lite is Android-only, distributed as a production-signed GitHub APK (since v1.0.60) with no store listing, and focuses on document search, reasoning steps and an application-level network boundary. The better choice depends on which of those you need.',
  },
  {
    question: 'Are both apps open source?',
    answer:
      'Both app codebases are MIT licensed. That does not cover the models: each model file carries its own licence, and both apps let you download models from third parties. Check the model card before you redistribute or use a model commercially.',
  },
  {
    question: 'Can I use both apps with the same model file?',
    answer:
      'Both use GGUF models through llama.cpp, so a compatible GGUF file can often be used by both. Model templates and chat formats still affect quality. PocketLLM Lite pins and verifies its ten starter models; imported files are your responsibility.',
  },
  {
    question: 'Does PocketLLM Lite work on an iPhone?',
    answer:
      'No. PocketLLM Lite is an Android app. There is no iOS build and no web chat.',
  },
];

export function PocketPalComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'PocketLLM Lite vs PocketPal AI',
          description:
            'A factual comparison of PocketLLM Lite and PocketPal AI: platforms, distribution, models, documents, voice, pricing, network controls and verification.',
          path: '/compare/pocketllm-vs-pocketpal-ai',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="PocketLLM Lite"
        title=" vs PocketPal AI."
        lede="PocketPal is the most polished local-AI app on mobile, and it is on both app stores. PocketLLM Lite is narrower by design: an Android workspace for GGUF models, documents and an auditable network boundary."
        trail={[
          { name: 'Compare', path: '/compare' },
          {
            name: 'vs PocketPal AI',
            path: '/compare/pocketllm-vs-pocketpal-ai',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Both MIT licensed</span>
          <span className="pill">Both run GGUF on-device</span>
          <span className="pill">PocketPal: iOS + Android</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="The short answer" tone="neutral">
            <p>
              If you want a polished app from the App Store or Play Store, with
              iOS support and on-device neural voices, PocketPal is the safer
              recommendation. If you want an Android app you can audit, with
              document search, readable reasoning steps and a boundary that
              blocks app traffic, PocketLLM Lite is built for that. Neither is a
              drop-in replacement for the other.
            </p>
          </Callout>

          <CompareTable
            them="PocketPal AI"
            caption="Feature comparison between PocketLLM Lite and PocketPal AI, checked 30 November 2026."
            rows={[
              {
                label: 'Platforms',
                us: 'Android 7.0+ (arm64 recommended)',
                them: 'iOS, iPadOS and Android',
              },
              {
                label: 'Distribution',
                us: (
                  <>
                    GitHub APK, production-signed since v1.0.60.{' '}
                    <Link href="/download">How to verify it</Link>.
                  </>
                ),
                them: 'App Store and Google Play',
              },
              {
                label: 'Licence and price',
                us: 'MIT; no paid tier in the app',
                them: 'MIT; optional one-time PocketPal Plus in store builds for hands-free voice and the local API server. Source and GitHub APK include Plus.',
              },
              {
                label: 'On-device runtime',
                us: 'llama.cpp through llamadart; GGUF. Legacy Cactus bundles still load.',
                them: 'llama.cpp through llama.rn; GGUF. whisper.cpp and ONNX Runtime for voice.',
              },
              {
                label: 'Hardware paths',
                us: 'The published benchmark is CPU-only. No GPU or NPU numbers have been published.',
                them: 'CPU, GPU (Metal on iOS, OpenCL on Adreno) and NPU (Hexagon) paths with fallback.',
              },
              {
                label: 'Starter models',
                us: '10 pinned models with byte size, SHA-256 and licence. A mismatched download is rejected.',
                them: 'Model downloads from Hugging Face, including gated models with a token. No single pinned starter list in the README.',
              },
              {
                label: 'Document search',
                us: 'PDF, TXT, Markdown and CSV with keyword, semantic or hybrid retrieval and source-passage chips.',
                them: 'Not described as a core feature in the project README. Check the current app if document Q&A matters to you.',
              },
              {
                label: 'Voice',
                us: 'On-device Whisper dictation and voice conversation; system TTS. No neural voice bundle.',
                them: 'On-device Whisper plus on-device neural voices (Kokoro, Kitten, Supertonic, Phonon) or system voices.',
              },
              {
                label: 'Tools',
                us: 'Calculator, notes, reminders, clipboard, links and web search, each shown before it runs.',
                them: 'Calculator, date/time, rich HTML, opt-in web search and page reading inside a tool loop.',
              },
              {
                label: 'Local API server',
                us: 'Free and embedded: /v1/models, /v1/chat/completions with SSE, /v1/embeddings. Loopback by default; LAN mode has a warning.',
                them: 'PocketPal Plus feature in store builds; included in source and the GitHub APK. The project describes it as a local API server.',
              },
              {
                label: 'Network controls',
                us: 'Strict Offline blocks non-loopback app requests; a session audit log shows what the app tried.',
                them: 'Network is used only through features you turn on, per the project README. No Strict Offline equivalent is documented.',
              },
              {
                label: 'Localisation',
                us: 'English, Spanish, Chinese, Japanese, Korean and Hindi UI resources.',
                them: '16 languages, including full iPad support.',
              },
              {
                label: 'Verification',
                us: 'One physical phone benchmarked (Pixel 10). Several features are implemented and unit tested but not verified on a physical phone.',
                them: 'Store distribution and an optional public benchmark leaderboard. The project reports CPU/GPU/NPU paths across devices.',
              },
            ]}
          />

          <ChoiceCards
            them="PocketPal"
            themItems={[
              'You use an iPhone or iPad, or you want one app across both platforms.',
              'You want store distribution, normal signing and an update path you do not have to think about.',
              'You want neural on-device voices rather than the phone’s system TTS.',
              'You want GPU or NPU acceleration on supported chips.',
              'You want more languages and a larger community.',
            ]}
            usItems={[
              'You want to read and build the Android app yourself.',
              'You need document Q&A with visible source passages.',
              'You want reasoning steps surfaced as readable headlines and a steps sheet.',
              'You want an application-level network boundary you can switch on and audit.',
              'You want the local OpenAI-compatible server without a purchase.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">Two different</span>{' '}
                  products, not two skins.
                </>
              }
            />
            <Prose>
              <h2>Distribution is PocketPal&apos;s biggest advantage</h2>
              <p>
                PocketPal is a normal store app. You install it, it updates, and
                you do not think about certificates. PocketLLM Lite&apos;s APKs
                are production-signed since v1.0.60 and attached to GitHub releases.
                On Android 9 and newer they update in place over older builds,
                but they do not update themselves, and Android 7 and 8 need a
                backup and reinstall. The project documents the backup and
                reinstall steps on the <Link href="/download">download page</Link>.
              </p>
              <p>
                That difference matters more than any feature row. A store app
                is easier to trust for a non-technical user, and easier to keep
                patched.
              </p>

              <h2>Privacy is a design choice, not a badge</h2>
              <p>
                Both apps run models locally and both say chats stay on the
                device unless you turn on a network feature. The controls differ.
                PocketLLM Lite has Strict Offline, which blocks non-loopback
                app-managed requests before they are made, plus a session audit
                log. PocketPal describes per-feature network use: web search,
                remote servers, model and voice downloads, PalsHub, purchases,
                device-compatibility rules and an opt-in leaderboard.
              </p>
              <p>
                Neither app has published an independent security audit. Neither
                one is a device firewall. If your threat model includes a
                compromised phone, a hostile network or a determined forensic
                examiner, read the <Link href="/security">security page</Link>{' '}
                before either app.
              </p>

              <h2>Documents and reasoning are where this project spends its effort</h2>
              <p>
                PocketLLM Lite treats documents as a first-class workspace:
                import PDF, TXT, Markdown or CSV, choose keyword, semantic or
                hybrid retrieval, and show tappable source passages with the
                document and page. The chips show what the model was given, not
                proof that it used them. PocketPal&apos;s documented focus is
                chat, Pals, voices and tools; document Q&A may exist in the app,
                but it is not what its README promises.
              </p>
              <p>
                The same pattern applies to reasoning. PocketLLM Lite surfaces a
                headline for each step, a Steps sheet and a detailed activity
                rail for tool calls. That is useful when a local model is slow
                and you want to see that it is working, and when a tool call
                needs a confirmation.
              </p>

              <h2>What we did not test</h2>
              <p>
                We did not run PocketPal and PocketLLM Lite side by side on the
                same phone with the same model. We have no head-to-head
                tokens-per-second numbers, no blind answer-quality comparison
                and no thermal data for either app. The only speed numbers this
                project publishes are on the{' '}
                <Link href="/benchmarks">benchmarks page</Link>, and they cover
                one Pixel 10.
              </p>
            </Prose>

            <Verdict>
              <p>
                For most people who just want a private AI app from a store,
                PocketPal is the safer recommendation. PocketLLM Lite is for the
                person who wants to read the source, pin the model hash, search
                their own documents and watch the network boundary. If you are
                that person, the sideloaded GitHub APK, with no store listing, is the price of
                admission for now.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={POCKETPAL_FAQ}
            path="/compare/pocketllm-vs-pocketpal-ai"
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
                label: 'PocketLLM Lite known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Try the narrower tool."
        body="PocketLLM Lite is free and MIT licensed. Install it, verify the checksum, and decide whether the trade-offs fit."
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
    question: 'Are PocketLLM Lite and Pocket LLM the same app?',
    answer:
      'No. They are separate projects with similar names. Pocket LLM is dineshsoudagar/local-llms-on-android, an Android app built on LiteRT and ONNX Runtime. PocketLLM Lite is this project, built on Flutter and llama.cpp, with GGUF as its main format.',
  },
  {
    question: 'Which one supports more model formats?',
    answer:
      'Pocket LLM supports LiteRT, ONNX and — on its Google Play build — GGUF and Hugging Face imports. PocketLLM Lite supports GGUF through llama.cpp and still loads legacy Cactus bundles. Pocket LLM has the broader format list; PocketLLM Lite has a narrower, pinned GGUF path.',
  },
  {
    question: 'Is Pocket LLM free?',
    answer:
      'The app is free to install. Its Google Play build has a one-time Pro purchase of €2.99 that unlocks web search, image tools (create, enhance, upscale, remove) and an offline translator; free users get three tries of the pro tools. The GitHub APK does not include GGUF support or the Pro tools, according to its own comparison table. PocketLLM Lite has no paid tier.',
  },
  {
    question: 'Does Pocket LLM have a web UI?',
    answer:
      'Yes. Its LAN server includes a browser chat UI, a password, and an OpenAI-compatible API. PocketLLM Lite’s embedded server exposes an OpenAI-compatible API but no browser chat UI. Pocket LLM is ahead on that workflow.',
  },
];

export function PocketLlmComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'PocketLLM Lite vs Pocket LLM',
          description:
            'A factual comparison of two MIT Android local-AI apps: model formats, document tools, voice, LAN server, pricing and distribution.',
          path: '/compare/pocketllm-vs-pocket-llm',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="Two Android apps,"
        title=" two bets on local AI."
        lede="Pocket LLM bets on LiteRT and ONNX with a Play Store build and a Pro tier. PocketLLM Lite bets on GGUF, pinned models and an auditable workspace. Both are MIT licensed. The names are similar; the products are not."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs Pocket LLM', path: '/compare/pocketllm-vs-pocket-llm' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Both MIT licensed</span>
          <span className="pill">Both Android</span>
          <span className="pill">Different runtimes</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="The short answer" tone="neutral">
            <p>
              Pocket LLM is the easier install and the broader toolkit: Play
              Store distribution, LiteRT/ONNX, scanned-PDF OCR, audio
              transcription, a LAN web UI and an offline translator behind a
              one-time €2.99 Pro purchase. PocketLLM Lite is the narrower,
              auditable path: GGUF models with pinned hashes, document retrieval
              with source chips, reasoning steps, a strict network boundary and
              no paid tier. If you want the Play Store and more media tools,
              Pocket LLM is ahead. If you want to inspect the model path and the
              network boundary, keep reading.
            </p>
          </Callout>

          <CompareTable
            them="Pocket LLM"
            caption="Feature comparison between PocketLLM Lite and Pocket LLM, checked 30 November 2026."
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
                us: 'llama.cpp through llamadart; GGUF; legacy Cactus bundles',
                them: 'LiteRT and ONNX Runtime; GGUF and Hugging Face import on the Play build',
              },
              {
                label: 'Model catalog',
                us: '10 pinned starter GGUF models with size, SHA-256 and licence, plus Hugging Face search and .gguf import',
                them: 'Gemma 4, Qwen3, DeepSeek R1 and Qwen2.5 builds; custom .litertlm import in beta; GGUF import on Play',
              },
              {
                label: 'Documents',
                us: 'PDF, TXT, Markdown and CSV; keyword, semantic or hybrid retrieval; source-passage chips',
                them: 'Text, PDFs including scanned pages with OCR, images and audio; BM25 passage selection or chunk summaries; page, section and timestamp references',
              },
              {
                label: 'Voice',
                us: 'On-device Whisper dictation and voice conversation; system TTS',
                them: 'Offline multilingual Whisper dictation; audio-file transcription; native audio on compatible models',
              },
              {
                label: 'Images',
                us: 'SmolVLM 500M can read photos and screenshots on-device; OCR uses ML Kit Latin',
                them: 'OCR, camera input and native image input on compatible models; Pro adds image creation, enhancement, upscaling and removal',
              },
              {
                label: 'LAN server',
                us: 'OpenAI-compatible API at /v1; loopback by default; LAN mode with an in-app warning; no web UI',
                them: 'LAN server with a password, browser web UI and OpenAI-compatible API on port 8080 by default',
              },
              {
                label: 'Tools and agents',
                us: 'Calculator, notes, reminders, clipboard, links and web search, each shown before it runs',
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
                us: 'English, Spanish, Chinese, Japanese, Korean and Hindi',
                them: 'The README does not list UI languages; the Pro translator covers 27+ languages',
              },
              {
                label: 'Context',
                us: '4,096 tokens by default, 1,536-token reply budget, 2,048 fallback on tight RAM',
                them: '8K tokens is the recommended tested baseline; LiteRT context ceilings are higher but not guarantees',
              },
            ]}
          />

          <ChoiceCards
            them="Pocket LLM"
            themItems={[
              'You want to install from Google Play.',
              'You want LiteRT or ONNX models, or a broader mix of model formats.',
              'You need scanned-PDF OCR, audio-file transcription and image tools in one app.',
              'You want a browser chat UI served from the phone over your LAN.',
              'You want an offline translator and do not mind a one-time €2.99 Pro purchase.',
            ]}
            usItems={[
              'You want GGUF-first models with a pinned, verifiable starter catalog.',
              'You need document Q&A with visible source passages rather than only OCR text.',
              'You want a strict application-level network boundary and an audit log.',
              'You want encrypted .pllm backups.',
              'You want an app with no paid tier and a source tree you can audit end to end.',
            ]}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The details"
              title={
                <>
                  <span className="display-muted">The format bet</span> decides
                  the rest.
                </>
              }
            />
            <Prose>
              <h2>GGUF versus LiteRT and ONNX</h2>
              <p>
                Pocket LLM is built around LiteRT and ONNX Runtime, with Gemma 4,
                Qwen3, DeepSeek R1 and Qwen2.5 builds. That path can use
                hardware acceleration on supported devices and tends to produce
                smaller, faster model packages. GGUF support arrived later and,
                according to the project&apos;s own GitHub-versus-Play table, is
                only in the Play build.
              </p>
              <p>
                PocketLLM Lite is the opposite bet. GGUF through llama.cpp is
                the main path, and the app ships ten starter models with byte
                size, SHA-256 and licence pinned. The trade-off is real: GGUF
                files are larger and the project has only published CPU numbers
                on one phone. The benefit is a broad, portable model format and
                a download that can be checked against a fixed hash.
              </p>

              <h2>Pocket LLM is ahead on media</h2>
              <p>
                Scanned-PDF OCR, audio-file transcription, native image input
                and Pro image tools are genuinely useful, and PocketLLM Lite
                does not match them. This project&apos;s OCR is ML Kit Latin for
                images, and scanned-PDF OCR is explicitly not a verified path.
                If your work is mostly paper, audio or images, Pocket LLM is the
                better fit.
              </p>

              <h2>PocketLLM Lite is stricter about the boundary</h2>
              <p>
                Strict Offline blocks non-loopback app-managed requests before
                they leave, and the app keeps a session audit log. Pocket LLM
                describes itself as privacy-first with no telemetry, but its
                README does not document an equivalent switch that blocks
                network paths. If you need to demonstrate the boundary rather
                than trust a statement, PocketLLM Lite has more to show you.
              </p>

              <h2>The €2.99 question</h2>
              <p>
                Pocket LLM&apos;s Pro tier is a one-time purchase, not a
                subscription, and it funds an indie developer. That is a fair
                model. PocketLLM Lite has no paid tier, which is also a choice:
                the project has no revenue, no store listing and no store
                update channel yet. &ldquo;Free&rdquo; is not automatically better;
                it shifts the cost to maintenance and to you.
              </p>
            </Prose>

            <Verdict>
              <p>
                If you want a Play Store app with document OCR, audio, image
                tools and a LAN web UI, Pocket LLM is the more complete product
                today. If you want a GGUF-first workspace with pinned models,
                source-grounded document answers and an auditable network
                boundary, PocketLLM Lite is built for that. Choose the tool for
                the work, not for the name.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={POCKET_LLM_FAQ}
            path="/compare/pocketllm-vs-pocket-llm"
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
                label: 'PocketLLM Lite known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Decide with the limits visible."
        body="The FAQ lists the missing Play listing, the missing store listing, the unmeasured phones and the features that are not verified yet."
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
    question: 'Can PocketLLM Lite load MLC models?',
    answer:
      'No. MLC LLM uses model libraries compiled for a target device, not general GGUF files. PocketLLM Lite loads GGUF through llama.cpp and legacy Cactus bundles. A model prepared for one runtime is not a drop-in file for the other.',
  },
  {
    question: 'Is MLC LLM faster than PocketLLM Lite?',
    answer:
      'MLC LLM is built around GPU acceleration and can be faster on supported hardware, but there is no head-to-head benchmark between the two apps on the same phone and model. PocketLLM Lite has only published CPU numbers for five models on a Pixel 10. Anyone claiming a winner without that test is guessing.',
  },
  {
    question: 'Is MLC Chat an app I can just install?',
    answer:
      'MLC provides a demo Android APK built for a Galaxy S23 with Snapdragon 8 Gen 2, and the project documents building your own app from source. Its docs say the app cannot run in an emulator because it needs a real mobile GPU for meaningful acceleration. It is a reference app for the runtime, not a general-purpose chat workspace.',
  },
  {
    question: 'Which licence applies?',
    answer:
      'MLC LLM is Apache-2.0 licensed; PocketLLM Lite is MIT licensed. Model weights have their own licences in both cases. Apache-2.0 includes an express patent grant, which some companies prefer.',
  },
];

export function MlcComparison() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'PocketLLM Lite vs MLC LLM',
          description:
            'MLC LLM is a compiler and runtime for pre-converted models. PocketLLM Lite is an Android GGUF chat app. A comparison of purpose, install effort and trade-offs.',
          path: '/compare/pocketllm-vs-mlc-llm',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="A runtime"
        title=" is not an app."
        lede="MLC LLM is a compiler, runtime and SDK for running models on many devices. PocketLLM Lite is an Android chat workspace for GGUF files. Comparing them feature by feature misses the point, so this page compares the jobs they do."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs MLC LLM', path: '/compare/pocketllm-vs-mlc-llm' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">MLC: Apache-2.0</span>
          <span className="pill">PocketLLM Lite: MIT</span>
          <span className="pill">Different model formats</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="The short answer" tone="neutral">
            <p>
              If you are building or researching on-device inference and want a
              compiler, GPU-focused runtime and SDKs across Android, iOS, WebGPU
              and Python, MLC LLM is the right layer. If you want to install an
              Android app, download a GGUF file and chat with your documents,
              PocketLLM Lite is the shorter path. MLC Chat is a demo of the
              runtime, not a general GGUF client.
            </p>
          </Callout>

          <CompareTable
            them="MLC LLM"
            caption="Purpose and feature comparison between PocketLLM Lite and MLC LLM, checked 30 November 2026."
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

              <h2>PocketLLM Lite&apos;s advantage is the last mile</h2>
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
                MLC&apos;s demo targets a Snapdragon 8 Gen 2 device. PocketLLM
                Lite&apos;s only benchmark is CPU-only on a Pixel 10 Tensor G5.
                The hardware, runtime and models differ, so the numbers cannot
                be compared. If GPU throughput is your deciding factor, measure
                both on your own phone; do not trust a cross-project table.
              </p>
            </Prose>

            <Verdict>
              <p>
                Choose MLC if you are building the runtime layer or need
                GPU-accelerated research across platforms. Choose PocketLLM Lite
                if you want a finished Android workspace for GGUF models and
                documents. The projects could coexist: a future PocketLLM Lite
                backend could use a runtime like MLC, but today they are
                alternatives only for the question &ldquo;how should I run a
                model on this phone?&rdquo;
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={MLC_FAQ}
            path="/compare/pocketllm-vs-mlc-llm"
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
                label: 'PocketLLM Lite repository',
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
    question: 'Does PocketLLM Lite run Ollama on the phone?',
    answer:
      'No. PocketLLM Lite is the client. It can connect to an Ollama server on the same phone (for example a community Termux build), on your laptop or on a server you control, or it can run GGUF models directly on the phone through llama.cpp without Ollama at all.',
  },
  {
    question: 'Can I connect to Ollama on my computer over Wi-Fi?',
    answer:
      'Yes, if Ollama is listening on an address your phone can reach. Ollama binds to localhost by default, so a LAN setup usually requires setting OLLAMA_HOST=0.0.0.0:11434 and allowing the port through the computer’s firewall. Only do this on a trusted network: Ollama does not provide TLS or authentication by default, and PocketLLM Lite does not add encryption to the connection.',
  },
  {
    question: 'Is there an official Ollama app for Android?',
    answer:
      'Ollama’s official downloads target macOS, Windows, Linux and Docker. Android and Termux builds are community projects, not official targets. PocketLLM Lite does not bundle or certify an Ollama server for Android.',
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
          name: 'PocketLLM Lite vs Ollama',
          description:
            'Ollama is a desktop and server runtime. PocketLLM Lite is an Android client that can use Ollama over the network or run GGUF models on the phone itself.',
          path: '/compare/pocketllm-vs-ollama',
        })}
      />
      <PageHero
        kicker="Comparison"
        muted="A server and a client"
        title=" walk into a phone."
        lede="Ollama runs models on a computer. PocketLLM Lite runs them on your phone and can also use Ollama as a server. They are complementary, not interchangeable. Here is when to use which, including the network setup that makes it work."
        trail={[
          { name: 'Compare', path: '/compare' },
          { name: 'vs Ollama', path: '/compare/pocketllm-vs-ollama' },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Ollama: desktop + server</span>
          <span className="pill">PocketLLM Lite: Android client</span>
          <span className="pill">They work together</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="The short answer" tone="good">
            <p>
              If you have a laptop, desktop or homelab with the RAM to run a
              larger model, run Ollama there and point PocketLLM Lite at it.
              If you want AI that works with no server, no Wi-Fi and no
              computer, run a GGUF model on the phone instead. PocketLLM Lite
              supports both; Ollama is the server half.
            </p>
          </Callout>

          <CompareTable
            them="Ollama"
            caption="Role comparison between PocketLLM Lite and Ollama, checked 30 November 2026."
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
                us: 'GGUF through llama.cpp',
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
                us: 'Yes: /v1/models, /v1/chat/completions with SSE, /v1/embeddings',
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
              <h2>1. Ollama on a computer, PocketLLM Lite on the phone</h2>
              <p>
                This is the useful pairing. Install Ollama on the computer, pull
                a model, and make the server reachable on your local network.
                Ollama binds to localhost by default, so you normally need to
                set <code>OLLAMA_HOST=0.0.0.0:11434</code> and allow port 11434
                through the firewall. Then add the endpoint in PocketLLM Lite:
                <code>http://&lt;computer-ip&gt;:11434</code>. The app appends
                the Ollama paths it needs.
              </p>
              <p>
                Security: only do this on a network you trust. Ollama does not
                provide TLS or authentication by default. PocketLLM Lite sends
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
                <code>127.0.0.1:11434</code>, PocketLLM Lite can use it like any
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
                over the internet. PocketLLM Lite can use Strict Offline to block
                non-loopback requests, but that also blocks the LAN server; the
                boundary and the server are alternatives, not a package.
              </p>
            </Prose>

            <Verdict>
              <p>
                Use Ollama when you want a server and have the hardware. Use
                PocketLLM Lite on the phone when you want the model with you.
                Use both when you want a small model offline and a larger one at
                home, and accept that the second setup sends your prompts to the
                machine you configured.
              </p>
            </Verdict>
          </div>

          <ComparisonFaq
            items={OLLAMA_FAQ}
            path="/compare/pocketllm-vs-ollama"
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
                label: 'PocketLLM Lite known limitations',
                href: `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Keep a model on the phone."
        body="PocketLLM Lite runs GGUF models with no server, and connects to Ollama when you have one."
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
    question: 'Are these apps free?',
    answer:
      'PocketPal AI and Pocket LLM are free to install; PocketPal has an optional one-time Plus purchase in store builds for hands-free voice and the local API server, and Pocket LLM has a €2.99 one-time Pro purchase on Google Play for web search, image tools and the offline translator. MLC LLM and Ollama are free and open source. PocketLLM Lite is free with no paid tier. Model files may have their own licences.',
  },
  {
    question: 'Which app is the fastest?',
    answer:
      'There is no fair cross-app answer. Speed depends on the phone, the model, the quantisation, the context and the backend. PocketLLM Lite has published CPU numbers for one phone (Pixel 10). PocketPal, Pocket LLM and MLC document GPU or NPU paths on supported devices but we have not benchmarked them against PocketLLM Lite. Measure on your own phone.',
  },
  {
    question: 'Which app is the most private?',
    answer:
      'All four apps run models locally and describe local-first network behaviour. The controls differ: PocketLLM Lite has Strict Offline and a session audit log; the others document per-feature network use. None of the apps has published an independent security audit, and none is a device firewall. The most private option is the one whose network features you understand and actually turn off.',
  },
  {
    question: 'Did you test all of these apps?',
    answer:
      'No. This roundup is a documentation review, not a hands-on lab test. We checked each project’s own repository, site or store listing on 30 November 2026. We did not run a blind answer-quality test, a thermal test or a head-to-head benchmark.',
  },
];

const ROUNDUP_TABLE = [
  {
    name: 'PocketPal AI',
    platforms: 'iOS, iPadOS, Android',
    distribution: 'App Store, Google Play',
    runtime: 'llama.cpp, whisper.cpp, ONNX',
    documents: 'Not a documented core feature',
    voice: 'Whisper + neural TTS',
    price: 'Free; Plus one-time',
    best: 'Store app, voices, iOS',
  },
  {
    name: 'Pocket LLM',
    platforms: 'Android',
    distribution: 'Google Play, GitHub APK',
    runtime: 'LiteRT, ONNX, GGUF on Play',
    documents: 'PDF/OCR, images, audio',
    voice: 'Whisper, audio files',
    price: 'Free; Pro €2.99 once',
    best: 'Play + media tools + LAN UI',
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
    name: 'PocketLLM Lite',
    platforms: 'Android',
    distribution: 'GitHub APK, production-signed (since v1.0.60)',
    runtime: 'llama.cpp / GGUF',
    documents: 'PDF/TXT/MD/CSV + sources',
    voice: 'Whisper + system TTS',
    price: 'Free, MIT, no paid tier',
    best: 'Auditable offline workspace',
  },
  {
    name: 'Ollama',
    platforms: 'macOS, Windows, Linux, Docker',
    distribution: 'Official installers',
    runtime: 'Ollama / GGUF',
    documents: 'Not built in',
    voice: 'Not built in',
    price: 'Free, MIT',
    best: 'Desktop/server model host',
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
            'A documentation-based roundup of PocketPal AI, Pocket LLM, MLC Chat, PocketLLM Lite and Ollama, with the trade-offs and the cases where each is the wrong choice.',
          path: '/compare/best-offline-ai-apps-android-2026',
          type: 'TechArticle',
        })}
      />
      <PageHero
        kicker="Roundup"
        muted="Four honest picks,"
        title=" one biased author."
        lede="This is not a paid list. There are no affiliate links and no sponsored placements. We build one of these apps, so read the bias warning, then read the sources. The right choice depends on your phone, your models and your threat model."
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
          <span className="pill">Checked {CONTENT_UPDATED}</span>
          <span className="pill">No head-to-head benchmark</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="Bias warning" tone="warn">
            <p>
              PocketLLM Lite is this project. We have tried to state where the
              other apps are better, because a roundup that hides that is
              useless. We have not tested every app on the same phone, and we do
              not have a lab. Treat this as a map, not a verdict.
            </p>
          </Callout>

          <div className="section" style={{ paddingBottom: 0 }}>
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
                <h2>PocketPal AI — the store app</h2>
                <p className="muted-note">
                  Best for most people who want a polished local assistant.
                </p>
                <p>
                  MIT licensed, on iOS and Android, with GGUF chat, on-device
                  Whisper and neural voices, Pals, tools, GPU/NPU paths and 16
                  languages. Store builds offer an optional one-time Plus
                  purchase for hands-free voice and the local API server; the
                  source and GitHub APK include Plus.
                </p>
                <p className="muted-note">
                  Caveat: iOS and Android only for the app, and the store
                  purchase is the simplest way to get voice and the API server.
                </p>
              </div>
              <div className="compare-card">
                <h2>Pocket LLM — the Play Store toolkit</h2>
                <p className="muted-note">
                  Best for Play Store installs plus OCR, audio and a LAN web UI.
                </p>
                <p>
                  MIT licensed, Play v1.7.6, built on LiteRT and ONNX with GGUF
                  import on Play. Scanned-PDF OCR, audio-file transcription,
                  native image input, a password-protected LAN server with a
                  browser UI and an OpenAI-compatible API. Pro is €2.99 once for
                  web search, image tools and an offline translator.
                </p>
                <p className="muted-note">
                  Caveat: the GitHub APK does not include GGUF support or the Pro
                  tools, according to the project&apos;s own table.
                </p>
              </div>
              <div className="compare-card">
                <h2>MLC Chat — the runtime demo</h2>
                <p className="muted-note">
                  Best for GPU research and people building their own app.
                </p>
                <p>
                  Apache-2.0 compiler and runtime with Android, iOS, WebGPU and
                  REST paths. The Android demo APK targets a Galaxy S23 with
                  Snapdragon 8 Gen 2, and the docs say a physical phone is
                  required for meaningful GPU speed. Models are compiled for the
                  target, not general GGUF.
                </p>
                <p className="muted-note">
                  Caveat: this is not an install-and-chat app for a non-technical
                  user.
                </p>
              </div>
              <div className="compare-card">
                <h2>PocketLLM Lite — the auditable workspace</h2>
                <p className="muted-note">
                  Best for an Android workspace with documents and a visible
                  network boundary.
                </p>
                <p>
                  MIT licensed, GGUF through llama.cpp, ten pinned starter
                  models, document retrieval with source chips, reasoning steps,
                  personas, skills, confirmed tools, on-device Whisper, an
                  embedded OpenAI-compatible server and encrypted .pllm backups.
                  Strict Offline blocks non-loopback app requests and keeps an
                  audit log.
                </p>
                <p className="muted-note">
                  Caveat: no Play listing, Android only, one
                  phone benchmarked, no neural TTS and no image generation.
                </p>
              </div>
              <div className="compare-card">
                <h2>Ollama — the server</h2>
                <p className="muted-note">
                  Best when the model should live on a computer, not a phone.
                </p>
                <p>
                  MIT licensed, official installers for macOS, Windows, Linux
                  and Docker, a model library, an OpenAI-compatible API and an
                  active ecosystem. It is not an Android app; Android servers are
                  community projects. PocketLLM Lite can use it as an endpoint.
                </p>
                <p className="muted-note">
                  Caveat: you are running a service. Bind it to a trusted
                  network, and remember that prompts leave the phone.
                </p>
              </div>
              <div className="compare-card">
                <h2>What about the rest?</h2>
                <p className="muted-note">
                  The category is bigger than five names.
                </p>
                <p>
                  Other local-AI apps exist, and new ones appear often. We only
                  include projects whose documentation we could check and whose
                  behaviour we could describe without guessing. A missing app is
                  not a judgment; it is a limit on what we can support with
                  sources.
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
              <h2>&ldquo;I want the safest install from a store&rdquo;</h2>
              <p>
                PocketPal AI, or Pocket LLM if you are on Android and want its
                media tools. Both are on Google Play; PocketPal is also on the
                App Store. Store distribution gives you a normal update path. It
                does not give you an audit, so read the privacy notes.
              </p>

              <h2>&ldquo;I want GGUF plus OCR and a browser UI&rdquo;</h2>
              <p>
                Pocket LLM. Its Play build imports GGUF and Hugging Face models,
                reads scanned PDFs, transcribes audio and serves a browser chat
                UI over your LAN. PocketLLM Lite is stronger on document
                retrieval with citations, but weaker on OCR and media formats.
              </p>

              <h2>&ldquo;I want to pin model hashes and read the source&rdquo;</h2>
              <p>
                PocketLLM Lite. The starter catalog pins size, SHA-256 and
                licence; a mismatched download is rejected. The source is MIT
                licensed, the safety claims are documented, and the signing history
                is written down instead of hidden.
              </p>

              <h2>&ldquo;I want maximum GPU speed on a flagship&rdquo;</h2>
              <p>
                MLC LLM if you can compile and target your device; PocketPal if
                you want a store app with GPU/NPU paths. PocketLLM Lite&apos;s
                published benchmark is CPU-only on a Pixel 10, so it is not the
                pick for this goal today.
              </p>

              <h2>&ldquo;I have a gaming PC&rdquo;</h2>
              <p>
                Run Ollama there and use any compatible client, including
                PocketLLM Lite. You get larger models and faster generation, at
                the cost of a network dependency and a server to secure.
              </p>

              <h2>Where PocketLLM Lite is the wrong answer</h2>
              <p>
                If you use an iPhone, need a Play Store install, want neural
                voices, expect GPU/NPU acceleration, need scanned-PDF OCR or
                image generation, or cannot accept a sideloaded GitHub APK, another
                app on this list is a better fit. Saying so is cheaper than
                pretending one app wins every column.
              </p>
            </Prose>

            <Verdict>
              <p>
                The best offline AI app is the one whose trade-offs you can live
                with. For most people, that is PocketPal. For a Play Store app
                with media tools, Pocket LLM. For a runtime, MLC. For a server,
                Ollama. For an auditable Android workspace with document
                citations, PocketLLM Lite. Those are different jobs, and the
                category is better for having all of them.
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
                label: 'PocketLLM Lite repository',
                href: GITHUB_REPO,
              },
              {
                label: 'PocketLLM Lite licence',
                href: LICENSE_URL,
              },
              {
                label: 'PocketLLM Lite known limitations',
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
        title="Pick the tool, then read the limits."
        body="If PocketLLM Lite is the fit, the APK is free. The download page explains how to verify the signing certificate before you install."
        version={version}
      />
    </>
  );
}
