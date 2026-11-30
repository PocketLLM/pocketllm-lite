import Link from 'next/link';
import type { ReactNode } from 'react';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  KNOWN_LIMITATIONS_URL,
  SECURITY_URL,
} from '../config';
import {
  Callout,
  CtaBand,
  FaqList,
  KeyValueTable,
  PageHero,
  Prose,
  RelatedGrid,
  SectionHead,
  Sources,
} from '../page-parts';
import { JsonLd, faqPage, webPageSchema } from '../structured-data';
import { getLatestVersion } from '../releases-server';

type Faq = { question: string; answer: string };

function UseCaseFaq({ items }: { items: Faq[] }) {
  return (
    <>
      <JsonLd data={faqPage(items)} />
      <div className="section" style={{ paddingBottom: 0 }}>
        <SectionHead
          eyebrow="Questions"
          title={
            <>
              <span className="display-muted">The parts</span> people ask about.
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
        Checked {CONTENT_UPDATED} against the shipped app and the project
        documentation. Features that are implemented but not verified on a
        physical phone are marked as such.
      </p>
    </>
  );
}

function CheckList({ items }: { items: ReactNode[] }) {
  return (
    <ol className="step-list">
      {items.map((item, index) => (
        <li key={index}>{item}</li>
      ))}
    </ol>
  );
}

/* ================================================================== */
/* Use cases index                                                    */
/* ================================================================== */

export function UseCasesIndexPage() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'PocketLLM Lite use cases',
          description:
            'Practical guides for running PocketLLM Lite offline while travelling, handling sensitive notes, or connecting Android to an Ollama server.',
          path: '/use-cases',
        })}
      />
      <PageHero
        kicker="Use cases"
        muted="Real workflows,"
        title=" honest boundaries."
        lede="Three practical guides showing what PocketLLM Lite handles on-device, when it pairs with your own Ollama server, and where the boundary stops."
        trail={[{ name: 'Use cases', path: '/use-cases' }]}
      >
        <div className="pill-row">
          <span className="pill">Travel &amp; flights</span>
          <span className="pill">Sensitive notes</span>
          <span className="pill">Ollama Android client</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <SectionHead
            eyebrow="Guides"
            title={
              <>
                <span className="display-muted">Pick the workflow</span> that
                matches your setup.
              </>
            }
            body="Every guide lists prerequisites, exact endpoints, and what has not yet been tested on hardware."
          />
          <RelatedGrid
            items={[
              {
                label: 'Travel',
                title: 'Offline AI for travel',
                body: 'Prepare a GGUF model, local documents, and Whisper dictation before boarding or switching SIMs.',
                href: '/use-cases/offline-ai-for-travel',
              },
              {
                label: 'Privacy',
                title: 'Private AI for journalists',
                body: 'A realistic look at app-sandbox storage, Strict Offline, and what is not protected on an unlocked device.',
                href: '/use-cases/private-ai-for-journalists',
              },
              {
                label: 'Ollama',
                title: 'Ollama on Android',
                body: 'Connect PocketLLM Lite to Ollama on a laptop, homelab, or Termux loopback with explicit network warnings.',
                href: '/use-cases/ollama-android-client',
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Free and open source."
        body="Install the APK, load a small GGUF model, and test your workflow in airplane mode."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Travel                                                             */
/* ================================================================== */

const TRAVEL_FAQ: Faq[] = [
  {
    question: 'Does PocketLLM Lite work without Wi-Fi or mobile data?',
    answer:
      'Yes, after setup. Once the APK, a GGUF model and any optional voice bundle are on the phone, chat and document search run on the device through llama.cpp. The app does not need an account or a server. Downloads, web search and any remote provider you configure still need a connection.',
  },
  {
    question: 'Which model should I download before a trip?',
    answer:
      'Pick by RAM and free storage, not by parameter count. The app’s catalog guidance suggests SmolLM2 360M for phones with about 2 GB of RAM, the 1B models for 4 GB or more, Qwen3 1.7B for 6 GB and the 3B–4B models for 8 GB or more. SmolLM2 360M is about 0.26 GB, Qwen3 0.6B about 0.38 GB and the 1B models about 0.77 GB. Those are guidance notes, not measured guarantees.',
  },
  {
    question: 'Can it translate for me offline?',
    answer:
      'A general model can translate text, but PocketLLM Lite has no dedicated translator, no speech-to-speech translation and no offline phrasebook. Quality depends on the model and the language pair, and the app makes no accuracy claim. Do not rely on it for medical, legal or emergency communication.',
  },
  {
    question: 'Do my documents work on a plane?',
    answer:
      'Text PDFs, TXT, Markdown and CSV files can be imported, indexed and searched on the device. Encrypted, malformed or image-only PDFs return errors, and scanned-PDF OCR is not a verified path. Keep a copy of critical documents outside the app.',
  },
  {
    question: 'Does web search work offline?',
    answer:
      'No. Web search sends your approved query to a search provider: DuckDuckGo, Wikipedia or arXiv with no key, or one you set up in Settings › Connectors. In Strict Offline mode the request is blocked. The rest of the chat still works.',
  },
  {
    question: 'Is it a replacement for maps, weather or emergency services?',
    answer:
      'No. PocketLLM Lite does not include maps, live transport data, weather, flight information or emergency calling. It is a chat and document workspace. Use the tools designed for those jobs.',
  },
];

export function TravelPage() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Offline AI for travel',
          description:
            'What PocketLLM Lite can do on a plane, a train or a foreign SIM, what needs a connection, and how to prepare the phone before you leave.',
          path: '/use-cases/offline-ai-for-travel',
        })}
      />
      <PageHero
        kicker="Use case"
        muted="A phone that"
        title=" still answers."
        lede="A small model, your own documents and on-device dictation can travel with you. No account, no server and no roaming bill. This page is the honest packing list: what works offline, what does not, and what to test before you leave."
        trail={[
          { name: 'Use cases', path: '/use-cases' },
          {
            name: 'Offline AI for travel',
            path: '/use-cases/offline-ai-for-travel',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Works after setup</span>
          <span className="pill">Android 7.0+</span>
          <span className="pill">Not a map or phrasebook</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="The short version" tone="good">
            <p>
              Download the app, a small GGUF model and any documents you need
              while you still have Wi-Fi. After that, chat and document search
              run on the phone with no network. Voice dictation is implemented
              on-device, but the project lists the voice path as not yet
              verified on a physical phone. Nothing here replaces maps,
              translation hardware or emergency services.
            </p>
          </Callout>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Before you leave"
              title={
                <>
                  <span className="display-muted">Seven steps</span> on Wi-Fi.
                </>
              }
              body="Do these at home, not at the gate. The app’s own download and install guidance applies; this is the travel-specific order."
            />
            <CheckList
              items={[
                <>
                  <strong>Install the arm64 build unless you know otherwise.</strong>
                  Nearly every Android phone made in the last decade is
                  arm64-v8a. The armeabi-v7a build has no native model runtime:
                  it can only use remote servers, OCR and documents, which is
                  the wrong build for a trip with no network. See the{' '}
                  <Link href="/download">download page</Link> for the ABI table.
                </>,
                <>
                  <strong>Download one small model.</strong>
                  SmolLM2 360M is about 0.26 GB and the quickest way to check
                  the app works. Qwen3 0.6B is about 0.38 GB, multilingual and
                  was measured at 18.8 tokens per second median on a Pixel 10.
                  The 1B models are about 0.77 GB and write better if your phone
                  has 4 GB of RAM or more.
                </>,
                <>
                  <strong>Download the Whisper bundle if you want dictation.</strong>
                  Speech-to-text can run through the local bundle or the
                  platform’s speech service; the platform path may use the
                  network depending on the installed engine. For a guaranteed
                  offline path, use the local bundle and test it in airplane
                  mode. Voice is implemented and unit tested, not verified on a
                  physical phone.
                </>,
                <>
                  <strong>Import the documents you actually need.</strong>
                  Text PDFs, TXT, Markdown and CSV are supported. Encrypted,
                  malformed and image-only PDFs fail; scanned-PDF OCR is not a
                  verified path. Do not make the app the only copy of a passport,
                  booking or insurance document.
                </>,
                <>
                  <strong>Turn on Strict Offline after the downloads finish.</strong>
                  It is in Settings → Privacy &amp; Network Centre. It blocks
                  non-loopback app requests and policy-aware link handoffs.
                  Loopback stays allowed. It is an application boundary, not a
                  device firewall.
                </>,
                <>
                  <strong>Export a .pllm backup and store the password safely.</strong>
                  New backups use authenticated encryption derived from your
                  password. If you forget it, the backup cannot be recovered.
                  Keep the file somewhere other than the phone.
                </>,
                <>
                  <strong>Test in airplane mode before departure.</strong>
                  Load the model, ask a question, search a document, dictate a
                  sentence and open the network audit. If something needs the
                  network, you want to discover that at home.
                </>,
              ]}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The boundary"
              title={
                <>
                  <span className="display-muted">Offline</span> is a list, not a
                  feeling.
                </>
              }
            />
            <KeyValueTable
              headers={['Task', 'What happens with no network']}
              rows={[
                {
                  label: 'Chat with a downloaded GGUF',
                  value: 'Runs on the phone through llama.cpp.',
                },
                {
                  label: 'Document search',
                  value:
                    'Works for imported PDF, TXT, Markdown and CSV. Semantic and hybrid retrieval need an installed embedding model; keyword retrieval does not.',
                },
                {
                  label: 'Dictation',
                  value:
                    'The local Whisper bundle is on-device. The platform speech service depends on the installed engine, so test it offline.',
                },
                {
                  label: 'Calculator, notes, reminders, clipboard',
                  value:
                    'Local tools. Reminders are scheduled through Android and delivery varies with OEM background restrictions.',
                },
                {
                  label: 'Web search',
                  value: 'Blocked. It needs a connection to a search provider.',
                },
                {
                  label: 'Ollama or OpenAI-compatible server',
                  value:
                    'Blocked by Strict Offline. Without it, prompts go to the host you configured.',
                },
                {
                  label: 'Model or voice bundle download',
                  value: 'Needs a connection. Do it before you leave.',
                },
                {
                  label: 'Maps, weather, flights, emergency calls',
                  value: 'Not built. Use the tools designed for those jobs.',
                },
              ]}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The honest limits"
              title={
                <>
                  <span className="display-muted">A travel tool</span> with a
                  small model.
                </>
              }
            />
            <Prose>
              <h2>Small models are small</h2>
              <p>
                A 360M–1.7B model fits a phone; it does not know everything and
                it can be confidently wrong. Use it to draft, summarise your own
                notes, rewrite a message or answer questions about a document
                you imported. Check anything that matters.
              </p>

              <h2>Battery and heat are not measured</h2>
              <p>
                The published benchmark records tokens per second and battery
                temperature for four back-to-back replies on one Pixel 10. It
                does not measure battery drain over a day, sustained heat or
                performance in a hot climate. Carry a battery pack and keep
                expectations modest.
              </p>

              <h2>The install is not a store install</h2>
              <p>
                The GitHub APKs are production-signed since v1.0.60, but there
                is no store listing and no automatic update channel. On Android
                7 and 8 an older install needs a backup and reinstall, so read
                the <Link href="/download">download notes</Link> before you
                rely on the app. If that is unacceptable, use a store app instead; the{' '}
                <Link href="/compare/best-offline-ai-apps-android-2026">
                  roundup
                </Link>{' '}
                lists the alternatives.
              </p>
            </Prose>
          </div>

          <UseCaseFaq items={TRAVEL_FAQ} />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">Prepare</span> the rest of the
                  phone.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Quickstart',
                  title: 'Install and load a model',
                  body: 'ABI, checksum, first chat and the airplane-mode test.',
                  href: '/docs/quickstart',
                },
                {
                  label: 'Security',
                  title: 'What Strict Offline blocks',
                  body: 'The boundary, loopback and the gaps, in plain language.',
                  href: '/security',
                },
                {
                  label: 'Benchmarks',
                  title: 'The only phone measured',
                  body: 'Five models, CPU only, with the unexplained outliers.',
                  href: '/benchmarks',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'PocketLLM Lite known limitations',
                href: KNOWN_LIMITATIONS_URL,
              },
              {
                label: 'PocketLLM Lite device compatibility and benchmarks',
                href: `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`,
              },
              {
                label: 'PocketLLM Lite README',
                href: GITHUB_REPO,
              },
              {
                label: 'PocketLLM Lite download and signing notes',
                href: `${GITHUB_REPO}/blob/main/docs/RELEASE_SIGNING.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Pack a model, not a data plan."
        body="Download the APK and a small GGUF model before you leave. The source is MIT licensed and the limitations are written down."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Journalists                                                        */
/* ================================================================== */

const JOURNALIST_FAQ: Faq[] = [
  {
    question: 'Do my chats and documents leave the phone?',
    answer:
      'With local inference, no. Chats, personas, skills and attached files are stored in local Hive databases, and a compatible GGUF runs on the device. Requests leave only when you use an optional network feature: model or voice downloads, web search, a remote Ollama or OpenAI-compatible endpoint, a link handoff or a share action. The privacy policy lists every destination.',
  },
  {
    question: 'Is Strict Offline enough for sensitive sources?',
    answer:
      'It is a useful application-level control, not a secure compartment. It blocks non-loopback requests made by the app and policy-aware link handoffs, but it is not a device firewall. It cannot control the operating system, another app, a keyboard, notifications, screenshots or a compromised phone. Whether it is enough depends on your threat model and your organisation’s security review.',
  },
  {
    question: 'Has the app been security audited?',
    answer:
      'No independent security audit has been published. The repository documents its threat model and known limitations, and a regression test enforces the absence of ad and analytics SDKs. That is not the same as an audit, and the project does not claim otherwise.',
  },
  {
    question: 'Are the APKs production-signed?',
    answer:
      'Yes, since v1.0.60. GitHub release APKs are signed with a PocketLLM Lite production key, and the certificate fingerprint is published in SECURITY.md. Releases up to v1.0.58 were debug-signed. There is still no Play Store listing. On Android 9 and newer v1.0.60 updates older builds in place; Android 7 and 8 need a backup and reinstall.',
  },
  {
    question: 'What happens to audio I record for transcription?',
    answer:
      'Audio-file transcription uses a local Cactus Whisper model. The privacy policy says speech-to-text and text-to-speech can also use platform system services whose offline behaviour depends on the installed engine. The app does not upload diagnostic logs automatically. Check the privacy policy and test the exact path you plan to use.',
  },
  {
    question: 'Can I use it for high-risk investigative work?',
    answer:
      'Not on the strength of this app alone. A sideloaded APK, an unaudited codebase and a normal Android device are not a high-risk security package. If your sources face retaliation, use an organisation-approved secure environment and a threat model that covers device seizure, spyware and network surveillance.',
  },
];

export function JournalistsPage() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Private AI for journalists',
          description:
            'A practical look at what PocketLLM Lite keeps on the device, what can leave it, and which security claims it does not make.',
          path: '/use-cases/private-ai-for-journalists',
        })}
      />
      <PageHero
        kicker="Use case"
        muted="Sensitive work needs"
        title=" a smaller promise."
        lede="“Private” is not a badge. It is a description of a boundary, and every boundary has an edge. This page says what PocketLLM Lite keeps on the phone, what can leave it, and where the app stops being able to help."
        trail={[
          { name: 'Use cases', path: '/use-cases' },
          {
            name: 'Private AI for journalists',
            path: '/use-cases/private-ai-for-journalists',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Local-first storage</span>
          <span className="pill">No analytics SDKs</span>
          <span className="pill">No independent audit</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="Read this first" tone="warn">
            <p>
              PocketLLM Lite is useful for working with sensitive material on
              your own phone, but it is not a secure enclave, a hardened
              operating system, a device firewall or an audited messenger. If
              your threat model includes a compromised phone, targeted spyware,
              device seizure or a well-resourced adversary, this app alone is
              not enough.
            </p>
          </Callout>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Data map"
              title={
                <>
                  <span className="display-muted">What stays,</span> what can
                  leave.
                </>
              }
              body="Based on the app’s privacy policy and the project’s known limitations. “Can leave” means a feature you enable or a destination you configure, not a background upload."
            />
            <KeyValueTable
              headers={['Data', 'Where it goes']}
              rows={[
                {
                  label: 'Chats, personas, skills',
                  value:
                    'Local Hive databases on the phone. Not uploaded by the app.',
                },
                {
                  label: 'Imported documents and extracted text',
                  value:
                    'Stored and indexed locally. Document text is sent to a remote model only if you select a remote provider and ask a question that uses it.',
                },
                {
                  label: 'Embeddings',
                  value:
                    'Semantic and hybrid retrieval use a local Cactus embedding model. Remote OpenAI-compatible embeddings are sent only to an endpoint you configure.',
                },
                {
                  label: 'Crash and activity logs',
                  value:
                    'Local boxes. No telemetry or log data is uploaded automatically.',
                },
                {
                  label: 'Audio transcription',
                  value:
                    'A local Cactus Whisper model. Platform speech services may use the network depending on the installed engine.',
                },
                {
                  label: 'Model and voice downloads',
                  value:
                    'Hugging Face and the Cactus catalog, including redirect hosts. Only when you search or download.',
                },
                {
                  label: 'Web search',
                  value:
                    'The provider named in the confirmation receives the query (and your key, if it needs one). Works with no key through DuckDuckGo. Blocked by Strict Offline.',
                },
                {
                  label: 'Remote Ollama or OpenAI-compatible endpoint',
                  value:
                    'Prompts, relevant history and requested attachments go to the host you configure. Strict Offline blocks non-loopback hosts.',
                },
                {
                  label: 'Links, shares, reports',
                  value:
                    'Opened through Android after the network policy records the destination. The receiving app is outside PocketLLM Lite.',
                },
                {
                  label: 'Encrypted .pllm backup',
                  value:
                    'Created where you export it. Password-derived AES-256-GCM; the project cannot recover a forgotten password.',
                },
              ]}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The boundary"
              title={
                <>
                  <span className="display-muted">Strict Offline</span> is an app
                  control, not a firewall.
                </>
              }
            />
            <Prose>
              <h2>What it blocks</h2>
              <p>
                In Settings → Privacy &amp; Network Centre, Strict Offline Mode
                blocks non-loopback requests made by the app and policy-aware
                HTTP(S) link handoffs. Loopback is deliberately allowed, so an
                Ollama server on the same phone can still be used.
              </p>

              <h2>What it cannot block</h2>
              <p>
                It cannot control Android, another app, the keyboard, the
                notification shade, screenshots or a handoff you confirm. Once
                the app opens a browser, an email composer or the package
                installer, that component is outside its transport. It does not
                encrypt device storage, defeat forensic extraction or protect a
                phone with spyware.
              </p>

              <h2>What the code can prove</h2>
              <p>
                The source is MIT licensed and the privacy claims are written
                down. A regression test fails the build if advertising,
                analytics or crash-reporting SDKs appear in the dependency
                manifest or source imports. That is evidence of a policy, not an
                independent audit.
              </p>

              <h2>What it does not claim</h2>
              <p>
                There is no independent security audit, no Play Store
                listing and no reproducible build. The
                project documents these gaps in{' '}
                <a
                  href={SECURITY_URL}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  SECURITY.md ↗
                </a>{' '}
                and{' '}
                <a
                  href={KNOWN_LIMITATIONS_URL}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  KNOWN_LIMITATIONS.md ↗
                </a>
                . Read them before you trust the app with a source.
              </p>
            </Prose>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="A defensible workflow"
              title={
                <>
                  <span className="display-muted">Reduce</span> what can go
                  wrong.
                </>
              }
            />
            <CheckList
              items={[
                <>
                  <strong>Start from the threat model, not the app.</strong>
                  Decide what you are protecting: a source’s identity, an
                  unpublished document, a location, a deadline. The app is one
                  control among many, and it only covers its own traffic.
                </>,
                <>
                  <strong>Prefer a local model and local documents.</strong>
                  Download a GGUF model and the files you need, then ask questions
                  on the device. Do not configure a remote endpoint for material
                  you would not send over email.
                </>,
                <>
                  <strong>Turn on Strict Offline and check the audit.</strong>
                  Do it before you import sensitive material. Open the network
                  audit and confirm there are no unexpected requests. If you
                  need a LAN server for a larger model, treat that as a separate
                  decision with its own risk.
                </>,
                <>
                  <strong>Keep the device and the backup separate.</strong>
                  Use a screen lock, current Android security updates and a
                  dedicated device if your organisation requires one. Export a
                  password-protected .pllm backup, store it offline and test
                  restoring it.
                </>,
                <>
                  <strong>Delete what you no longer need.</strong>
                  Delete chats and documents in the app, remove exports and
                  uninstall the app when the work is done. The privacy policy
                  says uninstalling removes the local databases; it does not
                  erase copies you exported or files other apps kept.
                </>,
                <>
                  <strong>Do not upgrade the claim.</strong>
                  “Runs locally” is accurate. “Secure” needs a threat model, an
                  audit and a device you control. The project does not claim
                  more than the first.
                </>,
              ]}
            />
          </div>

          <UseCaseFaq items={JOURNALIST_FAQ} />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">The evidence</span> behind the
                  claims.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Security',
                  title: 'The full security model',
                  body: 'Strict Offline, loopback, backups and the gaps.',
                  href: '/security',
                },
                {
                  label: 'Blog',
                  title: 'Strict Offline is not airplane mode',
                  body: 'What an application boundary can and cannot do.',
                  href: '/blog/strict-offline-is-not-airplane-mode',
                },
                {
                  label: 'FAQ',
                  title: 'Signing, updates and privacy',
                  body: 'The questions that decide whether the app is usable for you.',
                  href: '/faq',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'PocketLLM Lite privacy policy',
                href: '/privacy',
              },
              {
                label: 'PocketLLM Lite security policy',
                href: SECURITY_URL,
              },
              {
                label: 'PocketLLM Lite known limitations',
                href: KNOWN_LIMITATIONS_URL,
              },
              {
                label: 'PocketLLM Lite release signing notes',
                href: `${GITHUB_REPO}/blob/main/docs/RELEASE_SIGNING.md`,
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
        title="Use the smallest boundary that works."
        body="PocketLLM Lite is free and MIT licensed. Read the security model before you decide what to put on it."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Ollama Android client                                              */
/* ================================================================== */

const OLLAMA_GUIDE_FAQ: Faq[] = [
  {
    question: 'What base URL do I enter for Ollama on my computer?',
    answer:
      'http://HOST_IP:11434, where HOST_IP is the computer’s private LAN address. Do not use localhost or 127.0.0.1 for another machine: on Android those point to the phone itself. The app’s own guide says the normal entry is http://HOST_IP:11434.',
  },
  {
    question: 'Why can my computer reach Ollama but my phone cannot?',
    answer:
      'Ollama listens on 127.0.0.1:11434 by default, so only the computer can reach it. Set OLLAMA_HOST=0.0.0.0:11434 and restart Ollama, then allow TCP 11434 through the computer firewall for your private network. The Ollama FAQ documents OLLAMA_HOST for network exposure.',
  },
  {
    question: 'Does PocketLLM Lite support Ollama on the phone itself?',
    answer:
      'It accepts a loopback endpoint such as http://127.0.0.1:11434, so a community Android or Termux Ollama build can be used if it is listening there. Android is not an official Ollama target, and this project does not bundle, test or certify that setup.',
  },
  {
    question: 'Does Strict Offline block Ollama?',
    answer:
      'It blocks non-loopback endpoints, including private LAN hosts. Loopback Ollama on the same phone is allowed. If you want to use Ollama on a computer, Strict Offline has to be off, and the app shows a warning before you connect to a remote host.',
  },
  {
    question: 'Is the connection encrypted?',
    answer:
      'Not by the app. Ollama’s default HTTP endpoint has no TLS or authentication, and PocketLLM Lite does not add either. Use it only on a trusted network, restrict the port with a firewall, and do not expose it to the public internet. If you need remote access, put it behind a VPN or a properly configured TLS reverse proxy that you understand.',
  },
  {
    question: 'Which is better: a model on the phone or Ollama on my laptop?',
    answer:
      'A laptop or desktop usually runs larger models faster, but it adds a server, a network and a security boundary to manage. A phone model travels with you and needs no network but is small. PocketLLM Lite supports both; choose per task. The project has not published a phone-versus-laptop benchmark.',
  },
];

export function OllamaGuidePage() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Ollama on Android: a practical client guide',
          description:
            'Three ways to use Ollama with PocketLLM Lite on Android, with exact endpoints, host binding, firewall notes and the security trade-offs.',
          path: '/use-cases/ollama-android-client',
          type: 'TechArticle',
        })}
      />
      <PageHero
        kicker="Use case"
        muted="Ollama is the server."
        title=" This is the phone."
        lede="PocketLLM Lite is an Android client that can run GGUF models itself or connect to Ollama on a computer, a homelab or the same phone. Here are the three setups, the exact endpoint, and the part most guides skip: what leaves the device and how to keep the port closed."
        trail={[
          { name: 'Use cases', path: '/use-cases' },
          {
            name: 'Ollama Android client',
            path: '/use-cases/ollama-android-client',
          },
        ]}
      >
        <div className="pill-row">
          <span className="pill">Default port 11434</span>
          <span className="pill">OpenAI-compatible</span>
          <span className="pill">No TLS by default</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="The short version" tone="neutral">
            <p>
              Run Ollama where the model fits: a laptop, desktop, server or
              homelab. Point PocketLLM Lite at{' '}
              <code>http://&lt;computer-ip&gt;:11434</code> over a trusted
              network. If you have no server, run a GGUF model on the phone
              instead. Android is not an official Ollama target, so a Termux
              setup is experimental rather than supported.
            </p>
          </Callout>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Three setups"
              title={
                <>
                  <span className="display-muted">Pick the one</span> that
                  matches your hardware.
                </>
              }
            />
            <div className="compare-grid">
              <div className="compare-card">
                <h2>1. Ollama on a computer</h2>
                <p className="muted-note">The useful pairing, and the one this guide covers step by step.</p>
                <p>
                  Larger models, faster generation and one server for several
                  devices. The cost is a network dependency: prompts leave the
                  phone and go to the computer you configure.
                </p>
                <p className="muted-note">Best for: a home network, a homelab, a laptop on the same Wi-Fi.</p>
              </div>
              <div className="compare-card">
                <h2>2. Ollama on the same phone</h2>
                <p className="muted-note">Possible through a community Termux build. Not official, not certified.</p>
                <p>
                  PocketLLM Lite can use a loopback endpoint at{' '}
                  <code>127.0.0.1:11434</code>. The app does not bundle an
                  Ollama server, and the project does not test performance,
                  battery or stability for this setup.
                </p>
                <p className="muted-note">Best for: experiments, not a travel plan.</p>
              </div>
              <div className="compare-card">
                <h2>3. No Ollama at all</h2>
                <p className="muted-note">The simplest and most private option for most people.</p>
                <p>
                  Download a GGUF model in the app and run it through llama.cpp.
                  No server, no port, no LAN traffic. The model is smaller than
                  a desktop model, and the phone does the work.
                </p>
                <p className="muted-note">Best for: offline chat, document search and travel.</p>
              </div>
              <div className="compare-card">
                <h2>What the app adds</h2>
                <p className="muted-note">A client, not a replacement for the server.</p>
                <p>
                  Model discovery from the endpoint, OpenAI-compatible requests,
                  document retrieval, personas, tools, voice and an audit log.
                  The app does not manage Ollama’s models, updates or security.
                </p>
                <p className="muted-note">Best for: a phone interface over a server you already run.</p>
              </div>
            </div>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Setup A"
              title={
                <>
                  <span className="display-muted">Ollama on a computer,</span>{' '}
                  phone on the same network.
                </>
              }
              body="Commands are for a terminal on the computer. The app path follows the guide built into PocketLLM Lite: Settings → Providers → Ollama."
            />
            <CheckList
              items={[
                <>
                  <strong>Install Ollama on the computer.</strong>
                  Official installers target macOS, Windows, Linux and Docker.
                  Start it and confirm it runs locally.
                </>,
                <>
                  <strong>Pull a model and list it.</strong>
                  <code>ollama pull &lt;model&gt;</code> then{' '}
                  <code>ollama list</code>. Start with a small quantised model
                  that fits the host; model availability and memory needs change
                  upstream.
                </>,
                <>
                  <strong>Find the computer’s private LAN address.</strong>
                  It is usually something like <code>192.168.x.x</code>. On the
                  same Wi-Fi, the phone must be able to reach that address.
                </>,
                <>
                  <strong>Make Ollama listen beyond loopback.</strong>
                  Ollama binds to <code>127.0.0.1:11434</code> by default. Set{' '}
                  <code>OLLAMA_HOST=0.0.0.0:11434</code> and restart it. The
                  Ollama FAQ documents this variable.
                </>,
                <>
                  <strong>Restrict the port at the firewall.</strong>
                  Allow TCP 11434 only from your private network, not from the
                  internet. Do not port-forward it on your router. The endpoint
                  is plain HTTP with no authentication.
                </>,
                <>
                  <strong>Add the endpoint on the phone.</strong>
                  Open Settings → Providers → Ollama, enter{' '}
                  <code>http://HOST_IP:11434</code>, and confirm. The app warns
                  before connecting to a remote host because prompts will leave
                  the device.
                </>,
                <>
                  <strong>Refresh models and test.</strong>
                  Choose a model returned by the endpoint, send a short prompt,
                  then open the network audit and confirm the request went to
                  the host you intended.
                </>,
                <>
                  <strong>Close it when you are done.</strong>
                  Stop Ollama or remove the firewall rule. A server left listening
                  is an exposure you do not need between sessions.
                </>,
              ]}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Reference"
              title={
                <>
                  <span className="display-muted">Endpoints</span> and defaults.
                </>
              }
            />
            <KeyValueTable
              headers={['Setting', 'Value']}
              rows={[
                {
                  label: 'Ollama default bind',
                  value: <code>127.0.0.1:11434</code>,
                },
                {
                  label: 'Ollama default base URL',
                  value: <code>http://localhost:11434</code>,
                },
                {
                  label: 'PocketLLM Lite default endpoint',
                  value: <code>http://127.0.0.1:11434</code>,
                },
                {
                  label: 'PocketLLM Lite LAN entry',
                  value: <code>http://HOST_IP:11434</code>,
                },
                {
                  label: 'OpenAI-compatible API',
                  value: 'Served under /v1 by Ollama; PocketLLM Lite can also expose its own /v1 server.',
                },
                {
                  label: 'Strict Offline',
                  value: 'Blocks non-loopback Ollama endpoints, including private LAN hosts. Loopback is allowed.',
                },
                {
                  label: 'Encryption and authentication',
                  value: 'Not provided by Ollama’s default HTTP endpoint or added by PocketLLM Lite.',
                },
              ]}
            />
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Security"
              title={
                <>
                  <span className="display-muted">A server on your LAN</span> is
                  still a server.
                </>
              }
            />
            <Prose>
              <h2>What leaves the phone</h2>
              <p>
                When you chat with a remote Ollama model, PocketLLM Lite sends
                the prompt, the relevant conversation context and any
                attachments the request needs to the endpoint you configured.
                The request appears in the app’s network audit. Document
                embeddings requested from a remote OpenAI-compatible provider
                also send the embedding text.
              </p>

              <h2>What Ollama does not give you</h2>
              <p>
                The default endpoint is HTTP, not HTTPS, and it has no user
                authentication. Anyone who can reach the port can use the
                server. Binding to <code>0.0.0.0</code> is what makes the phone
                connection possible; it also makes the firewall your only
                access control. Use a trusted network, scope the rule to your
                LAN and close the port when you are finished.
              </p>

              <h2>If you need access outside the LAN</h2>
              <p>
                Do not expose port 11434 directly to the internet. Put the
                server behind a VPN or a TLS reverse proxy with authentication
                that you understand and maintain. PocketLLM Lite adds no
                encryption to the connection, so the transport security has to
                come from your network.
              </p>

              <h2>The simpler alternative</h2>
              <p>
                For a single phone, on-device GGUF inference avoids the server
                entirely. You trade model size for a smaller attack surface and
                a setup that works on a plane. The{' '}
                <Link href="/docs/quickstart">quickstart</Link> covers that path.
              </p>
            </Prose>

            <Callout title="Android is not an official Ollama target" tone="warn">
              <p>
                Ollama’s documented installs are macOS, Windows, Linux and
                Docker. Community Termux builds exist, and a loopback endpoint
                can work, but this project does not certify the server, measure
                its performance or support its installation. Treat it as an
                experiment.
              </p>
            </Callout>
          </div>

          <UseCaseFaq items={OLLAMA_GUIDE_FAQ} />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Keep reading"
              title={
                <>
                  <span className="display-muted">The rest</span> of the setup.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Comparison',
                  title: 'PocketLLM Lite vs Ollama',
                  body: 'When a server is the right answer, and when it is not.',
                  href: '/compare/pocketllm-vs-ollama',
                },
                {
                  label: 'Security',
                  title: 'The network boundary',
                  body: 'Strict Offline, loopback and the embedded API server.',
                  href: '/security',
                },
                {
                  label: 'Documentation',
                  title: 'All setup guides',
                  body: 'Models, documents, voice, backups and the local server.',
                  href: '/docs',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Ollama quickstart',
                href: 'https://docs.ollama.com/quickstart',
              },
              {
                label: 'Ollama API reference',
                href: 'https://docs.ollama.com/api/introduction',
              },
              {
                label: 'Ollama networking FAQ',
                href: 'https://docs.ollama.com/faq',
              },
              {
                label: 'Ollama OpenAI compatibility',
                href: 'https://docs.ollama.com/api/openai-compatibility',
              },
              {
                label: 'PocketLLM Lite known limitations',
                href: KNOWN_LIMITATIONS_URL,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="One endpoint, no surprises."
        body="PocketLLM Lite is free and MIT licensed. The Ollama guide ships inside the app, and the security limits are documented."
        version={version}
      />
    </>
  );
}
