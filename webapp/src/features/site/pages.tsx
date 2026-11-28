'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import {
  assetKind,
  fetchReleases,
  formatBytes,
  formatDate,
  renderMarkdown,
  type ReleaseAsset,
  type ReleaseInfo,
} from '../marketing/releases-data';
import {
  DOCS_SECTIONS,
  FEATURE_GRID,
  FEATURE_SECTIONS,
  GITHUB_REPO,
  SCREENS,
  STATS,
  VIDEOS,
} from './data';
import { FluidCard } from './fluid-card';
import { HandHero } from './hand-hero';
import { LogoMarquee } from './logo-marquee';

/* ------------------------------------------------------------------ */
/* Release cache shared by the shell and the release pages             */
/* ------------------------------------------------------------------ */

let releaseCache: ReleaseInfo[] | null = null;
let releasePromise: Promise<ReleaseInfo[]> | null = null;

export function getReleases(): Promise<ReleaseInfo[]> {
  if (releaseCache) return Promise.resolve(releaseCache);
  releasePromise ??= fetchReleases().then((list) => {
    releaseCache = list;
    return list;
  });
  return releasePromise;
}

function useReleases(): ReleaseInfo[] | null {
  const [releases, setReleases] = useState<ReleaseInfo[] | null>(releaseCache);
  useEffect(() => {
    if (!releases) void getReleases().then(setReleases);
  }, [releases]);
  return releases;
}

/* ------------------------------------------------------------------ */
/* Shared pieces                                                       */
/* ------------------------------------------------------------------ */

function PageHero({
  kicker,
  title,
  muted,
  lede,
  children,
}: {
  kicker: string;
  title: string;
  muted?: string;
  lede: string;
  children?: React.ReactNode;
}) {
  return (
    <section className="page-hero">
      <div className="shell narrow center">
        <p className="eyebrow">{kicker}</p>
        <h1 className="display">
          {muted ? <span className="display-muted">{muted}</span> : null}
          {title}
        </h1>
        <p className="lede">{lede}</p>
        {children}
      </div>
    </section>
  );
}

/** A muted looping demo that plays only on screen and never under reduced motion. */
function LoopVideo({ name, label }: { name: string; label: string }) {
  const ref = useRef<HTMLVideoElement>(null);
  const [reduced, setReduced] = useState(false);

  useEffect(() => {
    const media = window.matchMedia('(prefers-reduced-motion: reduce)');
    setReduced(media.matches);
    const video = ref.current;
    if (!video || media.matches) return;
    const observer = new IntersectionObserver(([entry]) => {
      if (entry.isIntersecting) void video.play().catch(() => {});
      else video.pause();
    });
    observer.observe(video);
    return () => observer.disconnect();
  }, []);

  return (
    <video
      ref={ref}
      src={`/pocketllm-website/video/${name}.mp4`}
      poster={`/pocketllm-website/video/${name}-poster.webp`}
      muted
      loop
      playsInline
      preload="none"
      controls={reduced}
      aria-label={label}
    />
  );
}

function Phone({ src, alt, eager }: { src: string; alt: string; eager?: boolean }) {
  return (
    <div className="phone">
      <img
        src={`/pocketllm-website/screens/${src}.webp`}
        alt={alt}
        width={540}
        height={1142}
        loading={eager ? 'eager' : 'lazy'}
        decoding="async"
      />
    </div>
  );
}

/** "arm64 build · 153 MB": which file the Download button gives, and how big it is. */
export function apkLabel(asset: ReleaseAsset): string {
  const abi = asset.name.toLowerCase().match(/arm64-v8a|armeabi-v7a|x86_64/)?.[0];
  const kind = !abi ? 'universal build' : abi === 'arm64-v8a' ? 'arm64 build' : `${abi} build`;
  return `${kind} · ${formatBytes(asset.size)}`;
}

/**
 * Under every download button: what the button downloads, and a way out for
 * phones it is not right for (older 32-bit phones need another build).
 */
function DownloadNote({ note, version }: { note?: string; version?: string }) {
  return (
    <p className="download-note">
      {version ? (
        <>
          <span className="dot" aria-hidden="true" />
          {version}
          {note ? ` · ${note}` : ''}
          <span aria-hidden="true"> · </span>
        </>
      ) : null}
      <a href="#/releases">Older phone? See all downloads</a>
    </p>
  );
}

function DownloadButton({ href, label = 'Download for Android' }: { href?: string; label?: string }) {
  return (
    <a className="btn-glow" href={href ?? '#/releases'}>
      <span>{label}</span>
    </a>
  );
}

