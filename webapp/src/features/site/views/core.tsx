import Link from 'next/link';
import {
  APP_VERSION,
  ANDROID_MIN,
  DOWNLOAD_PATH,
  GITHUB_REPO,
} from '../config';
import {
  DOCS_SECTIONS,
  FEATURE_GRID,
  FEATURE_SECTIONS,
  SCREENS,
  STATS,
  VIDEOS,
} from '../data';
import { FluidCard } from '../fluid-card';
import { HandHero } from '../hand-hero';
import { LogoMarquee } from '../logo-marquee';
import { LoopVideo } from '../loop-video';
import { DocsToc } from '../docs-toc';
import {
  CtaBand,
  DownloadButton,
  KeyValueTable,
  PageHero,
  Phone,
  Prose,
  RelatedGrid,
  SectionHead,
} from '../page-parts';
import {
  getLatestApkRelease,
  getLatestVersion,
  getReleases,
} from '../releases-server';
import {
  formatBytes,
  renderMarkdown,
  universalAPK,
} from '../../marketing/releases-data';
import {
  ReleaseBrowser,
  type BrowserRelease,
} from '../release-browser';

function formatDateUTC(input: string): string {
  const date = new Date(input);
  if (Number.isNaN(date.valueOf())) return 'Unknown date';
  return new Intl.DateTimeFormat('en', {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
    timeZone: 'UTC',
  }).format(date);
}

function browserReleases(): BrowserRelease[] {
  return getReleases().map((release) => ({
    tag: release.tag_name,
    name: release.name || release.tag_name,
    date: release.published_at,
    prerelease: release.prerelease,
    htmlUrl: release.html_url,
    bodyHtml: renderMarkdown(
      release.body || 'No release notes were supplied for this release.'
    ),
    assets: (release.assets || []).map((asset) => ({
      name: asset.name,
      size: asset.size,
      digest: asset.digest,
      url: asset.browser_download_url,
    })),
  }));
}

/* ------------------------------------------------------------------ */
/* Home                                                                */
/* ------------------------------------------------------------------ */

