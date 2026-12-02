import Link from 'next/link';
import type { ReactNode } from 'react';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  KNOWN_LIMITATIONS_URL,
  LICENSE_URL,
  SECURITY_URL,
  SUPPORT_EMAIL,
} from '../config';
import {
  Callout,
  CtaBand,
  DownloadButton,
  FaqList,
  KeyValueTable,
  PageHero,
  Prose,
  RelatedGrid,
  SectionHead,
} from '../page-parts';
import { JsonLd, faqPage, webPageSchema } from '../structured-data';
import { getLatestVersion } from '../releases-server';

/* ================================================================== */
/* Benchmarks                                                         */
/* ================================================================== */

type BenchmarkRow = {
  model: string;
  size: string;
  load: string;
  median: number;
  worst: number;
  best: number;
  ttft: string;
  note?: string;
};

const BENCHMARKS: BenchmarkRow[] = [
  {
    model: 'SmolLM2 360M Instruct',
    size: '0.26 GB',
    load: '1.9 s',
    median: 27.6,
    worst: 26.8,
    best: 30.8,
    ttft: '103 ms',
    note: 'The quickest way to see the app work.',
  },
  {
    model: 'Qwen3 0.6B',
    size: '0.38 GB',
    load: '1.5 s',
    median: 18.8,
    worst: 1.8,
    best: 24.7,
    ttft: '712 ms',
    note: 'One unexplained stall dragged the worst round down.',
  },
  {
    model: 'Gemma 3 1B',
    size: '0.77 GB',
    load: '2.3 s',
    median: 18.3,
    worst: 9.5,
    best: 18.9,
    ttft: '176 ms',
    note: 'One unexplained slow round, with no thermal warning.',
  },
  {
    model: 'Llama 3.2 1B Instruct',
    size: '0.77 GB',
    load: '2.3 s',
    median: 19.4,
    worst: 19.1,
    best: 19.7,
    ttft: '148 ms',
    note: 'The most consistent model in this run.',
  },
  {
    model: 'Qwen3 1.7B',
    size: '1.03 GB',
    load: '2.8 s',
    median: 14.9,
    worst: 14.7,
    best: 15.3,
    ttft: '774 ms',
    note: 'A reasoning model: thinking tokens count toward the reply.',
  },
];

const BENCHMARK_FAQ = [
  {
    question: 'How fast is a local language model on an Android phone?',
    answer:
      'On the one phone this project has measured, a Pixel 10 with a Tensor G5 and 12 GB of RAM, five small GGUF models generated between 14.9 and 27.6 tokens per second at the median. The benchmark used llama.cpp on the CPU, a 2,048-token context and replies of up to 160 tokens. Other phones have not been measured.',
  },
  {
    question: 'Why did one reply run far slower than the rest?',
    answer:
      'Two replies in the run were unexplained outliers: Qwen3 0.6B fell to 1.8 tokens per second in round 3, and Gemma 3 1B fell to 9.5 in round 4. The battery stayed below 30 °C and Android reported no thermal status. The project treats a single round far below the median as an unexplained stall until it can be reproduced.',
  },
  {
    question: 'Does the benchmark include document search, tools or a larger context?',
    answer:
      'No. It measures plain text generation with a 2,048-token context, four back-to-back replies of up to 160 tokens, and no RAG, tools or long history. Retrieval, tool calls and a 4,096-token context add work, so a real chat can be slower.',
  },
  {
    question: 'Can I measure my own phone?',
    answer:
      'Yes. The app has an inference benchmark under Settings › System, Benchmark & Updates › Inference Benchmark. The repository also contains integration_test/llama_bench_test.dart and tool/bench_report.py. Open an issue with your device, model and numbers if you want them added to the public record.',
  },
] as const;