/* ------------------------------------------------------------------ */
/* Home                                                                */
/* ------------------------------------------------------------------ */

export function HomePage({
  apkUrl,
  apkNote,
  version,
}: {
  apkUrl?: string;
  apkNote?: string;
  version?: string;
}) {
  return (
    <>
      <section className="hero hero-hands">
        <HandHero className="hands-stage" />
        <div className="hero-copy">
          <h1 className="hero-title">
            <span className="display-muted">Private AI that lives</span>
            in your pocket.
          </h1>
          <p className="hero-lede">
            PocketLLM Lite runs open models on your Android phone. No account,
            no cloud required. Nothing leaves the device unless you choose a
            server.
          </p>
          <div className="hero-actions">
            <DownloadButton href={apkUrl} />
            <a className="btn-ghost" href="#/features">
              See what&apos;s inside
            </a>
          </div>
          <DownloadNote note={apkNote} version={version} />
        </div>
        <LogoMarquee />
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
            <img src="/logo.png" alt="" width={36} height={36} />
            <strong>PocketLLM Lite</strong>
            <span>Open source, MIT licensed</span>
          </div>
        </div>
      </section>

      <section className="section stats-section" aria-label="PocketLLM Lite in numbers">
        <div className="shell">
          <div className="stats-grid">
            {STATS.map((stat) => (
              <FluidCard key={stat.tone} {...stat} />
            ))}
          </div>
        </div>
      </section>

      <section className="section screens" id="screens" aria-labelledby="screens-title">
        <div className="shell narrow center">
          <p className="eyebrow">New in 1.0.48</p>
          <h2 className="display-sm" id="screens-title">
            <span className="display-muted">See it on</span> a real phone.
          </h2>
          <p className="lede">
            Every screenshot is a capture from a Pixel 10 running a model on the
            phone itself. No mock-ups.
          </p>
        </div>
        <div className="screens-rail" role="list">
          {SCREENS.map((screen) => (
            <figure className="screen-card" role="listitem" key={screen.src}>
              <Phone src={screen.src} alt={`${screen.title}: ${screen.body}`} />
              <figcaption>
                <strong>{screen.title}</strong>
                <span>{screen.body}</span>
              </figcaption>
            </figure>
          ))}
        </div>
      </section>

      <section className="section" aria-labelledby="features-title">
        <div className="shell">
          <div className="split-head">
            <h2 className="display-sm" id="features-title">
              <span className="display-muted">A proper workspace,</span> not a
              magic button.
            </h2>
            <a className="text-link" href="#/features">
              All features →
            </a>
          </div>
          <div className="hairline-grid">
            {FEATURE_GRID.map((item, i) => (
              <article className="hairline-cell reveal" key={item.title}>
                <span className="cell-no">{String(i + 1).padStart(2, '0')}</span>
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
              <span className="display-muted">In motion.</span> Recorded on
              the phone.
            </h2>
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

      <CtaBand apkUrl={apkUrl} apkNote={apkNote} version={version} />
    </>
  );
}

function CtaBand({
  apkUrl,
  apkNote,
  version,
}: {
  apkUrl?: string;
  apkNote?: string;
  version?: string;
}) {
  return (
    <section className="section cta-band" aria-labelledby="cta-title">
      <div className="shell narrow center">
        <h2 className="display-sm" id="cta-title">
          <span className="display-muted">Ready when you are.</span> Free and
          open source.
        </h2>
        <p className="lede">
          Install the APK, pick a small model, and start a chat that never needs
          the internet.
        </p>
        <div className="hero-actions center-row">
          <DownloadButton href={apkUrl} />
          <a className="btn-ghost" href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
            Star on GitHub ↗
          </a>
        </div>
        <DownloadNote note={apkNote} version={version} />
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ */
/* Features                                                            */
/* ------------------------------------------------------------------ */

export function FeaturesPage({
  apkUrl,
  apkNote,
  version,
}: {
  apkUrl?: string;
  apkNote?: string;
  version?: string;
}) {
  return (
    <>
      <PageHero
        kicker="Features"
        muted="Everything a private assistant needs,"
        title=" nothing it doesn't."
        lede="A local model runtime, readable reasoning, documents, personas, tools and voice, in one calm Android app."
      />
      <div className="feature-stack">
        {FEATURE_SECTIONS.map((section, i) => (
          <section className={`feature-row section${i % 2 ? ' flip' : ''}`} id={section.id} key={section.id}>
            <div className="shell feature-row-inner">
              <div className="feature-copy reveal">
                <p className="eyebrow">{section.kicker}</p>
                <h2 className="display-sm">{section.title}</h2>
                {section.body.map((p) => (
                  <p key={p.slice(0, 24)}>{p}</p>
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
      <section className="section">
        <div className="shell">
          <div className="hairline-grid">
            {FEATURE_GRID.map((item, i) => (
              <article className="hairline-cell reveal" key={item.title}>
                <span className="cell-no">{String(i + 1).padStart(2, '0')}</span>
                <h3>{item.title}</h3>
                <p>{item.body}</p>
              </article>
            ))}
          </div>
        </div>
      </section>
      <CtaBand apkUrl={apkUrl} apkNote={apkNote} version={version} />
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Docs                                                                */
/* ------------------------------------------------------------------ */

export function DocsPage() {
  const [active, setActive] = useState(DOCS_SECTIONS[0].id);

  useEffect(() => {
    const observer = new IntersectionObserver(
      (entries) => {
        const top = entries
          .filter((e) => e.isIntersecting)
          .sort((a, b) => a.boundingClientRect.top - b.boundingClientRect.top)[0];
        if (top) setActive(top.target.id);
      },
      { rootMargin: '-20% 0px -65% 0px' }
    );
    DOCS_SECTIONS.forEach((s) => {
      const el = document.getElementById(s.id);
      if (el) observer.observe(el);
    });
    return () => observer.disconnect();
  }, []);

  const jump = (e: React.MouseEvent<HTMLAnchorElement>, id: string) => {
    e.preventDefault();
    document.getElementById(id)?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  return (
    <>
      <PageHero
        kicker="Documentation"
        muted="Local AI,"
        title=" without the mystery."
        lede="The short path from install to your first private chat. The repository documents stay the source of truth for exact limits."
      />
      <section className="section docs">
        <div className="shell docs-layout">
          <nav className="docs-nav" aria-label="Documentation sections">
            {DOCS_SECTIONS.map((s) => (
              <a
                key={s.id}
                href={`#/docs?${s.id}`}
                className={active === s.id ? 'is-active' : undefined}
                aria-current={active === s.id ? 'location' : undefined}
                onClick={(e) => jump(e, s.id)}
              >
                {s.label}
              </a>
            ))}
          </nav>
          <article className="docs-body">
            <section id="install">
              <p className="eyebrow">01 · Install</p>
              <h2>Install the Android build.</h2>
              <p>
                Open <a href="#/releases">Downloads</a> and choose the universal
                APK if you are unsure about your phone&apos;s architecture. Read the
                signing note for that release first: engineering pre-releases may
                be debug-signed, which can require uninstalling a build signed
                with a different key.
              </p>
            </section>
            <section id="models">
              <p className="eyebrow">02 · Models</p>
              <h2>Choose how the model runs.</h2>
              <h3>On-device GGUF models</h3>
              <p>
                GGUF models run on the phone through llama.cpp. First-run setup
                and the Model Store offer a hand-checked starter list (Qwen3,
                Gemma 3, Llama 3.2, Phi-4 mini, SmolLM2 and more). Each entry has
                its size, SHA-256 and licence pinned, and a download that differs
                is rejected. You can also import any GGUF file you already have.
              </p>
              <p>
                Speed has been measured on a Pixel 10 for five models; see{' '}
                <a href={`${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`} target="_blank" rel="noopener noreferrer">
                  device compatibility
                </a>
                . On other phones, start with a small model such as Qwen3 0.6B.
              </p>
              <h3>Reasoning models</h3>
              <p>
                Thinking models such as Qwen3 reason before they answer. A reply
                may use up to 1,536 tokens, thinking included, inside a 4,096
                token context. If a reply runs out while still thinking, the app
                says so under the reply.
              </p>
            </section>
            <section id="thinking">
              <p className="eyebrow">03 · Thinking views</p>
              <h2>Pick how reasoning looks.</h2>
              <p>
                <strong>Settings › Thinking &amp; tools display</strong> offers
                three choices. <em>Automatic</em> uses the calm view for chat and
                web search and the detailed view when agent tools are on.{' '}
                <em>Simple</em> always shows a moving headline, then “Show
                thinking”. <em>Detailed</em> always shows every thought and tool
                call on a rail.
              </p>
            </section>
            <section id="ollama">
              <p className="eyebrow">04 · Ollama</p>
              <h2>Connect Ollama.</h2>
              <p>
                Start Ollama on a machine you control, pull a model, then add the
                endpoint in <strong>Settings › Providers &amp; Ollama</strong>.
                Same-device loopback is normally:
              </p>
              <pre>
                <code>http://127.0.0.1:11434</code>
              </pre>
              <p>
                Test the connection before chatting. Only use a LAN endpoint when
                you trust the host and understand the network exposure.
              </p>
            </section>
            <section id="knowledge">
              <p className="eyebrow">05 · Documents</p>
              <h2>Work with your documents.</h2>
              <p>
                The Knowledge Base reads text PDFs, TXT, Markdown and CSV. Keyword
                retrieval works without an embedding model; semantic and hybrid
                retrieval need a compatible one. Answers cite the document, page
                and passage they came from.
              </p>
              <p>
                Scanned PDFs are read with on-device OCR (Latin script), up to 60
                pages per document. Files that cannot be read are reported, never
                silently accepted.
              </p>
            </section>
            <section id="voice">
              <p className="eyebrow">06 · Voice</p>
              <h2>Dictate or talk.</h2>
              <p>
                Tap the microphone in the composer to dictate; your words appear
                as you speak. With the composer empty, the round voice button
                opens a hands-free conversation. Recognition and speech use your
                phone&apos;s own services, so offline behaviour depends on the
                installed speech packs.
              </p>
            </section>
            <section id="privacy">
              <p className="eyebrow">07 · Network boundary</p>
              <h2>Set the network boundary.</h2>
              <p>
                Strict Offline blocks app-managed requests to anything but your
                own device before PocketLLM makes them. Loopback stays available
                so a local Ollama works. Hugging Face discovery, web search,
                GitHub skill installs, update checks and remote inference only
                use the network when you turn them on.
              </p>
            </section>
            <section id="backup">
              <p className="eyebrow">08 · Backups</p>
              <h2>Back up what matters.</h2>
              <p>
                <code>.pllm</code> backups use password-derived authenticated
                encryption. Restore checks the archive before it changes any live
                data, and rolls back if a step fails.
              </p>
            </section>
            <section id="evidence">
              <p className="eyebrow">Source of truth</p>
              <h2>Read the evidence.</h2>
              <ul className="link-list">
                <li>
                  <a href={`${GITHUB_REPO}/blob/main/docs/WHATS_NEW_1_0_48.md`} target="_blank" rel="noopener noreferrer">
                    What&apos;s new in 1.0.44–1.0.48 ↗
                  </a>
                </li>
                <li>
                  <a href={`${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`} target="_blank" rel="noopener noreferrer">
                    Known limitations ↗
                  </a>
                </li>
                <li>
                  <a href={`${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`} target="_blank" rel="noopener noreferrer">
                    Device compatibility ↗
                  </a>
                </li>
                <li>
                  <a href={`${GITHUB_REPO}/blob/main/SECURITY.md`} target="_blank" rel="noopener noreferrer">
                    Security policy ↗
                  </a>
                </li>
                <li>
                  <a href={`${GITHUB_REPO}/blob/main/CONTRIBUTING.md`} target="_blank" rel="noopener noreferrer">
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
/* Releases                                                            */
/* ------------------------------------------------------------------ */

export function ReleasesPage() {
  const releases = useReleases();
  const [search, setSearch] = useState('');
  const filtered = useMemo(() => {
    if (!releases) return null;
    const value = search.trim().toLowerCase();
    if (!value) return releases;
    return releases.filter((r) => `${r.tag_name} ${r.name ?? ''}`.toLowerCase().includes(value));
  }, [releases, search]);

  return (
    <>
      <PageHero
        kicker="Downloads"
        muted="Current builds."
        title=" Older versions too."
        lede="Every published GitHub release, with its APKs, sizes and checksums."
      >
        <div className="search-row">
          <input
            type="search"
            placeholder="Search a version…"
            aria-label="Search releases"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            maxLength={60}
          />
          <span className="muted-note">
            {releases ? `${releases.length} release${releases.length === 1 ? '' : 's'}` : 'Loading…'}
          </span>
        </div>
      </PageHero>
      <section className="section-tight">
        <div className="shell">
          <div className="abi-grid">
            <div>
              <strong>Universal</strong>
              <span>The safest choice when you are unsure. Larger, works everywhere.</span>
            </div>
            <div>
              <strong>arm64-v8a</strong>
              <span>Most modern phones. Usually the smallest download.</span>
            </div>
            <div>
              <strong>armeabi-v7a · x86_64</strong>
              <span>Older 32-bit phones, or emulators and x86 hardware.</span>
            </div>
          </div>
          <div className="release-list">
            {!filtered ? (
              <p className="load-state">Loading releases…</p>
            ) : filtered.length === 0 ? (
              <p className="load-state">No releases match “{search}”.</p>
            ) : (
              filtered.map((release) => <ReleaseCard key={release.tag_name} release={release} />)
            )}
          </div>
        </div>
      </section>
    </>
  );
}

function ReleaseCard({ release }: { release: ReleaseInfo }) {
  return (
    <article className="release-card">
      <header>
        <div>
          <span className={`badge${release.prerelease ? '' : ' stable'}`}>
            {release.prerelease ? 'Pre-release' : 'Stable'}
          </span>
          <h2>{release.tag_name}</h2>
          <p className="muted-note">
            {release.name || release.tag_name} · {formatDate(release.published_at)}
          </p>
        </div>
        <a className="btn-outline" href={release.html_url} target="_blank" rel="noopener noreferrer">
          On GitHub ↗
        </a>
      </header>
      {/* renderMarkdown escapes the release body before adding markup. */}
      <div
        className="release-notes"
        dangerouslySetInnerHTML={{ __html: renderMarkdown(release.body || 'No release notes supplied.') }}
      />
      {release.assets?.length ? (
        <div className="asset-list">
          {release.assets.map((asset) => (
            <AssetRow key={asset.name} asset={asset} />
          ))}
        </div>
      ) : (
        <p className="muted-note">No downloads are attached to this release.</p>
      )}
    </article>
  );
}

function AssetRow({ asset }: { asset: ReleaseAsset }) {
  const digest = asset.digest ? ` · ${asset.digest.replace('sha256:', 'SHA-256 ').slice(0, 22)}…` : '';
  return (
    <div className="asset-row">
      <div>
        <span className="asset-name" title={asset.name}>
          {asset.name}
        </span>
        <span className="muted-note">
          {assetKind(asset.name)} · {formatBytes(asset.size)}
          {digest}
        </span>
      </div>
      <a className="btn-outline small" href={asset.browser_download_url} rel="noopener noreferrer">
        Download
      </a>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Changelog                                                           */
/* ------------------------------------------------------------------ */

export function ChangelogPage() {
  const releases = useReleases();
  const [search, setSearch] = useState('');
  const value = search.trim().toLowerCase();
  const items = (releases ?? []).filter(
    (r) => !value || `${r.tag_name} ${r.name ?? ''} ${r.body ?? ''}`.toLowerCase().includes(value)
  );

  return (
    <>
      <PageHero
        kicker="Changelog"
        muted="What changed,"
        title=" release by release."
        lede="Notes from every published release, newest first."
      >
        <div className="search-row">
          <input
            type="search"
            placeholder="Search the history…"
            aria-label="Search the changelog"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            maxLength={60}
          />
        </div>
      </PageHero>
      <section className="section-tight">
        <div className="shell narrow">
          {!releases ? (
            <p className="load-state">Loading the history…</p>
          ) : items.length === 0 ? (
            <p className="load-state">Nothing matches “{search}”.</p>
          ) : (
            <ol className="timeline">
              {items.map((release) => (
                <li key={release.tag_name}>
                  <div className="timeline-meta">
                    <strong>{release.tag_name}</strong>
                    <span>{formatDate(release.published_at)}</span>
                  </div>
                  <div
                    className="release-notes"
                    dangerouslySetInnerHTML={{ __html: renderMarkdown(release.body || 'No notes.') }}
                  />
                </li>
              ))}
            </ol>
          )}
        </div>
      </section>
    </>
  );
}

/* ------------------------------------------------------------------ */
/* Legal                                                               */
/* ------------------------------------------------------------------ */

/** Repo-owned static legal HTML (legal-content.ts), never user input. */
export function LegalPage({ html }: { html: string }) {
  return (
    <section className="section legal">
      <div className="shell narrow" dangerouslySetInnerHTML={{ __html: html }} />
    </section>
  );
}

/* ------------------------------------------------------------------ */
/* Web app: coming soon                                                */
/* ------------------------------------------------------------------ */

export function ComingSoonPage({ apkUrl }: { apkUrl?: string }) {
  return (
    <section className="coming-soon">
      <div className="shell narrow center">
        <div className="soon-card">
          <FluidCard
            value="Soon"
            body="The PocketLLM web app is being rebuilt. Until it is ready, the full experience lives in the Android app."
            tone="blue"
          />
        </div>
        <p className="eyebrow">Web app</p>
        <h1 className="display">
          <span className="display-muted">Chat in the browser is</span>
          coming soon.
        </h1>
        <p className="lede">
          We are not offering the web chat yet. Everything on this page, from
          local models to documents and voice, already works on Android.
        </p>
        <div className="hero-actions center-row">
          <DownloadButton href={apkUrl} />
          <a className="btn-ghost" href="#/">
            Back to home
          </a>
        </div>
      </div>
    </section>
  );
}