export function HomePage() {
  return (
    <>
      <section className="hero hero-hands">
        <HandHero className="hands-stage" />
        <div className="hero-copy">
          <p className="eyebrow hero-kicker">
            <span>Meet Blorple</span>
          </p>
          <h1 className="hero-title">
            <span className="display-muted">Private AI that lives</span>
            on your phone.
          </h1>
          <p className="hero-lede">
            Blorple runs open models on your Android phone. No account, no
            cloud required. Nothing leaves the device unless you choose a
            server.
          </p>
          <div className="hero-actions">
            <DownloadButton />
            <Link className="btn-ghost" href="/features">
              See what&apos;s inside
            </Link>
          </div>
        </div>
        <LogoMarquee />
      </section>

      <section className="section" aria-labelledby="film-title">
        <div className="shell narrow center">
          <h2 className="display-sm" id="film-title">
            <span className="display-muted">Blorple in</span> 42 seconds.
          </h2>
          <video
            className="launch-film"
            src="/pocketllm-website/video/blorple-launch.mp4"
            poster="/pocketllm-website/video/blorple-launch-poster.webp"
            controls
            playsInline
            preload="none"
            aria-label="Blorple launch video"
          />
        </div>
      </section>

      <section className="principle section" aria-labelledby="principle-label">
        <div className="shell narrow center">
          <p className="eyebrow" id="principle-label">
            The principle
          </p>
          <blockquote className="serif-quote reveal">
            “Your conversations, documents, memories and models should stay
            under your control. Everything else is a setting you can see.”
          </blockquote>
          <div className="quote-by reveal">
            <img src="/blorple-logo.png" alt="" width={36} height={36} />
            <strong>Blorple</strong>
            <span>Open source, MIT licensed</span>
          </div>
        </div>
      </section>

      <section
        className="section stats-section"
        aria-label="Blorple in numbers"
      >
        <div className="shell">
          <div className="stats-grid">
            {STATS.map((stat) => (
              <FluidCard key={stat.tone} {...stat} />
            ))}
          </div>
        </div>
      </section>

      <section
        className="section screens"
        id="screens"
        aria-labelledby="screens-title"
      >
        <div className="shell narrow center">
          <p className="eyebrow">Version {APP_VERSION}</p>
          <h2 className="display-sm" id="screens-title">
            <span className="display-muted">See it on</span> a real phone.
          </h2>
          <p className="lede">
            Every screenshot is a capture from a Pixel 10 running a model on
            the phone itself. No mock-ups.
          </p>
        </div>
        {/* Two identical sets slide left forever; the copy is hidden from
            screen readers. Hover or focus pauses it. */}
        <div className="screens-marquee" role="group" aria-label="Screenshots">
          <div className="screens-track">
            {[0, 1].map((set) => (
              <div
                className="screens-set"
                key={set}
                role={set ? undefined : 'list'}
                aria-hidden={set ? true : undefined}
              >
                {SCREENS.map((screen) => (
                  <figure
                    className="screen-card"
                    role={set ? undefined : 'listitem'}
                    key={screen.src}
                  >
                    <Phone
                      src={screen.src}
                      alt={set ? '' : `${screen.title}: ${screen.body}`}
                    />
                    <figcaption>
                      <strong>{screen.title}</strong>
                      <span>{screen.body}</span>
                    </figcaption>
                  </figure>
                ))}
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="section" aria-labelledby="features-title">
        <div className="shell">
          <div className="split-head">
            <h2 className="display-sm" id="features-title">
              <span className="display-muted">A proper workspace,</span> not a
              magic button.
            </h2>
            <Link className="text-link" href="/features">
              All features →
            </Link>
          </div>
          <div className="hairline-grid">
            {FEATURE_GRID.map((item, index) => (
              <article className="hairline-cell reveal" key={item.title}>
                <span className="cell-no">
                  {String(index + 1).padStart(2, '0')}
                </span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>

      <section className="section videos" aria-labelledby="videos-title">
        <div className="shell">
          <div className="split-head">
            <h2 className="display-sm" id="videos-title">
              <span className="display-muted">In motion.</span> Recorded on the
              phone.
            </h2>
            <Link className="text-link" href="/features">
              How it works →
            </Link>
          </div>
          <div className="video-grid">
            {VIDEOS.map((video) => (
              <figure className="video-card" key={video.src}>
                <div className="phone">
                  <LoopVideo name={video.src} label={video.title} />
                </div>
                <figcaption>{video.title}</figcaption>
              </figure>
            ))}
          </div>
        </div>
      </section>

      <section className="section" aria-labelledby="explore-title">
        <div className="shell">
          <SectionHead
            eyebrow="Go deeper"
            title={
              <>
                <span className="display-muted">The questions people ask</span>{' '}
                before switching.
              </>
            }
            body="Comparisons, speed measurements, security and practical guides."
            action={{ label: 'Read the blog', href: '/blog' }}
          />
          <RelatedGrid
            items={[
              {
                label: 'Compare',
                title: 'Blorple vs PocketPal, MLC and more',
                body: 'Five honest comparisons, including what the other app does better.',
                href: '/compare',
              },
              {
                label: 'Use case',
                title: 'Offline AI for travel',
                body: 'A phone that still answers on a plane, a train or a foreign SIM.',
                href: '/use-cases/offline-ai-for-travel',
              },
              {
                label: 'Use case',
                title: 'Private AI for journalists',
                body: 'What stays on the device, what does not, and where the boundary ends.',
                href: '/use-cases/private-ai-for-journalists',
              },
              {
                label: 'Use case',
                title: 'Ollama on Android',
                body: 'Use Blorple as the client for Ollama on your laptop, server or phone.',
                href: '/use-cases/ollama-android-client',
              },
              {
                label: 'Benchmarks',
                title: 'The only phone we have measured',
                body: 'Pixel 10 tokens per second for five small models, with the caveats.',
                href: '/benchmarks',
              },
              {
                label: 'Security',
                title: 'The network boundary, explained',
                body: 'Strict Offline, loopback, the local API server and what it cannot do.',
                href: '/security',
              },
            ]}
          />
        </div>
      </section>

      <CtaBand showNote={false} />
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Features                                                            */
/* ------------------------------------------------------------------ */

export function FeaturesPage() {
  const version = getLatestVersion() ?? `v${APP_VERSION}`;
  return (
    <>
      <PageHero
        kicker="Features"
        muted="Everything a private assistant needs,"
        title=" nothing it doesn't."
        lede="Models, documents, voice and tools in one Android app that works offline."
        trail={[{ name: 'Features', path: '/features' }]}
      />
      <div className="feature-stack">
        {FEATURE_SECTIONS.map((section, index) => (
          <section
            className={`feature-row section${index % 2 ? ' flip' : ''}`}
            id={section.id}
            key={section.id}
          >
            <div className="shell feature-row-inner">
              <div className="feature-copy reveal">
                <p className="eyebrow">{section.kicker}</p>
                <h2 className="display-sm">{section.title}</h2>
                {section.body.map((paragraph) => (
                  <p key={paragraph.slice(0, 24)}>{paragraph}</p>
                ))}
              </div>
              <div className="feature-media reveal">
                {section.video ? (
                  <div className="phone">
                    <LoopVideo name={section.video} label={section.title} />
                  </div>
                ) : section.image ? (
                  <Phone src={section.image} alt={section.title} />
                ) : null}
              </div>
            </div>
          </section>
        ))}
      </div>

      <section className="section" aria-labelledby="under-the-hood">
        <div className="shell narrow">
          <p className="eyebrow">Under the hood</p>
          <h2 className="display-sm" id="under-the-hood">
            <span className="display-muted">The parts that matter</span> when
            you check the claims.
          </h2>
          <p className="lede">
            These are the pieces the app ships with.
          </p>
          <KeyValueTable
            headers={['Layer', 'What Blorple does']}
            rows={[
              {
                label: 'On-device runtime',
                value:
                  'llama.cpp through the llamadart package. CPU by default; the Android Vulkan backend is experimental and off.',
              },
              {
                label: 'Model format',
                value:
                  'GGUF, including any file you import. Legacy Cactus bundles still load through the Cactus runtime.',
              },
              {
                label: 'Starter models',
                value:
                  '10 hand-checked models from 0.26 GB to 2.5 GB, each pinned by byte size, SHA-256 and licence. A download that differs is rejected.',
              },
              {
                label: 'Context',
                value:
                  '4,096 tokens for on-device llama.cpp, with replies up to 1,536 tokens. Legacy Cactus bundles use 2,048.',
              },
              {
                label: 'Remote models',
                value:
                  'Ollama, LM Studio, vLLM or any OpenAI-compatible /v1 endpoint you configure.',
              },
              {
                label: 'Local API',
                value:
                  'An authenticated OpenAI-compatible server: /v1/models, /v1/chat/completions with SSE, and /v1/embeddings. Bound to loopback by default.',
              },
              {
                label: 'Documents',
                value:
                  'PDF, TXT, Markdown and CSV with keyword, semantic or hybrid retrieval and tappable source passages.',
              },
              {
                label: 'Memory & summaries',
                value:
                  'Local memories linked to source turns in a dedicated Memory Inspector, plus rolling conversation summaries.',
              },
              {
                label: 'Prompt Lab & A/B',
                value:
                  'Prompt Lab, saved templates, local prompt refinement, and side-by-side A/B model comparison.',
              },
              {
                label: 'Benchmarks',
                value:
                  'Built-in Inference Benchmark measuring tokens per second and TTFT on your phone, plus clipboard compatibility reports.',
              },
              {
                label: 'Voice',
                value:
                  'A SHA-256-verified Whisper bundle for on-device transcription. Text-to-speech uses the phone’s installed speech engine, or an optional on-device neural TTS model.',
              },
              {
                label: 'Network boundary',
                value:
                  'Strict Offline blocks non-loopback app-managed requests before they leave. It is an application-level boundary, not a device firewall.',
              },
              {
                label: 'Backups',
                value:
                  'Encrypted .pllm exports with AES-256-GCM and a PBKDF2-derived key, validated before a restore changes live data.',
              },
              {
                label: 'Licence',
                value:
                  'MIT for the app source. Models, fonts, skills and services keep their own licences and terms.',
              },
            ]}
          />
        </div>
      </section>

      <section className="section" aria-labelledby="feature-links">
        <div className="shell">
          <SectionHead
            eyebrow="Keep reading"
            title={
              <>
                <span className="display-muted">The claims,</span> with the
                evidence.
              </>
            }
            action={{ label: 'Open the docs', href: '/docs' }}
          />
          <RelatedGrid
            items={[
              {
                label: 'Docs',
                title: 'Install, models, Ollama and RAG',
                body: 'The short path from APK to your first private chat.',
                href: '/docs',
              },
              {
                label: 'Benchmarks',
                title: 'Measured tokens per second',
                body: 'One Pixel 10, five models, and an honest list of what is not measured.',
                href: '/benchmarks',
              },
              {
                label: 'Security',
                title: 'The boundary and its limits',
                body: 'What Strict Offline blocks, what loopback keeps open, and what leaves the app.',
                href: '/security',
              },
            ]}
          />
        </div>
      </section>

      <CtaBand version={version} />
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Docs                                                                */
/* ------------------------------------------------------------------ */

export function DocsPage() {
  return (
    <>
      <PageHero
        kicker="Documentation"
        muted="Local AI,"
        title=" without the mystery."
        lede="Everything between installing the app and your first private chat."
        trail={[{ name: 'Docs', path: '/docs' }]}
      >
        <div className="hero-actions center-row">
          <Link className="btn-glow" href="/docs/quickstart">
            <span>Quickstart</span>
          </Link>
          <Link className="btn-ghost" href="/faq">
            Read the FAQ
          </Link>
        </div>
      </PageHero>
      <section className="section docs">
        <div className="shell docs-layout">
          <DocsToc sections={DOCS_SECTIONS} />
          <article className="docs-body">
            <section id="install">
              <p className="eyebrow">01 · Install</p>
              <h2>Install the Android build.</h2>
              <p>
                Open <Link href="/download">Downloads</Link> and choose the
                build for your phone’s architecture. Most modern phones are
                arm64-v8a. Read the signing note for the release first:
                since v1.0.60 the APKs are production-signed, and on Android 7
                or 8 an older install needs a backup and reinstall.
              </p>
              <p>
                The full step-by-step, including checksum commands, is in the{' '}
                <Link href="/docs/quickstart">quickstart</Link>.
              </p>
            </section>

            <section id="models">
              <p className="eyebrow">02 · Models</p>
              <h2>Choose how the model runs.</h2>
              <h3>On-device GGUF models</h3>
              <p>
                GGUF models run on the phone through llama.cpp. First-run setup
                and the Model Store offer a hand-checked starter list (Qwen3,
                Gemma 3, Llama 3.2, Phi-4 mini, SmolLM2, SmolVLM and more).
                Each entry has its size, SHA-256 and licence pinned, and a
                download that differs is rejected. You can also import any GGUF
                file you already have.
              </p>
              <p>
                The starter list starts around 0.26 GB for SmolLM2 360M and
                reaches about 2.5 GB for the 4B models. The app’s own model
                descriptions suggest SmolLM2 for phones with about 2 GB of RAM,
                Gemma 3 1B for 4 GB or more, and the 1.7B–4B models for 6–8 GB.
                Those are guidance notes, not measured guarantees.
              </p>
              <h3>Reasoning models</h3>
              <p>
                Thinking models such as Qwen3 reason before they answer. A
                reply may use up to 1,536 tokens, thinking included, inside a
                4,096-token context. If a reply runs out while still thinking,
                the app says so under the reply.
              </p>
              <p>
                Only five models have measured speed on one phone. See{' '}
                <Link href="/benchmarks">benchmarks</Link> before assuming a
                larger model will be usable on your device.
              </p>
            </section>

            <section id="thinking">
              <p className="eyebrow">03 · Thinking views</p>
              <h2>Pick how reasoning looks.</h2>
              <p>
                <strong>Settings › Thinking &amp; tools display</strong> offers
                three choices. <em>Automatic</em> uses the calm view for chat
                and web search and the detailed view when agent tools are on.{' '}
                <em>Simple</em> always shows a moving headline, then “Show
                thinking”. <em>Detailed</em> always shows every thought and tool
                call on a rail.
              </p>
            </section>

            <section id="ollama">
              <p className="eyebrow">04 · Ollama</p>
              <h2>Connect Ollama.</h2>
              <p>
                Start Ollama on a machine you control, pull a model, then add
                the endpoint in <strong>Settings › Providers &amp; Ollama</strong>.
                Same-device loopback is normally:
              </p>
              <pre>
                <code>http://127.0.0.1:11434</code>
              </pre>
              <p>
                Test the connection before chatting. Only use a LAN endpoint
                when you trust the host and understand the network exposure.
                Ollama’s official installers target macOS, Windows and Linux;
                Android/Termux builds are community projects. The{' '}
                <Link href="/use-cases/ollama-android-client">
                  Ollama Android client guide
                </Link>{' '}
                covers the three practical setups.
              </p>
            </section>

            <section id="knowledge">
              <p className="eyebrow">05 · Documents</p>
              <h2>Work with your documents.</h2>
              <p>
                The Knowledge Base reads text PDFs, TXT, Markdown and CSV.
                Keyword retrieval works without an embedding model; semantic
                and hybrid retrieval need a compatible one. Answers cite the
                document, page and passage they came from.
              </p>
              <p>
                On-device OCR uses the bundled ML Kit Latin recognizer. The
                scanned-PDF path is implemented and unit tested, but it has not
                been verified on a physical phone. Files that cannot be read
                are reported, never silently accepted. Source chips show the
                passages given to the model, not proof that the model used
                them.
              </p>
            </section>

            <section id="voice">
              <p className="eyebrow">06 · Voice</p>
              <h2>Dictate or talk.</h2>
              <p>
                Tap the microphone in the composer to dictate. With the
                composer empty, the round voice button opens a hands-free
                conversation. Transcription uses a SHA-256-verified Whisper
                bundle that runs on the phone; text-to-speech uses your phone’s
                installed speech engine, which may have its own network
                behaviour.
              </p>
              <p>
                Whisper quality, voice barge-in and Bluetooth behaviour have
                not been verified on a physical phone in the current
                engineering notes. Try a short recording before relying on it
                for anything important.
              </p>
            </section>

            <section id="privacy">
              <p className="eyebrow">07 · Network boundary</p>
              <h2>Set the network boundary.</h2>
              <p>
                Strict Offline blocks app-managed requests to anything but your
                own device before Blorple makes them. Loopback stays
                available, so a local Ollama works. Hugging Face discovery, web
                search, GitHub skill installs, update checks and remote
                inference only use the network when you turn them on.
              </p>
              <p>
                This is an application-level boundary, not an OS firewall. A
                browser, email composer or package installer you hand an action
                to is outside Blorple’s transport. Read the{' '}
                <Link href="/security">security page</Link> for the full model.
              </p>
            </section>

            <section id="backup">
              <p className="eyebrow">08 · Backups</p>
              <h2>Back up what matters.</h2>
              <p>
                <code>.pllm</code> backups use password-derived authenticated
                encryption. Restore checks the archive before it changes any
                live data, and rolls back if a step fails. An OS or process kill
                during low-level file replacement still cannot provide a
                database-wide ACID guarantee, so keep an export you trust.
              </p>
            </section>

            <section id="evidence">
              <p className="eyebrow">Source of truth</p>
              <h2>Read the evidence.</h2>
              <ul className="link-list">
                <li>
                  <Link href="/changelog">
                    Release notes, version by version →
                  </Link>
                </li>
                <li>
                  <Link href="/benchmarks">Measured device speed →</Link>
                </li>
                <li>
                  <Link href="/security">Security model →</Link>
                </li>
                <li>
                  <a
                    href={`${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    Known limitations ↗
                  </a>
                </li>
                <li>
                  <a
                    href={`${GITHUB_REPO}/blob/main/SECURITY.md`}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    Security policy ↗
                  </a>
                </li>
                <li>
                  <a
                    href={`${GITHUB_REPO}/blob/main/CONTRIBUTING.md`}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    Contributor guide ↗
                  </a>
                </li>
              </ul>
            </section>
          </article>
        </div>
      </section>
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Quickstart                                                          */
/* ------------------------------------------------------------------ */

export function QuickstartPage() {
  return (
    <>
      <PageHero
        kicker="Quickstart"
        muted="From APK to first answer,"
        title=" without an account."
        lede="Pick the right APK, verify it, load a model and chat in airplane mode."
        trail={[
          { name: 'Docs', path: '/docs' },
          { name: 'Quickstart', path: '/docs/quickstart' },
        ]}
      />
      <section className="section">
        <div className="shell narrow">
          <Prose>
            <p>
              Since v1.0.60 the APKs on GitHub are signed with a Blorple
              production key. There is no Play Store listing, so Android will
              warn you about installing from an unknown source. On Android 9
              and newer the build installs as a normal update over older ones.
              On Android 7 and 8 you need to export a backup first, uninstall
              and restore.
            </p>

            <h2>What you need</h2>
            <ul>
              <li>An Android 7.0 (API 24) phone or newer.</li>
              <li>
                An arm64-v8a phone for on-device models. The x86_64 build runs
                in emulators and on x86 hardware; the armeabi-v7a build has no
                native model runtime and only works with remote servers,
                documents and OCR.
              </li>
              <li>
                Free storage for the app (about 54–160 MB, depending on the
                ABI) plus one model (0.26–2.5 GB).
              </li>
              <li>
                A temporary internet connection to download the APK and model.
                After that, chats can run entirely offline.
              </li>
            </ul>

            <h2>1. Download the right APK</h2>
            <p>
              Open <Link href="/download">Downloads</Link>. Most phones from
              the last few years are <strong>arm64-v8a</strong>. If you are
              unsure, check an app such as Device Info or run{' '}
              <code>adb shell getprop ro.product.cpu.abi</code> with USB
              debugging. The download page lists the size and full SHA-256 for
              every asset.
            </p>
            <div className="article-figure">
              <Phone
                src="model-store"
                alt="Blorple Model Store showing verified starter models with sizes and licences"
              />
              <span>The Model Store after first launch.</span>
            </div>

            <h2>2. Verify the checksum</h2>
            <p>
              Download <code>SHA256SUMS.txt</code> from the same release, then
              compare it with the file you downloaded. The full digest is also
              printed on the download page.
            </p>
            <pre>
              <code>{`# Windows PowerShell
Get-FileHash .\\app-arm64-v8a-release.apk -Algorithm SHA256

# macOS or Linux
shasum -a 256 app-arm64-v8a-release.apk`}</code>
            </pre>
            <p>
              If the digest does not match, delete the file and download it
              again. Do not install it.
            </p>

            <h2>3. Install the APK</h2>
            <p>
              Open the downloaded file. Android will ask permission for the app
              you used to open it (Files, Chrome, or another file manager) to
              install unknown apps. Allow it for that app only, install
              Blorple, then turn the permission back off if you do not
              need it.
            </p>
            <p>
              v1.0.60 and newer install as a normal update over older builds on
              Android 9 and newer, and keep your data. Releases up to v1.0.58
              were debug-signed, and v1.0.60 carries a signature rotation
              lineage from that certificate. Android 7 and 8 cannot read the
              lineage. If Android refuses the update there, export a{' '}
              <code>.pllm</code> backup (Settings, Chats &amp; Local Data),
              uninstall the old app, install the new build and restore. To
              check the signer, run <code>apksigner verify --print-certs</code>{' '}
              and compare the SHA-256 with the fingerprint in{' '}
              <a href="https://github.com/blorpleapp/blorple/blob/main/SECURITY.md">
                SECURITY.md
              </a>
              .
            </p>

            <h2>4. Pick a model that fits</h2>
            <p>
              On first launch, the setup sheet offers on-device llama.cpp
              models, a local Ollama server, an OpenAI-compatible server, and
              an import for a local <code>.gguf</code> file. For a first chat,
              choose a small model:
            </p>
            <ul>
              <li>
                <strong>SmolLM2 360M</strong>: about 0.26 GB, for phones with
                roughly 2 GB of RAM. The quickest way to see the app work.
              </li>
              <li>
                <strong>Qwen3 0.6B</strong>: about 0.38 GB, small and
                multilingual. The measured Pixel 10 median was 18.8 tok/s.
              </li>
              <li>
                <strong>Gemma 3 1B or Llama 3.2 1B</strong>: about 0.77 GB,
                better writing. The app suggests 4 GB of RAM or more.
              </li>
              <li>
                <strong>Qwen3 1.7B</strong>: about 1.1 GB, a step up in
                reasoning. The app suggests 6 GB; the Pixel 10 median was 14.9
                tok/s.
              </li>
            </ul>
            <p>
              The 3B and 4B models are 2–2.5 GB and want 6–8 GB of RAM. They
              have not been speed-tested by the project, so install one only
              if you accept that.
            </p>

            <h2>5. Start your first chat</h2>
            <p>
              Wait for the model to finish downloading and verifying, then open
              a new chat. Ask something short. The first reply is slower
              because the model is loading; later replies reuse the warm model.
              A reasoning model may show a thinking rail before the answer.
            </p>
            <div className="article-figure">
              <Phone
                src="new-chat-bloom"
                alt="Blorple new chat screen with a serif greeting and three starter prompts"
              />
              <span>A new chat, with the model already on the phone.</span>
            </div>

            <h2>6. Prove it is offline</h2>
            <p>
              Turn on airplane mode, disable Wi-Fi, and send another message.
              A local model keeps answering. You can also enable{' '}
              <strong>Strict Offline</strong> in Settings: it blocks
              non-loopback app traffic before the request is made. Loopback
              stays open so a local Ollama server still works.
            </p>
            <p>
              Things that will stop working offline: model downloads, Hugging
              Face search, web search, GitHub skill installs and update
              checks. Those are separate, visible actions, not background
              traffic.
            </p>

            <h2>Troubleshooting</h2>
            <h3>The app closes or the model will not load</h3>
            <p>
              The model may be too large for available RAM. Close other apps,
              try a smaller quantization (Q4_K_M is the starter default), or
              choose a smaller model. The 4,096-token context also uses memory;
              low-RAM phones are the least tested case.
            </p>
            <h3>The download keeps failing</h3>
            <p>
              Downloads need huggingface.co (or the Cactus catalog for legacy
              bundles). A killed app can leave a partial file; retry and it
              resumes. Starter downloads are checked against a pinned size and
              SHA-256 before install.
            </p>
            <h3>Answers stop mid-thought</h3>
            <p>
              Reasoning models can use the whole 1,536-token reply budget while
              thinking. The app says so under the reply. Ask a narrower
              question or switch to a non-reasoning model.
            </p>
            <h3>Ollama will not connect</h3>
            <p>
              Check that the server is running, the host and port are reachable
              from the phone, and the endpoint is HTTP or HTTPS as configured.
              Test the connection in Settings before sending a prompt. See the{' '}
              <Link href="/use-cases/ollama-android-client">
                Ollama Android guide
              </Link>
              .
            </p>

            <h2>Where your data lives</h2>
            <p>
              Chats, settings, imported documents, indexes, memories and notes
              are stored in the app sandbox on the phone. API keys use platform
              secure storage. Backups are encrypted <code>.pllm</code> files
              you create and choose where to save. There is no Blorple
              account and no developer-hosted copy of your chats.
            </p>
          </Prose>
        </div>
      </section>
      <CtaBand
        title="Free and open source."
        body="Every build and its checksum are on the download page."
        version={getLatestVersion()}
      />
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Download                                                            */
/* ------------------------------------------------------------------ */

export function DownloadPage() {
  const latest = getLatestApkRelease();
  const releases = browserReleases();
  const version = latest?.tag_name ?? `v${APP_VERSION}`;
  const apks = (latest?.assets ?? []).filter((asset) =>
    /\.apk$/i.test(asset.name)
  );
  const arm64 =
    apks.find((asset) => /arm64/i.test(asset.name)) ??
    (latest ? universalAPK(latest) : null);
  const armv7 = apks.find((asset) => /armeabi/i.test(asset.name));
  const x86 = apks.find((asset) => /x86_64/i.test(asset.name));
  const sums = (latest?.assets ?? []).find((asset) =>
    /sha256/i.test(asset.name)
  );

  return (
    <>
      <PageHero
        kicker="Download"
        muted="The current build,"
        title=" and every build before it."
        lede={`Blorple ${version.replace(
          /^v/,
          ''
        )} for Android. Free, MIT licensed, no account. Pick the ABI that matches your phone.`}
        trail={[{ name: 'Download', path: DOWNLOAD_PATH }]}
      >
        <div className="pill-row">
          <span className="pill">{version}</span>
          <span className="pill">{ANDROID_MIN}+</span>
          <span className="pill">No account</span>
          <span className="pill">No ads</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <p className="muted-note" style={{ maxWidth: 680 }}>
            GitHub release APKs are signed with the Blorple production key
            used since v1.0.60. On Android 9+, updates install directly over
            older builds and keep your data; on Android 7 and 8, export a
            backup, uninstall, install this build and restore. Verify the SHA-256
            before installing.
          </p>

          <div className="download-primary">
            <div className="download-panel primary">
              <p className="eyebrow">Recommended</p>
              <h2>arm64-v8a</h2>
              <p className="muted-note">
                Most Android phones from the last several years. Includes the
                llama.cpp and Cactus runtimes for on-device models.
              </p>
              <span className="asset-name">
                {arm64?.name ?? 'No arm64 APK in this release'}
              </span>
              {arm64 ? (
                <>
                  <span className="muted-note">
                    {formatBytes(arm64.size)} · {version}
                  </span>
                  <code className="asset-digest">{arm64.digest}</code>
                  <a
                    className="btn-glow"
                    href={arm64.browser_download_url}
                    rel="noopener noreferrer"
                  >
                    <span>Download arm64 APK</span>
                  </a>
                </>
              ) : (
                <Link className="btn-glow" href={GITHUB_REPO}>
                  <span>Open GitHub releases</span>
                </Link>
              )}
              <p className="muted-note" style={{ marginTop: 14 }}>
                Not sure? Check <code>ro.product.cpu.abi</code> or a device-info
                app. If it says arm64-v8a, this is the build.
              </p>
            </div>

            <div className="download-panel">
              <p className="eyebrow">Other builds</p>
              <h2>Pick by architecture</h2>
              <ul>
                <li>
                  <strong>armeabi-v7a</strong>: older 32-bit phones. No native
                  model runtime: use Ollama or another server, documents and
                  OCR.
                </li>
                <li>
                  <strong>x86_64</strong>: Android emulators and x86 devices.
                  Includes llama.cpp; it was tested on an Android 14 emulator
                  at about 12 tok/s on a desktop CPU.
                </li>
              </ul>
              <div className="download-links">
                {armv7 ? (
                  <a
                    className="btn-outline small"
                    href={armv7.browser_download_url}
                    rel="noopener noreferrer"
                  >
                    ARMv7 · {formatBytes(armv7.size)}
                  </a>
                ) : null}
                {x86 ? (
                  <a
                    className="btn-outline small"
                    href={x86.browser_download_url}
                    rel="noopener noreferrer"
                  >
                    x86_64 · {formatBytes(x86.size)}
                  </a>
                ) : null}
                {sums ? (
                  <a
                    className="btn-outline small"
                    href={sums.browser_download_url}
                    rel="noopener noreferrer"
                  >
                    SHA256SUMS.txt
                  </a>
                ) : null}
              </div>
              <p className="muted-note" style={{ marginTop: 16 }}>
                Published {latest ? formatDateUTC(latest.published_at) : 'soon'}.
                Every previous release is below. Track GitHub APKs in{' '}
                <a
                  href={`${GITHUB_REPO}/blob/main/obtainium.json`}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  Obtainium ↗
                </a>
                .
              </p>
            </div>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Install"
              title={
                <>
                  <span className="display-muted">Five steps,</span> no account.
                </>
              }
              action={{ label: 'Full quickstart', href: '/docs/quickstart' }}
            />
            <ol className="step-list">
              <li>
                <strong>Download the APK and SHA256SUMS.txt.</strong>
                Use the same release for both. The download page prints the
                full digest for every asset.
              </li>
              <li>
                <strong>Verify the file.</strong>
                On Windows, run{' '}
                <code>Get-FileHash .\app-arm64-v8a-release.apk -Algorithm SHA256</code>.
                On macOS or Linux, run{' '}
                <code>shasum -a 256 app-arm64-v8a-release.apk</code>. If it
                differs, delete the file and download again.
              </li>
              <li>
                <strong>Allow installs for your file manager.</strong>
                Android asks which app may install unknown apps. Grant it for
                the file manager or browser you used, then install. Turn the
                permission back off afterwards if you do not need it.
              </li>
              <li>
                <strong>Open the app and pick a small model.</strong>
                SmolLM2 360M or Qwen3 0.6B are the safest first downloads.
                Larger models need more RAM and have not all been speed-tested.
              </li>
              <li>
                <strong>Turn on airplane mode and chat.</strong>
                A local model keeps answering with no network. Strict Offline
                makes the boundary explicit for every app-managed request.
              </li>
            </ol>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Compatibility"
              title={
                <>
                  <span className="display-muted">What each build</span> can do.
                </>
              }
            />
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">Build</th>
                    <th scope="col">On-device llama.cpp</th>
                    <th scope="col">Legacy Cactus</th>
                    <th scope="col">Remote servers</th>
                    <th scope="col">Best for</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">arm64-v8a</th>
                    <td className="yes">Yes</td>
                    <td className="yes">Yes</td>
                    <td className="yes">Yes</td>
                    <td>Most modern phones; the recommended build.</td>
                  </tr>
                  <tr>
                    <th scope="row">x86_64</th>
                    <td className="yes">Yes</td>
                    <td className="no">No</td>
                    <td className="yes">Yes</td>
                    <td>Android emulators and x86 hardware.</td>
                  </tr>
                  <tr>
                    <th scope="row">armeabi-v7a</th>
                    <td className="no">No</td>
                    <td className="no">No</td>
                    <td className="yes">Yes</td>
                    <td>
                      Older 32-bit phones that only need remote models,
                      documents and OCR.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
            <p className="muted-note" style={{ marginTop: 14 }}>
              Minimum: {ANDROID_MIN}. GPU acceleration is off by default: the
              Android Vulkan backend is experimental, and CPU is the thermally
              safer choice. The 4,096-token context costs memory; low-RAM
              phones are the least tested case.
            </p>
          </div>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="All releases"
              title={
                <>
                  <span className="display-muted">Every published</span> APK and
                  checksum.
                </>
              }
              body="Release notes come straight from GitHub."
            />
            <ReleaseBrowser releases={releases} />
            <p className="muted-note" style={{ marginTop: 24 }}>
              Prefer GitHub?{' '}
              <a
                href={`${GITHUB_REPO}/releases`}
                target="_blank"
                rel="noopener noreferrer"
              >
                Open the releases page ↗
              </a>
            </p>
          </div>
        </div>
      </section>
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Changelog                                                           */
/* ------------------------------------------------------------------ */

export function ChangelogPage() {
  const releases = browserReleases();
  return (
    <>
      <PageHero
        kicker="Changelog"
        muted="What changed,"
        title=" release by release."
        lede="Every published version, newest first."
        trail={[{ name: 'Changelog', path: '/changelog' }]}
      />
      <section className="section-tight">
        <div className="shell narrow">
          <ReleaseBrowser releases={releases} variant="timeline" />
          <p className="muted-note" style={{ marginTop: 28 }}>
            Looking for a download?{' '}
            <Link href="/download">Open the download page</Link>.
          </p>
        </div>
      </section>
    </>
  );
}