export function BenchmarksPage() {
  const version = getLatestVersion();
  const max = Math.max(...BENCHMARKS.map((row) => row.best));
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple benchmarks: tokens per second on a Pixel 10',
          description:
            'Measured llama.cpp generation speed for five GGUF models on a Pixel 10, with method, outliers and what the numbers do not cover.',
          path: '/benchmarks',
          type: 'TechArticle',
        })}
      />
      <JsonLd
        data={faqPage(
          BENCHMARK_FAQ.map((item) => ({
            question: item.question,
            answer: item.answer,
          }))
        )}
      />
      <PageHero
        kicker="Benchmarks"
        muted="One phone. Five models."
        title="Measured, not guessed."
        lede="These are the only speed numbers this project has. They come from a Pixel 10 running llama.cpp on the CPU, and the caveats are part of the result."
        trail={[{ name: 'Benchmarks', path: '/benchmarks' }]}
      >
        <div className="pill-row">
          <span className="pill">Pixel 10 · Tensor G5</span>
          <span className="pill">12 GB RAM</span>
          <span className="pill">Android 17</span>
          <span className="pill">CPU only</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <div className="table-wrap bench-table">
            <table className="data-table">
              <caption className="visually-hidden">
                Median, worst and best generation speed in tokens per second for
                five models measured on a Pixel 10 on 26 November 2026.
              </caption>
              <thead>
                <tr>
                  <th scope="col">Model</th>
                  <th scope="col">Download</th>
                  <th scope="col">Load</th>
                  <th scope="col">Median tok/s</th>
                  <th scope="col">Worst</th>
                  <th scope="col">Best</th>
                  <th scope="col">TTFT</th>
                </tr>
              </thead>
              <tbody>
                {BENCHMARKS.map((row) => (
                  <tr key={row.model}>
                    <th scope="row">{row.model}</th>
                    <td className="muted">{row.size}</td>
                    <td className="num">{row.load}</td>
                    <td className="bar-cell">
                      <span className="bench-bar">
                        <i
                          style={{
                            width: `${Math.round((row.median / max) * 100)}%`,
                          }}
                        />
                        <span>{row.median.toFixed(1)}</span>
                      </span>
                    </td>
                    <td className="num">{row.worst.toFixed(1)}</td>
                    <td className="num">{row.best.toFixed(1)}</td>
                    <td className="num">{row.ttft}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="muted-note" style={{ marginTop: 14 }}>
            Measured 26 November 2026 with{' '}
            <code>integration_test/llama_bench_test.dart</code>, four
            back-to-back replies of up to 160 tokens, context 2,048, Q4_K_M, CPU
            only. TTFT is the median after the model is warm. The full table,
            including battery temperature, is in{' '}
            <a
              href={`${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`}
              target="_blank"
              rel="noopener noreferrer"
            >
              docs/DEVICE_COMPATIBILITY.md
            </a>
            .
          </p>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Method"
              title={
                <>
                  <span className="display-muted">What was measured,</span> and
                  what was not.
                </>
              }
              body="A benchmark without its method is a slogan. This is the whole setup."
            />
            <KeyValueTable
              headers={['Question', 'Answer']}
              rows={[
                {
                  label: 'Device',
                  value:
                    'Pixel 10 (Tensor G5, 12 GB), Android 17. This is the only physical phone measured.',
                },
                {
                  label: 'Runtime',
                  value:
                    'llama.cpp through llamadart 0.21.0, CPU. GPU backends were off. The Android Vulkan backend is experimental and off by default in the app.',
                },
                {
                  label: 'Workload',
                  value:
                    'Four back-to-back replies of up to 160 tokens each, with a 2,048-token context. Generation speed is reported; prefill and long-prompt performance are not.',
                },
                {
                  label: 'Median vs worst',
                  value:
                    'The median is the typical reply. The worst is the slowest of the four; a low number means the phone slowed down or Android paused the app.',
                },
                {
                  label: 'Battery and heat',
                  value:
                    'Battery temperature was read before and after. The runs stayed under 30 °C. Long-session heat, battery drain and charging behaviour were not measured.',
                },
                {
                  label: 'Current app context',
                  value:
                    'The app defaults to a 4,096-token context and replies up to 1,536 tokens, with an automatic 2,048-token fallback on tight RAM. The benchmark used 2,048, so do not treat these numbers as a direct prediction for every current chat.',
                },
                {
                  label: 'Not measured',
                  value:
                    'Any other phone, the emulator (about 12 tok/s on a desktop CPU), GPU or NPU paths, Llama 3.2 3B, Qwen3 4B, Phi-4 mini, Gemma 3 4B, RAG, tools, voice, and battery life over time.',
                },
              ]}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Read the numbers carefully"
              title={
                <>
                  <span className="display-muted">Fast enough</span> is a
                  question about your patience.
                </>
              }
            />
            <Prose>
              <p>
                A small model at 15–28 tokens per second produces text about as
                fast as many people read, and faster than most people type. That
                is enough for a question-and-answer chat, a summary or a draft.
                It is not a claim that a 4B model will feel the same on a
                mid-range phone: those models have no published numbers here.
              </p>
              <p>
                Two rounds were far slower than the rest and the project could
                not explain them. The honest reading is that a phone can stall
                for reasons the benchmark cannot see, including Android pausing
                a backgrounded app. The app&apos;s keep-alive notification and
                thermal guard exist for that reason, though both are engineering
                features with limited physical-device verification.
              </p>
              <Callout title="A benchmark is not a buying guide" tone="warn">
                <p>
                  Model quality, memory pressure, prompt length, quantization
                  and thermal state change the experience more than a single
                  tokens-per-second figure. Try the smallest model that answers
                  your question well, then move up only if your phone has room.
                </p>
              </Callout>
            </Prose>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Questions"
              title={
                <>
                  <span className="display-muted">The benchmark,</span> in plain
                  language.
                </>
              }
            />
            <FaqList
              items={BENCHMARK_FAQ.map((item) => ({
                question: item.question,
                answer: <p>{item.answer}</p>,
              }))}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">The rest of</span> the evidence.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Docs',
                  title: 'Run it on your phone',
                  body: 'Install, verify, pick a model and prove it works in airplane mode.',
                  href: '/docs/quickstart',
                },
                {
                  label: 'Security',
                  title: 'The network boundary',
                  body: 'What stays local, what can leave, and what Strict Offline does not cover.',
                  href: '/security',
                },
                {
                  label: 'Changelog',
                  title: 'What changed, release by release',
                  body: 'Every published version and its notes, straight from GitHub.',
                  href: '/changelog',
                },
              ]}
            />
          </div>
        </div>
      </section>
      <CtaBand
        title="Measure your own phone."
        body="The APK is free. The in-app benchmark gives you tokens per second and time to first token for the model you actually load."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* FAQ                                                                */
/* ================================================================== */

type FaqItem = {
  question: string;
  answer: string;
  more?: ReactNode;
};

const FAQ_ITEMS: FaqItem[] = [
  {
    question: 'Is Blorple the same app as PocketLLM Lite?',
    answer:
      'Yes. Same developer, same MIT-licensed code, same GitHub releases and the same Android package, so it updates in place. It was renamed on 2026-12-02 because "PocketLLM" kept colliding with other apps of similar names. Old links to the previous site and repository land here.',
  },
  {
    question: 'Is Blorple really offline?',
    answer:
      'Yes for on-device models. After you install the APK and download a GGUF model, chat runs on the phone through llama.cpp with no network. Optional features such as Hugging Face search, model downloads, web search, GitHub skill imports and update checks need a connection, and each one is a visible action. Strict Offline blocks non-loopback app requests before they leave.',
  },
  {
    question: 'Do I need an account or a subscription?',
    answer:
      'No. There is no Blorple account, no sign-up and no paid tier in the app. The source is MIT licensed. You can build it yourself or use the APKs published on GitHub.',
  },
  {
    question: 'Which Android versions and phones are supported?',
    answer:
      'Android 7.0 (API 24) or newer. For on-device models, use the arm64-v8a build on a modern 64-bit phone. The x86_64 build includes llama.cpp for emulators and x86 devices. The armeabi-v7a build has no native model runtime and only works with remote servers, documents and OCR.',
  },
  {
    question: 'How much RAM do I need?',
    answer:
      'The starter catalog describes SmolLM2 360M as suitable for phones with about 2 GB of RAM, Gemma 3 1B and Llama 3.2 1B for 4 GB or more, Qwen3 1.7B for 6 GB, and the 3B–4B models for 8 GB or more. Those are app guidance notes, not measured guarantees. The app can fall back to a 2,048-token context on tight RAM and unload a model under memory pressure.',
  },
  {
    question: 'Which model should I start with?',
    answer:
      'SmolLM2 360M (about 0.26 GB) is the quickest way to see the app work. Qwen3 0.6B (about 0.38 GB) is small, multilingual and was measured at 18.8 tokens per second median on a Pixel 10. Gemma 3 1B or Llama 3.2 1B (about 0.77 GB) are better writers if your phone has 4 GB or more. Only five models have published speed numbers.',
  },
  {
    question: 'Can I import my own GGUF model?',
    answer:
      'Yes. The model setup sheet includes an Import Local .gguf File option, and the Model Store searches Hugging Face GGUF repositories. You can also use legacy Cactus bundles. Model quality, template compatibility and memory fit depend on the exact file and quantization.',
  },
  {
    question: 'Why is the APK 160 MB?',
    answer:
      'The arm64-v8a APK includes the llama.cpp and legacy Cactus native runtimes, so it is about 160.6 MB. The x86_64 build is about 152.1 MB. The armeabi-v7a build is about 54.2 MB because it has no native model runtime. Models are separate downloads and are not bundled in the APK.',
  },
  {
    question: 'Is it on Google Play or F-Droid?',
    answer:
      'Not yet. There is no Play Store listing. Since v1.0.60 the APKs attached to GitHub releases are signed with a Blorple production key; releases up to v1.0.58 were debug-signed. F-Droid is also blocked for now because the build downloads llama.cpp native archives at build time and is not reproducible. The repository documents both constraints.',
  },
  {
    question: 'Will a new APK update my existing install?',
    answer:
      'Yes, from v1.0.60 on Android 9 and newer. v1.0.60 is signed with a production key and carries an APK Signature Scheme v3 rotation lineage from the old debug certificate, so it installs as a normal update over older builds and keeps your data. Android 7 and 8 cannot read the lineage. On those versions, export an encrypted .pllm backup (Settings > Chats & Local Data), uninstall the old app, install v1.0.60 and restore. Models and caches are deleted on uninstall and must be downloaded again.',
  },
  {
    question: 'Does it work on iPhone?',
    answer:
      'No. Blorple is an Android app. There is no iOS build and no web chat. The website is documentation and downloads only.',
  },
  {
    question: 'Can I use Ollama or another server?',
    answer:
      'Yes. You can add a local or LAN Ollama host, LM Studio, vLLM or any OpenAI-compatible /v1 endpoint. Same-device Ollama normally uses http://127.0.0.1:11434. Only use a LAN endpoint on a network you trust: the connection and the server’s own authentication are your responsibility.',
  },
  {
    question: 'Does it run Ollama on the phone itself?',
    answer:
      'Blorple is the client, not the Ollama server. It can run GGUF models directly on the phone without Ollama. Ollama officially documents macOS, Windows and Linux; Android/Termux builds are community projects and are not certified by this project.',
  },
  {
    question: 'Does it search the web?',
    answer:
      'Only when you turn on web search in a chat and approve each search. It works with no key through DuckDuckGo, Wikipedia and arXiv, or through a provider you set up in Settings › Connectors (Tavily, Brave, Exa, Firecrawl, Jina, TinyFish, Serper, SerpApi, Perplexity, You.com, Parallel, Bright Data, your own SearXNG server or an MCP server). The confirmation names the host first contacted. Every request goes through the same policy gateway and is blocked by Strict Offline. Search results are third-party content and may be wrong.',
  },
  {
    question: 'Does it collect analytics, ads or crash reports?',
    answer:
      'No. The app contains no advertising SDK, behavioural analytics or remote crash reporter. Regression tests fail the build if ad, telemetry or unapproved network paths appear. Optional providers and services you configure have their own privacy terms.',
  },
  {
    question: 'What leaves the device?',
    answer:
      'On-device chat does not leave the device. Network features you invoke can send data to the destination you chose: Hugging Face for model search and downloads, GitHub for update checks and skills, the search provider named in each web search confirmation, and any remote model provider you configure. Text-to-speech uses your phone’s installed speech engine, which may have its own network behaviour. A browser or email app you hand content to is outside Blorple’s transport.',
  },
  {
    question: 'Can I run the app as an OpenAI-compatible server?',
    answer:
      'Yes. The embedded server supports authenticated /v1/models, /v1/chat/completions with SSE, and /v1/embeddings. It binds to loopback by default. LAN mode is available with a warning: the server does not yet provide TLS, trusted-host checks or configurable CORS allowlists, so use a trusted network and a firewall.',
  },
  {
    question: 'Does document search cite its sources?',
    answer:
      'The Knowledge Base reads PDF, TXT, Markdown and CSV files and supports keyword, semantic and hybrid retrieval. Answers can show tappable source-passage chips with the document and page. The chips show the passages given to the model; they are not proof that the model used them. Check important quotes against the source.',
  },
  {
    question: 'Can it read scanned PDFs and images?',
    answer:
      'Android OCR uses the bundled ML Kit Latin recognizer for images. Text PDFs are supported; encrypted, malformed or image-only PDFs return errors, and scanned-PDF OCR is not a verified path. Image attachments are enabled only when the selected model or provider explicitly confirms vision input. The SmolVLM 500M starter model can read images on-device.',
  },
  {
    question: 'Is voice really on-device?',
    answer:
      'Dictation and voice conversation use a SHA-256-verified Whisper bundle that runs on the phone after you install it. Text-to-speech uses your phone’s installed speech engine. Whisper quality, barge-in and Bluetooth behaviour have limited physical-phone verification, so try a short recording before relying on them.',
  },
  {
    question: 'What is the context window?',
    answer:
      'On-device llama.cpp uses a 4,096-token context by default, with replies up to 1,536 tokens, thinking included for reasoning models. The app can fall back to 2,048 tokens on tight RAM. Legacy Cactus bundles use 2,048. If a reasoning model runs out of reply budget while still thinking, the app says so under the reply.',
  },
  {
    question: 'How do I back up my data?',
    answer:
      'Create a .pllm export with a password. It uses AES-256-GCM with a PBKDF2-derived key, and a restore is validated before it changes live data. An OS or process kill during low-level file replacement cannot provide a database-wide ACID guarantee, so keep an export you trust. Models and caches are not part of the backup.',
  },
  {
    question: 'What is the difference between GGUF models and Cactus bundles?',
    answer:
      'Blorple runs standard .gguf weights as its primary on-device format through llama.cpp (llamadart), including 10 pinned starter models, Hugging Face GGUF search, and local .gguf file imports. Legacy Cactus bundles (config.txt + .weights) still load through the Cactus runtime for older installs and Whisper bundles, even though Cactus Flutter 1.3 was archived upstream in July 2026.',
  },
  {
    question: 'What languages does Blorple support?',
    answer:
      'The in-app language picker supports System default, English, Spanish, Hindi, Japanese, Korean, and Chinese across core chat, history, model setup, and onboarding (212 keys per locale). Remaining settings screens stay in English, and non-English translations are marked as unreviewed in the picker.',
  },
  {
    question: 'Is the app audited?',
    answer:
      'No independent security audit has been published. The project documents its network policy, secure storage, encrypted backups and known limitations, and it welcomes private vulnerability reports. Do not treat the app as a hardened system for high-risk work without your own review.',
  },
  {
    question: 'What is the licence?',
    answer:
      'The app source is MIT licensed. Model files, fonts, skills and third-party services keep their own licences and terms. The MIT licence does not grant rights to the Blorple name or logo as trademarks.',
  },
  {
    question: 'How can I help?',
    answer:
      'Use the app, report reproducible bugs, run the benchmark on your phone, improve translations, or send a pull request. The contributor guide and code of conduct are in the repository. Security issues should go to the private address in SECURITY.md, not a public issue.',
  },
];

export function FaqPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple FAQ',
          description:
            'Straight answers about offline operation, supported phones, models, signing, updates, privacy, voice, documents and the local API server.',
          path: '/faq',
        })}
      />
      <JsonLd
        data={faqPage(
          FAQ_ITEMS.map((item) => ({
            question: item.question,
            answer: item.answer,
          }))
        )}
      />
      <PageHero
        kicker="FAQ"
        muted="The questions"
        title=" people actually ask."
        lede="Short answers, including the ones that are not flattering: the missing Play listing, unmeasured phones and features that are not verified yet."
        trail={[{ name: 'FAQ', path: '/faq' }]}
      />
      <section className="section-tight">
        <div className="shell narrow">
          <FaqList
            items={FAQ_ITEMS.map((item) => ({
              question: item.question,
              answer: (
                <>
                  <p>{item.answer}</p>
                  {item.more}
                </>
              ),
            }))}
          />
          <p className="muted-note" style={{ marginTop: 28 }}>
            Something missing? Open an issue on{' '}
            <a
              href={`${GITHUB_REPO}/issues`}
              target="_blank"
              rel="noopener noreferrer"
            >
              GitHub ↗
            </a>{' '}
            or read the{' '}
            <a href={KNOWN_LIMITATIONS_URL} target="_blank" rel="noopener noreferrer">
              known limitations ↗
            </a>
            . Last reviewed {CONTENT_UPDATED}.
          </p>
        </div>
      </section>
      <CtaBand
        title="Try it before you trust it."
        body="Install the APK, verify the checksum, and test the offline claim in airplane mode."
        version={getLatestVersion()}
      />
    </>
  );
}

/* ================================================================== */
/* Security                                                           */
/* ================================================================== */

export function SecurityPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple security and privacy model',
          description:
            'What Blorple stores, what the network boundary blocks, how model downloads and backups are verified, and which security claims it does not make.',
          path: '/security',
          type: 'AboutPage',
        })}
      />
      <PageHero
        kicker="Security"
        muted="A boundary"
        title=" you can inspect."
        lede="Blorple is local-first, not magic. This page explains what stays on the phone, what can leave it, how downloads and backups are checked, and where the guarantees stop."
        trail={[{ name: 'Security', path: '/security' }]}
      >
        <div className="pill-row">
          <span className="pill">No analytics SDKs</span>
          <span className="pill">AES-256-GCM backups</span>
          <span className="pill">Loopback by default</span>
          <span className="pill">MIT licensed</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Prose>
            <Callout title="The shortest version" tone="good">
              On-device chat stays on the device. Optional network features are
              explicit actions, not background telemetry. Strict Offline blocks
              non-loopback app-managed requests before they are made. The app is
              not a device firewall, has not had an independent audit, and does
              not protect data on a compromised or unlocked phone.
            </Callout>

            <h2>1. Where your data lives</h2>
            <p>
              Chats, settings, imported documents, indexes, memories, notes,
              personas, skills and local diagnostic logs are stored in the
              Android application sandbox. Provider API keys and the embedded
              server&apos;s key use the platform&apos;s secure storage. There is
              no Blorple account and no developer-hosted copy of your chats.
            </p>
            <p>
              The app can display device RAM, storage, ABI, CPU cores, battery
              and thermal information locally. It does not automatically upload
              those measurements. The on-device benchmark writes its results
              locally; sharing them is your choice.
            </p>

            <h2>2. The network boundary</h2>
            <p>
              Every app-managed connection goes through one policy gateway, and
              the app keeps a live session audit log. <strong>Strict Offline</strong>{' '}
              blocks non-loopback application-owned HTTP/Dio requests and
              policy-aware link handoffs before Blorple makes them.
            </p>
            <p>Loopback stays available deliberately, so a local Ollama server works.</p>
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">Action</th>
                    <th scope="col">Needs the network?</th>
                    <th scope="col">Who receives data</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">On-device chat</th>
                    <td className="no">No</td>
                    <td>Nobody. Inference runs on the phone.</td>
                  </tr>
                  <tr>
                    <th scope="row">Starter model download</th>
                    <td className="yes">Yes</td>
                    <td>Hugging Face (or the Cactus catalog for legacy bundles).</td>
                  </tr>
                  <tr>
                    <th scope="row">Hugging Face search</th>
                    <td className="yes">Yes</td>
                    <td>Hugging Face, with the query you type.</td>
                  </tr>
                  <tr>
                    <th scope="row">Web search</th>
                    <td className="yes">Yes</td>
                    <td>
                      The search provider named in the confirmation (DuckDuckGo
                      with no key, or one you set up), when you approve a search.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">GitHub skills and updates</th>
                    <td className="yes">Yes</td>
                    <td>GitHub, when you import a skill or check for an update.</td>
                  </tr>
                  <tr>
                    <th scope="row">Remote model provider</th>
                    <td className="yes">Yes</td>
                    <td>
                      The Ollama, LM Studio, vLLM or OpenAI-compatible endpoint you
                      configured.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">Text-to-speech</th>
                    <td className="muted">Maybe</td>
                    <td>
                      Your phone&apos;s installed speech engine. Its vendor may
                      use the network.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">Link, email or installer handoff</th>
                    <td className="muted">Maybe</td>
                    <td>
                      The app you hand the action to. It is outside Blorple&apos;s
                      transport.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>

            <h2>3. What Strict Offline does not cover</h2>
            <ul>
              <li>
                It is an application-level boundary, not an OS firewall. Another
                app on your phone is not governed by it.
              </li>
              <li>
                A browser, email composer, package installer or other app you
                intentionally hand an action to can use the network on its own.
              </li>
              <li>
                Your phone&apos;s text-to-speech engine may contact its vendor.
                Install an offline voice if that matters to you.
              </li>
              <li>
                A remote provider you configure receives whatever the request
                needs, which can include prompts, history, attachments and
                embedding text.
              </li>
            </ul>

            <h2>4. The optional local API server</h2>
            <p>
              Blorple can expose an OpenAI-compatible server from inside
              the app: <code>/v1/models</code>, <code>/v1/chat/completions</code>{' '}
              with SSE streaming, and <code>/v1/embeddings</code>. Requests
              require an API key, and the server binds to loopback by default.
            </p>
            <p>
              LAN mode is available with an in-app warning. The server does not
              yet implement TLS, trusted-host checks or configurable CORS
              allowlists. Treat LAN mode as an unencrypted service on a trusted
              network, put a firewall in front of it, and turn it off when you
              are done.
            </p>

            <h2>5. Download and model integrity</h2>
            <p>
              The ten starter GGUF models are pinned by byte size, SHA-256 and
              licence. A download that differs is rejected. Legacy Cactus catalog
              entries have their own checks. Hugging Face searches and imported
              files are not vouched for by the project beyond the checks the app
              performs; review the model card and licence before you run a file.
            </p>
            <p>
              Model files are executable-ish input to a native runtime. A
              malicious or malformed file can crash the app, and the project does
              not claim a sandbox around llama.cpp beyond Android&apos;s process
              isolation.
            </p>

            <h2>6. Backups and exports</h2>
            <p>
              New <code>.pllm</code> backups use AES-256-GCM with a
              password-derived PBKDF2 key. A restore validates the archive before
              it changes live data and rolls back if a step fails. An OS or
              process kill during low-level file replacement still cannot provide
              a database-wide ACID guarantee. Keep an export you trust, and store
              the password separately from the backup.
            </p>

            <h2>7. Supply chain and release signing</h2>
            <p>
              The Android build downloads llama.cpp native archives from the
              llamadart release assets at build time. That makes builds dependent
              on a network and not yet reproducible, which is why F-Droid is
              blocked until the runtime is vendored or built from source.
            </p>
            <p>
              Since v1.0.60 the APKs on GitHub are signed with a Blorple
              production key. Releases up to v1.0.58 were debug-signed. Check
              the SHA-256 in SHA256SUMS.txt on the release page, and run{' '}
              <code>apksigner verify --print-certs</code> to compare the
              certificate with the fingerprint published in{' '}
              <a href="https://github.com/PocketLLM/pocketllm-lite/blob/main/SECURITY.md">
                SECURITY.md
              </a>
              . There is still no Play Store listing and no independent
              security audit. See the <Link href="/download">download page</Link>{' '}
              for update steps, including the backup-first reinstall that
              Android 7 and 8 need.
            </p>

            <h2>8. What this page does not claim</h2>
            <ul>
              <li>No independent security audit or certification.</li>
              <li>No protection against a compromised, rooted or unlocked device.</li>
              <li>No encrypted database at rest beyond Android&apos;s app sandbox.</li>
              <li>No guarantee that a model&apos;s output is true, safe or lawful.</li>
              <li>
                No claim that OCR, voice, reminders, widgets or LAN mode have all
                been verified on physical phones.
              </li>
            </ul>

            <h2>9. Report a vulnerability</h2>
            <p>
              Do not open a public issue for an unpatched vulnerability. Email{' '}
              <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a> with the
              affected version, reproducible steps, expected impact and a safe
              way to contact you. Receipt is normally acknowledged within 48
              hours, but remediation time depends on severity and
              reproducibility.
            </p>
            <p>
              Read the full policy in{' '}
              <a href={SECURITY_URL} target="_blank" rel="noopener noreferrer">
                SECURITY.md ↗
              </a>
              , the technical limits in{' '}
              <a
                href={KNOWN_LIMITATIONS_URL}
                target="_blank"
                rel="noopener noreferrer"
              >
                KNOWN_LIMITATIONS.md ↗
              </a>
              , and the{' '}
              <Link href="/privacy">privacy policy</Link>. The source is{' '}
              <a href={LICENSE_URL} target="_blank" rel="noopener noreferrer">
                MIT licensed ↗
              </a>
              .
            </p>
          </Prose>
        </div>
      </section>

      <section className="section" aria-labelledby="security-links">
        <div className="shell">
          <SectionHead
            eyebrow="Keep reading"
            title={
              <>
                <span className="display-muted">The same claims,</span> from
                another angle.
              </>
            }
            action={{ label: 'All documentation', href: '/docs' }}
          />
          <RelatedGrid
            items={[
              {
                label: 'Privacy',
                title: 'The privacy policy',
                body: 'What is stored, what is optional, and how to delete it.',
                href: '/privacy',
              },
              {
                label: 'Download',
                title: 'Signing and checksums',
                body: 'How the APKs are signed and how to verify one.',
                href: '/download',
              },
              {
                label: 'Ollama',
                title: 'Put Ollama on Android',
                body: 'The three practical setups, including the security trade-offs.',
                href: '/use-cases/ollama-android-client',
              },
            ]}
          />
        </div>
      </section>

      <section className="section cta-band">
        <div className="shell narrow center">
          <h2 className="display-sm">
            <span className="display-muted">Read it,</span> then test it.
          </h2>
          <p className="lede">
            Install the app, turn on Strict Offline, and watch what still works.
            The boundary is only useful if you can see it.
          </p>
          <div className="hero-actions center-row">
            <DownloadButton />
            <Link className="btn-ghost" href="/docs/quickstart">
              Read the quickstart
            </Link>
          </div>
        </div>
      </section>
    </>
  );
}
