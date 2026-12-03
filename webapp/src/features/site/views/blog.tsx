import Link from 'next/link';
import type { ReactNode } from 'react';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  KNOWN_LIMITATIONS_URL,
  SECURITY_URL,
} from '../config';
import { ArticleShare, ArticleToc } from '../article-chrome';
import { BlogBrowser } from '../blog-browser';
import { BLOG_POSTS } from '../blog-posts';
import {
  BreadcrumbNav,
  CtaBand,
  FaqList,
  KeyValueTable,
  Prose,
  RelatedGrid,
  SectionHead,
  Sources,
} from '../page-parts';
import {
  JsonLd,
  articleSchema,
  breadcrumbs,
  faqPage,
  webPageSchema,
} from '../structured-data';
import { getLatestVersion } from '../releases-server';
import { SITE_PAGES } from '../routes';

// Newest first; posts published the same day keep their order in BLOG_POSTS.
const POSTS = Object.keys(BLOG_POSTS)
  .map((path) => {
    const page = SITE_PAGES.find((candidate) => candidate.path === path);
    if (!page) throw new Error(`Unknown blog route: ${path}`);
    return page;
  })
  .sort((a, b) => (b.publishedTime ?? '').localeCompare(a.publishedTime ?? ''));

function formatDate(date?: string): string {
  if (!date) return CONTENT_UPDATED;
  return new Date(`${date}T00:00:00.000Z`).toLocaleDateString('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    timeZone: 'UTC',
  });
}

function pickContinuePosts(currentPath: string, preferredPaths?: string[]) {
  const byPath = new Map(POSTS.map((post) => [post.path, post]));
  const picked = (preferredPaths ?? [])
    .map((p) => byPath.get(p))
    .filter((p): p is (typeof POSTS)[number] => Boolean(p && p.path !== currentPath));

  if (picked.length < 4) {
    const startIdx = POSTS.findIndex((p) => p.path === currentPath);
    for (let i = 1; i <= POSTS.length && picked.length < 4; i++) {
      const candidate = POSTS[(Math.max(startIdx, 0) + i) % POSTS.length];
      if (
        candidate.path !== currentPath &&
        !picked.some((existing) => existing.path === candidate.path)
      ) {
        picked.push(candidate);
      }
    }
  }
  return picked.slice(0, 4);
}

function BlogArticle({
  path,
  kicker,
  muted,
  title,
  breadcrumb,
  lede,
  published,
  schemaTitle,
  schemaDescription,
  sources,
  relatedPaths,
  ctaTitle,
  ctaBody,
  children,
}: {
  path: string;
  kicker: string;
  muted?: string;
  title: string;
  breadcrumb: string;
  lede: string;
  published: string;
  schemaTitle: string;
  schemaDescription: string;
  sources?: { label: string; href: string }[];
  relatedPaths?: string[];
  ctaTitle: string;
  ctaBody: string;
  children: ReactNode;
}) {
  const version = getLatestVersion();
  const readTime = BLOG_POSTS[path]?.minutes ?? 6;
  const fullTrail = [
    { name: 'Home', path: '/' },
    { name: 'Blog', path: '/blog' },
    { name: breadcrumb, path },
  ];
  const nextPosts = pickContinuePosts(path, relatedPaths);

  return (
    <>
      <JsonLd
        data={articleSchema({
          title: schemaTitle,
          description: schemaDescription,
          path,
          datePublished: published,
          dateModified: published,
        })}
      />
      <JsonLd data={breadcrumbs(fullTrail)} />

      <section className="article-hero">
        <div className="shell">
          <BreadcrumbNav trail={fullTrail} />
          <div className="article-hero-grid">
            <div className="article-hero-main">
              <p className="article-hero-kicker">
                {kicker} · {formatDate(published)} · {readTime} min read
              </p>
              <h1 className="display">
                {muted ? <span className="display-muted">{muted}</span> : null}
                {title}
              </h1>
              <p className="article-lede">{lede}</p>
            </div>
            <dl className="article-hero-meta">
              <div>
                <dt>Author</dt>
                <dd>Blorple Developer</dd>
              </div>
              <div>
                <dt>Published</dt>
                <dd>{formatDate(published)}</dd>
              </div>
              <div>
                <dt>Reading time</dt>
                <dd>{readTime} min read</dd>
              </div>
            </dl>
          </div>
        </div>
      </section>

      <section className="article-body-wrap">
        <div className="shell">
          <div className="article-layout">
            <ArticleToc />
            <div className="article-main">
              <div className="article-body">{children}</div>

              {sources?.length ? <Sources items={sources} /> : null}

              <div className="article-author">
                <img
                  src="/blorple-logo.png"
                  alt="Blorple"
                  width={44}
                  height={44}
                />
                <div>
                  <span>Written by</span>
                  <strong>Blorple Developer</strong>
                  <p>
                    Building local-first AI tools for Android under the MIT
                    licence.
                  </p>
                </div>
              </div>

              <div className="article-actions">
                <ArticleShare title={schemaTitle} path={path} />
                <Link className="btn-outline" href="/blog">
                  ← Back to all notes
                </Link>
              </div>

              <section
                className="continue-reading"
                aria-labelledby="continue-title"
              >
                <p className="eyebrow">Keep reading</p>
                <h2 id="continue-title">Continue reading</h2>
                <ul className="continue-list">
                  {nextPosts.map((post) => (
                    <li key={post.path}>
                      <Link className="continue-row" href={post.path}>
                        <div>
                          <span>
                            {post.kicker} · {formatDate(post.publishedTime)}
                          </span>
                          <strong>{post.title}</strong>
                        </div>
                        <span className="continue-arrow" aria-hidden="true">
                          →
                        </span>
                      </Link>
                    </li>
                  ))}
                </ul>
              </section>
            </div>
          </div>
        </div>
      </section>

      <CtaBand title={ctaTitle} body={ctaBody} version={version} />
    </>
  );
}

/* ================================================================== */
/* Blog index                                                         */
/* ================================================================== */

export function BlogIndexPage() {
  const fullTrail = [
    { name: 'Home', path: '/' },
    { name: 'Blog', path: '/blog' },
  ];
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple blog',
          description:
            'Engineering notes, setup guides, benchmarks, and privacy verification for Blorple on Android.',
          path: '/blog',
        })}
      />
      <JsonLd data={breadcrumbs(fullTrail)} />

      <section className="article-hero">
        <div className="shell">
          <BreadcrumbNav trail={fullTrail} />
          <h1 className="display">
            <span className="display-muted">Engineering</span> notes &amp;
            guides.
          </h1>
        </div>
      </section>

      <section className="section-tight" style={{ paddingTop: 44 }}>
        <div className="shell">
          <BlogBrowser
            posts={POSTS.map((post) => ({
              ...BLOG_POSTS[post.path],
              path: post.path,
              title: post.title,
              description: post.description,
              date: formatDate(post.publishedTime),
              isNew: post.publishedTime === POSTS[0].publishedTime,
            }))}
          />

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="Elsewhere"
              title={
                <>
                  <span className="display-muted">The evidence</span> behind the
                  posts.
                </>
              }
            />
            <RelatedGrid
              items={[
                {
                  label: 'Benchmarks',
                  title: 'The full benchmark page',
                  body: 'Device, method, numbers and the caveats in one place.',
                  href: '/benchmarks',
                },
                {
                  label: 'Security',
                  title: 'The security model',
                  body: 'Strict Offline, the local server, backups and the gaps.',
                  href: '/security',
                },
                {
                  label: 'Changelog',
                  title: 'Every release',
                  body: 'Notes, assets, sizes and checksums from GitHub.',
                  href: '/changelog',
                },
              ]}
            />
          </div>
        </div>
      </section>

      <CtaBand
        title="Read the source too."
        body="The posts link to the repository. The APK is free, MIT licensed and production-signed since v1.0.60; the download page explains how to verify it."
      />
    </>
  );
}

/* ================================================================== */
/* Rename announcement                                                */
/* ================================================================== */

export function RenamePost() {
  const repoLabel = GITHUB_REPO.replace('https://', '');
  return (
    <BlogArticle
      path="/blog/pocketllm-lite-is-now-blorple"
      kicker="Announcement"
      muted="PocketLLM Lite "
      title="is now Blorple."
      breadcrumb="PocketLLM Lite is now Blorple"
      lede="PocketLLM Lite has a new name, domain, and Android package ID while keeping the same MIT code, developer, and local data."
      published="2026-12-02"
      schemaTitle="PocketLLM Lite is now Blorple"
      schemaDescription="PocketLLM Lite is now Blorple: why the name changed on 2026-12-02, how to move chats into app.blorple.android, and what stays identical."
      relatedPaths={[
        '/blog/debug-signed-apks',
        '/blog/no-analytics-policy',
        '/blog/building-flutter-on-device-llm-app',
        '/blog/strict-offline-is-not-airplane-mode',
      ]}
      ctaTitle="Read the source too."
      ctaBody="The APK is free, MIT licensed, and production-signed since v1.0.60; the download page shows how to verify it."
    >
      <Prose>
        <p>
          On 2026-12-02 PocketLLM Lite became Blorple. From v1.0.65 onwards the
          Android package ID is <code>app.blorple.android</code>, so it installs
          beside older builds: export an encrypted backup in the old app and
          import it in the new one.
        </p>

        <h2>Why the name changed</h2>
        <p>
          Several unrelated Android apps and GitHub repositories already used
          the name PocketLLM or Pocket LLM. Search results, store listings, and
          software directories mixed them together. Picking a distinct name
          ends the confusion.
        </p>
        <p>
          Blorple comes from a 1985 Infocom text adventure, where it is a spell
          that reveals an object&rsquo;s hidden connections. Finding connections
          across your own local notes and documents is a core part of this app.
        </p>

        <h2>What stays identical</h2>
      </Prose>

      <KeyValueTable
        headers={['Item', 'Status']}
        rows={[
          { label: 'Licence', value: 'MIT, unchanged.' },
          {
            label: 'Code and history',
            value: 'Same repository and commit history.',
          },
          { label: 'Developer', value: 'Same maintainer, working in public.' },
          {
            label: 'Android package',
            value: (
              <>
                <code>app.blorple.android</code> from v1.0.65 onwards. Earlier
                builds used <code>com.pocketllm.pocketllm_lite</code>.
              </>
            ),
          },
          {
            label: 'Releases and signing',
            value:
              'GitHub APKs use the RSA 4096 production key introduced in v1.0.60; Google Play signs its own distribution copy.',
          },
          {
            label: 'Zero analytics',
            value:
              'No advertising, analytics, or remote crash-reporting SDKs, enforced by a CI regression test.',
          },
          {
            label: 'Local data',
            value:
              'Chats, documents, memories, and models stay in the app sandbox on your phone.',
          },
        ]}
      />

      <Prose>
        <h2>What changed</h2>
        <ul>
          <li>
            <strong>Name and icon:</strong> Blorple across the Android launcher,
            sidebar, settings, and documentation.
          </li>
          <li>
            <strong>Website:</strong> <code>www.blorple.app</code>, with
            page-by-page redirects from the former Vercel domain.
          </li>
          <li>
            <strong>Repository:</strong>{' '}
            <a href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
              {repoLabel} ↗
            </a>
            , with GitHub redirecting old clone URLs and release links.
          </li>
        </ul>

        <h2>Recent model reliability upgrades</h2>
        <p>
          Alongside the rename, recent releases focused on making small local
          models reliable on phones:
        </p>
        <ul>
          <li>
            <strong>Per-turn intent checks:</strong> greetings and small talk
            skip tool definitions, document search, memory lookup, and reasoning
            tokens so replies start right away.
          </li>
          <li>
            <strong>Forced tools on exact tasks:</strong> arithmetic, timers,
            and alarms require the matching tool on step one instead of letting
            a small model guess sums from memory.
          </li>
          <li>
            <strong>Bounded reasoning:</strong> reasoning models stay capped at
            a 512-token thinking budget on standard chat turns so replies do not
            stall inside a thought block.
          </li>
          <li>
            <strong>Lighter streaming:</strong> streaming text redraws roughly
            15 times per second instead of 50, leaving more CPU time for
            inference.
          </li>
        </ul>
        <p>
          Full release history is on the <Link href="/changelog">changelog</Link>,
          and current builds are on the <Link href="/download">download page</Link>.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* No analytics                                                       */
/* ================================================================== */

export function NoAnalyticsPost() {
  return (
    <BlogArticle
      path="/blog/no-analytics-policy"
      kicker="Engineering"
      muted="Zero analytics SDKs, "
      title="enforced by CI."
      breadcrumb="Why Blorple ships with zero analytics SDKs"
      lede="See which tracking SDKs Blorple leaves out, which optional features still contact the network, and how our CI test enforces the rule."
      published="2026-11-30"
      schemaTitle="Why Blorple ships with zero analytics SDKs"
      schemaDescription="Blorple includes no ad, analytics, or crash-reporting SDKs. See which optional features still use the network and how a CI test enforces the policy."
      relatedPaths={[
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/audit-network-traffic-netguard',
        '/blog/airplane-mode-ai-android-2026',
        '/blog/pocketllm-lite-is-now-blorple',
      ]}
      sources={[
        {
          label: 'Blorple README (no ads, no analytics)',
          href: GITHUB_REPO,
        },
        {
          label: 'No-ads/analytics regression test',
          href: `${GITHUB_REPO}/blob/main/test/regressions/no_ads_or_analytics_test.dart`,
        },
        {
          label: 'Blorple privacy policy',
          href: '/privacy',
        },
        {
          label: 'Blorple known limitations',
          href: KNOWN_LIMITATIONS_URL,
        },
      ]}
      ctaTitle="Fewer SDKs, fewer surprises."
      ctaBody="The APK is free and MIT licensed. Read the privacy policy, then decide what you want to put on it."
    >
      <Prose>
        <p>
          Blorple ships with no advertising, analytics, or remote
          crash-reporting SDKs, and it never uploads diagnostic logs on its own.
          It still uses the network when you enable network features or connect
          remote servers. &ldquo;No analytics&rdquo; means no usage tracking,
          not zero sockets.
        </p>

        <h2>Which SDKs are left out</h2>
        <p>
          There is no ad network, Firebase Analytics, Crashlytics, Adjust,
          Amplitude, Mixpanel, PostHog, or AppsFlyer. There is no remote config,
          A/B experiment assignment, or usage funnel. Local chats stay on the
          device, and error and activity logs stay in local Hive boxes.
        </p>
        <p>
          One optional vendor library does report diagnostics to its maker:
          Google ML Kit, used for on-device translation, text recognition, and
          background removal. Since v1.0.65 Blorple asks for consent before
          first using ML Kit, and you can turn it off in{' '}
          <strong>Settings › Privacy &amp; Network</strong>.
        </p>

        <h2>How a CI test enforces the rule</h2>
        <p>
          A regression test scans <code>pubspec.yaml</code> and Dart imports on
          every build for ad and analytics packages, including{' '}
          <code>google_mobile_ads</code>, <code>firebase_analytics</code>,{' '}
          <code>firebase_crashlytics</code>, <code>adjust</code>,{' '}
          <code>amplitude</code>, <code>mixpanel</code>, <code>posthog</code>,
          and <code>appsflyer</code>. If any of them enters the dependency tree,
          the build fails.
        </p>
        <p>
          Read the test in{' '}
          <a
            href={`${GITHUB_REPO}/blob/main/test/regressions/no_ads_or_analytics_test.dart`}
            target="_blank"
            rel="noopener noreferrer"
          >
            test/regressions/no_ads_or_analytics_test.dart ↗
          </a>
          .
        </p>

        <h2>Which features still use the network</h2>
        <p>
          Every app-managed network destination is listed in the privacy policy
          and recorded in the in-app network audit log when contacted:
        </p>
      </Prose>

      <KeyValueTable
        headers={['Destination', 'When it is contacted']}
        rows={[
          {
            label: 'api.github.com',
            value:
              'Update checks. On by default, switchable in Settings, and blocked in Strict Offline Mode.',
          },
          {
            label: 'huggingface.co and download hosts',
            value:
              'Searching for or downloading models. Starter models are checked against a pinned byte size and SHA-256 hash.',
          },
          {
            label: 'Web search providers',
            value:
              'Only when web search is enabled and you approve a query. Uses DuckDuckGo, Wikipedia, or arXiv with no key, or a provider you configure in Connectors.',
          },
          {
            label: 'raw.githubusercontent.com',
            value:
              'Installing a skill manifest from GitHub when you request it.',
          },
          {
            label: 'Your Ollama host',
            value:
              'Connecting to a configured LAN or loopback Ollama server.',
          },
          {
            label: 'Your OpenAI-compatible host',
            value:
              'Sending prompts, chat history, or embeddings to a server you added.',
          },
          {
            label: 'External links you tap',
            value:
              'Recorded in the audit log before handing the URL to your browser.',
          },
        ]}
      />

      <Prose>
        <h2>The engineering trade-off</h2>
        <p>
          Without crash telemetry, we never see a stack trace unless a user
          files an issue. Without product analytics, we cannot measure retention
          funnels or see which models people download most. Removing those SDKs
          shrinks the data surface and leaves no behavioural profile to leak.
        </p>

        <h2>Where the app boundary stops</h2>
        <p>
          Android itself, your keyboard, any external browser, and any remote
          model server you configure sit outside Blorple&rsquo;s process. Strict
          Offline blocks non-loopback requests inside Blorple, not across the
          whole operating system.
        </p>

        <h2>Verify it yourself</h2>
        <p>
          Open <strong>Settings › Privacy &amp; Network</strong>, enable{' '}
          <strong>Strict Offline Mode</strong>, and run a local chat or PDF
          search. Then try web search or a remote server: both are refused and
          logged. See{' '}
          <Link href="/blog/strict-offline-is-not-airplane-mode">
            Strict Offline vs airplane mode
          </Link>{' '}
          and our{' '}
          <Link href="/blog/audit-network-traffic-netguard">
            NetGuard packet audit guide
          </Link>{' '}
          for OS-level checks.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Pixel 10 benchmark                                                 */
/* ================================================================== */

const BENCH_ROWS = [
  {
    model: 'SmolLM2 360M',
    load: '1.9',
    median: '27.6',
    worst: '26.8',
    best: '30.8',
    ttft: '103',
  },
  {
    model: 'Qwen3 0.6B',
    load: '1.5',
    median: '18.8',
    worst: '1.8',
    best: '24.7',
    ttft: '712',
  },
  {
    model: 'Gemma 3 1B',
    load: '2.3',
    median: '18.3',
    worst: '9.5',
    best: '18.9',
    ttft: '176',
  },
  {
    model: 'Llama 3.2 1B',
    load: '2.3',
    median: '19.4',
    worst: '19.1',
    best: '19.7',
    ttft: '148',
  },
  {
    model: 'Qwen3 1.7B',
    load: '2.8',
    median: '14.9',
    worst: '14.7',
    best: '15.3',
    ttft: '774',
  },
];

export function PixelBenchmarkPost() {
  return (
    <BlogArticle
      path="/blog/pixel-10-llama-cpp-benchmark"
      kicker="Benchmark"
      muted="Pixel 10 GGUF benchmark: "
      title="five models on CPU."
      breadcrumb="Pixel 10 local LLM benchmark"
      lede="Measured load times, first-token latency, and generation speeds for five GGUF models running on a Pixel 10 CPU."
      published="2026-11-30"
      schemaTitle="Pixel 10 local LLM benchmark: five GGUF models on CPU"
      schemaDescription="Measured load times, time to first token, and tokens per second for five GGUF models on a Pixel 10, including two unexplained slow rounds."
      relatedPaths={[
        '/blog/how-we-benchmark-on-real-phones',
        '/blog/best-local-llm-8gb-android',
        '/blog/run-gguf-models-on-android',
        '/blog/building-flutter-on-device-llm-app',
      ]}
      sources={[
        {
          label: 'Device compatibility and measured speed',
          href: `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`,
        },
        {
          label: 'Benchmark integration test',
          href: `${GITHUB_REPO}/blob/main/integration_test/llama_bench_test.dart`,
        },
        {
          label: 'Blorple known limitations',
          href: KNOWN_LIMITATIONS_URL,
        },
        {
          label: 'Performance notes',
          href: `${GITHUB_REPO}/blob/main/docs/PERFORMANCE.md`,
        },
      ]}
      ctaTitle="Measure your own phone."
      ctaBody="Blorple includes a built-in benchmark screen, and the integration test is in the repository."
    >
      <Prose>
        <p>
          Test hardware: Google Pixel 10 (Tensor G5, 12 GB RAM, Android 17),
          running <code>llama.cpp</code> through <code>llamadart</code> 0.21.0
          on the CPU. Each model ran four back-to-back replies of up to 160
          tokens at a 2,048-token context in <code>Q4_K_M</code> quantization on
          26 November 2026 via <code>integration_test/llama_bench_test.dart</code>.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Generation speed for five GGUF models on a Pixel 10, measured 26
            November 2026.
          </caption>
          <thead>
            <tr>
              <th scope="col">Model</th>
              <th scope="col" className="num">Load (s)</th>
              <th scope="col" className="num">Median tok/s</th>
              <th scope="col" className="num">Worst tok/s</th>
              <th scope="col" className="num">Best tok/s</th>
              <th scope="col" className="num">TTFT (ms)</th>
            </tr>
          </thead>
          <tbody>
            {BENCH_ROWS.map((row) => (
              <tr key={row.model}>
                <th scope="row">{row.model}</th>
                <td className="num">{row.load}</td>
                <td className="num">{row.median}</td>
                <td className="num">{row.worst}</td>
                <td className="num">{row.best}</td>
                <td className="num">{row.ttft}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <p className="muted-note" style={{ marginTop: 12 }}>
        Battery temperature stayed under 30 °C across all runs and the thermal
        guard never triggered. Full method on the{' '}
        <Link href="/benchmarks">benchmarks page</Link>.
      </p>

      <Prose>
        <h2>What these speeds feel like in chat</h2>
        <p>
          A 160-token reply takes under six seconds at 27.6 tokens per second,
          about eight and a half seconds at 18.8, and about eleven seconds at
          14.9. SmolLM2 360M feels instant, the 1B models read at a comfortable
          pace, and Qwen3 1.7B trades speed for stronger answers.
        </p>
        <p>
          Time to first token matters just as much. SmolLM2 starts streaming in
          103 ms, while both Qwen3 models spend roughly 700 to 775 ms before the
          first token appears.
        </p>

        <h2>Why both median and worst speed are shown</h2>
        <p>
          Median speed reflects a typical turn. Worst speed shows the slowest of
          four consecutive replies, catching scheduler stalls, heat, or Android
          background throttling when a screen dims. Keep the screen awake or use
          the foreground keep-alive notification during long generations.
        </p>

        <h2>Two unexplained slow rounds</h2>
        <p>
          Qwen3 0.6B dropped to 1.8 tok/s on one round despite an 18.8 tok/s
          median, and Gemma 3 1B had one round at 9.5 tok/s against an 18.3
          tok/s median. Battery temperature stayed below 30 °C with no Android
          thermal warning, so heat was not the cause. Treat isolated dips as
          unexplained OS scheduling stalls until reproduced.
        </p>

        <h2>Scope of this test</h2>
        <ul>
          <li>Measured on one Pixel 10 only, not across chipsets.</li>
          <li>Short four-round bursts, not all-day battery drain.</li>
          <li>Short prompts, not long PDF RAG contexts.</li>
          <li>CPU execution only, with experimental GPU backends off.</li>
          <li>
            Covers 360M to 1.7B models; 3B and 4B starter GGUFs have not been
            benchmarked yet.
          </li>
        </ul>

        <h2>Picking a starting model by RAM</h2>
        <p>
          On a 2 GB phone, start with SmolLM2 360M. On 4 GB, try Gemma 3 1B or
          Llama 3.2 1B. On 6 GB or more, Qwen3 1.7B is a clear step up in
          writing quality, and 8 GB phones can step up to 3B or 4B quantizations.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Debug-signed APKs                                                  */
/* ================================================================== */

export function DebugSignedPost() {
  return (
    <BlogArticle
      path="/blog/debug-signed-apks"
      kicker="Release engineering"
      muted="Verify the APK: "
      title="release signing and SHA-256 checks."
      breadcrumb="Release signing & verification"
      lede="Check the SHA-256 hash and RSA 4096 signing certificate on any Blorple APK before you install it."
      published="2026-11-30"
      schemaTitle="How Blorple signs releases and how to verify the APK"
      schemaDescription="How Blorple signs GitHub release APKs with an RSA 4096 production key since v1.0.60, how key rotation and package updates work, and how to check SHA256SUMS.txt."
      relatedPaths={[
        '/blog/pocketllm-lite-is-now-blorple',
        '/blog/building-flutter-on-device-llm-app',
        '/blog/audit-network-traffic-netguard',
        '/blog/no-analytics-policy',
      ]}
      sources={[
        {
          label: 'Release signing notes',
          href: `${GITHUB_REPO}/blob/main/docs/RELEASE_SIGNING.md`,
        },
        {
          label: 'v1.0.58 release notes and signing notice',
          href: `${GITHUB_REPO}/releases/tag/v1.0.58`,
        },
        {
          label: 'Blorple known limitations',
          href: KNOWN_LIMITATIONS_URL,
        },
        {
          label: 'Security policy',
          href: SECURITY_URL,
        },
      ]}
      ctaTitle="Verify before you install."
      ctaBody="Download from the GitHub release, check SHA256SUMS.txt, and verify the production certificate."
    >
      <Prose>
        <p>
          Every Blorple GitHub release since v1.0.60 is signed with a dedicated
          RSA 4096 production key whose SHA-256 fingerprint is published in{' '}
          <a href={SECURITY_URL} target="_blank" rel="noopener noreferrer">
            SECURITY.md ↗
          </a>
          . Official builds also refuse to run if modified and re-signed.
        </p>

        <h2>How Android verifies updates</h2>
        <p>
          Android identifies an installed app by its package ID plus its signing
          certificate. An update must carry the same certificate (or a valid
          APK Signature Scheme v3 rotation proof) as the copy already on your
          phone, preventing a repackaged APK from silently replacing your local
          data.
        </p>
        <p>
          Engineering builds before v1.0.60 used the standard Android debug
          certificate. Releases v1.0.60 through v1.0.64 shipped an APK Signature
          Scheme v3 rotation lineage so Android 9+ devices upgraded onto the
          production key in place. From v1.0.65 onwards, the package ID is{' '}
          <code>app.blorple.android</code> (and Google Play signs its store
          copy with a Play-managed key), so moving from an older{' '}
          <code>com.pocketllm.pocketllm_lite</code> install uses a backup and
          restore.
        </p>

        <h2>Moving from an older package or key</h2>
      </Prose>

      <ol className="step-list">
        <li>
          <strong>Export an encrypted .pllm backup.</strong>
          In the older app, open <strong>Settings › Chats &amp; Data</strong>,
          export a backup protected with a password, and save it outside the
          app&rsquo;s private folder.
        </li>
        <li>
          <strong>Install the new APK and verify its checksum.</strong>
          Compare the downloaded file against <code>SHA256SUMS.txt</code> from
          the same GitHub release.
        </li>
        <li>
          <strong>Import the backup and re-download models.</strong>
          Restore chats, notes, memories, and documents in the new app, then
          remove the older app when you confirm everything is in place. Model
          files are not stored inside backups.
        </li>
      </ol>

      <Prose>
        <h2>Check SHA-256 on your computer</h2>
        <p>On Windows PowerShell:</p>
        <pre>
          <code>
            Get-FileHash .\app-arm64-v8a-release.apk -Algorithm SHA256
          </code>
        </pre>
        <p>On macOS or Linux:</p>
        <pre>
          <code>sha256sum app-arm64-v8a-release.apk</code>
        </pre>
        <p>
          Match the output against <code>SHA256SUMS.txt</code> on the GitHub
          release page. You can also inspect the signing certificate directly
          with <code>apksigner verify --print-certs</code> and compare its
          SHA-256 digest with <code>SECURITY.md</code>.
        </p>

        <h2>Why Blorple is not on F-Droid yet</h2>
        <p>
          F-Droid requires reproducible source builds with zero binary fetches
          during compilation. Blorple currently pulls prebuilt{' '}
          <code>llama.cpp</code> native archives from <code>llamadart</code>{' '}
          release assets at build time, which blocks F-Droid packaging until
          those native libraries are built from source during the Gradle build.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Strict Offline                                                     */
/* ================================================================== */

export function StrictOfflinePost() {
  return (
    <BlogArticle
      path="/blog/strict-offline-is-not-airplane-mode"
      kicker="Security"
      muted="Strict Offline "
      title="is not airplane mode."
      breadcrumb="Strict Offline vs airplane mode"
      lede="Compare Blorple's app-level network block with Android's airplane mode, see what each allows, and test both in five steps."
      published="2026-11-30"
      schemaTitle="Strict Offline vs airplane mode on Android"
      schemaDescription="Compare Blorple's Strict Offline toggle with Android airplane mode: what each blocks, why loopback stays open, and how to test both."
      relatedPaths={[
        '/blog/audit-network-traffic-netguard',
        '/blog/airplane-mode-ai-android-2026',
        '/blog/no-analytics-policy',
        '/blog/local-openai-api-android',
      ]}
      sources={[
        {
          label: 'Blorple privacy policy',
          href: '/privacy',
        },
        {
          label: 'Blorple security policy',
          href: SECURITY_URL,
        },
        {
          label: 'Blorple known limitations',
          href: KNOWN_LIMITATIONS_URL,
        },
        {
          label: 'Network policy implementation',
          href: `${GITHUB_REPO}/blob/main/lib/services/network_policy_service.dart`,
        },
      ]}
      ctaTitle="A boundary you can see."
      ctaBody="Blorple is free and MIT licensed. Turn on Strict Offline, open the audit log, and watch what the app does."
    >
      <Prose>
        <p>
          Airplane mode is an Android switch that turns off wireless radios for
          the entire phone. Strict Offline is a policy inside Blorple that
          refuses non-loopback requests before a socket opens, while leaving
          the rest of your phone online.
        </p>
      </Prose>

      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Differences between airplane mode and Strict Offline mode.
          </caption>
          <thead>
            <tr>
              <th scope="col">Question</th>
              <th scope="col">Airplane mode</th>
              <th scope="col">Strict Offline</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Scope</th>
              <td>Every app and radio on the phone</td>
              <td>Blorple requests and HTTP(S) link handoffs</td>
            </tr>
            <tr>
              <th scope="row">Enforced by</th>
              <td>Android</td>
              <td>Blorple&rsquo;s <code>NetworkPolicyService</code></td>
            </tr>
            <tr>
              <th scope="row">Loopback (127.0.0.1)</th>
              <td>Available inside the device</td>
              <td>Allowed by design</td>
            </tr>
            <tr>
              <th scope="row">LAN or PC Ollama</th>
              <td>Blocked while Wi-Fi is off</td>
              <td>Blocked, including private LAN and Tailscale hosts</td>
            </tr>
            <tr>
              <th scope="row">Other apps</th>
              <td>Offline too</td>
              <td>Unaffected</td>
            </tr>
            <tr>
              <th scope="row">Best use</th>
              <td>Proving a workflow works with radios off</td>
              <td>Keeping Blorple offline while your phone stays connected</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>What Strict Offline blocks</h2>
        <p>
          In <strong>Settings › Privacy &amp; Network</strong>, Strict Offline
          blocks every non-loopback request routed through{' '}
          <code>NetworkGateway</code> plus external browser handoffs. Model
          downloads, update checks, ML Kit language-pack downloads, web search,
          and LAN Ollama or LM Studio servers are all refused, and every blocked
          attempt is recorded in the session audit log.
        </p>

        <h2>Why loopback stays open</h2>
        <p>
          Traffic to <code>127.0.0.1</code>, <code>::1</code>, and{' '}
          <code>localhost</code> never leaves the handset. Keeping loopback open
          lets Blorple talk to its Termux Code bridge, its embedded local API
          server, or a same-phone Termux daemon while blocking external networks.
        </p>

        <h2>What an app toggle cannot stop</h2>
        <p>
          Strict Offline is not an OS firewall. It cannot control Android system
          services, your keyboard, screenshots, or apps you share text into, and
          it does not replace full-disk encryption or a locked screen.
        </p>

        <h2>Test both in five steps</h2>
        <ol>
          <li>
            Download at least one local model and import a test PDF on Wi-Fi,
            then enable <strong>Strict Offline Mode</strong>.
          </li>
          <li>
            Try a web search or a LAN server connection and confirm both appear
            as blocked in the network audit log.
          </li>
          <li>
            Send a local chat prompt and query your imported PDF to confirm both
            still run cleanly.
          </li>
          <li>
            Turn on Android airplane mode (with Wi-Fi kept off) and repeat the
            chat to confirm zero hidden radio dependencies.
          </li>
          <li>
            Keep Strict Offline on during everyday local work, switching it off
            only when you want to download weights or run web search.
          </li>
        </ol>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Ollama on Android via Termux                                       */
/* ================================================================== */

export function OllamaAndroidTermuxPost() {
  return (
    <BlogArticle
      path="/blog/ollama-on-android-termux"
      kicker="Guide"
      muted="Run Ollama on Android "
      title="with Termux."
      breadcrumb="Ollama on Android (Termux)"
      lede="Connect Blorple to an Ollama server running inside Termux on 127.0.0.1, or see when built-in GGUF models are simpler."
      published="2026-11-30"
      schemaTitle="How to run Ollama on Android without a PC (Termux + Blorple)"
      schemaDescription="Step-by-step guide to connecting Blorple to Ollama in Termux on 127.0.0.1:11434, and when built-in llama.cpp or LiteRT-LM models are simpler."
      relatedPaths={[
        '/blog/use-pc-ollama-lm-studio-from-android',
        '/blog/local-openai-api-android',
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/run-gguf-models-on-android',
      ]}
      sources={[
        { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
        {
          label: 'Network policy gateway',
          href: `${GITHUB_REPO}/blob/main/lib/services/network_policy_service.dart`,
        },
        {
          label: 'Ollama official repository',
          href: 'https://github.com/ollama/ollama',
        },
      ]}
      ctaTitle="Run GGUF, LiteRT-LM, or Ollama."
      ctaBody="One Android workspace for on-device llama.cpp and LiteRT-LM models plus your own Ollama endpoints."
    >
      <Prose>
        <p>
          Ollama officially targets macOS, Windows, Linux, and Docker; Termux
          builds on Android are community-maintained. On most phones, loading a
          GGUF or LiteRT-LM model directly inside Blorple avoids keeping a
          second background daemon alive. Termux Ollama is useful when you
          already rely on custom Modelfiles or want multiple local CLI tools to
          share one model endpoint.
        </p>

        <h2>Built-in runtime vs Termux Ollama</h2>
        <ul>
          <li>
            <strong>Built-in llama.cpp and LiteRT-LM (recommended):</strong>{' '}
            open <strong>Set up a model</strong>, download a verified GGUF or
            mobile LiteRT-LM file matched to your phone&apos;s RAM and chip, or
            import any local <code>.gguf</code> file directly.
          </li>
          <li>
            <strong>Termux Ollama on loopback:</strong> run a community Ollama
            daemon inside Termux at <code>127.0.0.1:11434</code> and use Blorple
            for chat, PDF search, personas, and tools.
          </li>
        </ul>
        <p>
          Pick the Termux route if you maintain custom Modelfiles, share one
          local model across shell scripts, or use the 32-bit{' '}
          <code>armeabi-v7a</code> APK (which omits bundled native inference
          libraries).
        </p>

        <h2>Connect Blorple to Termux in four steps</h2>
        <ol>
          <li>
            <strong>Keep Ollama bound to loopback:</strong> leave the listener
            on <code>127.0.0.1:11434</code> instead of <code>0.0.0.0</code> so
            other devices on shared Wi-Fi cannot reach the port.
          </li>
          <li>
            <strong>Pull a phone-sized model:</strong> a 0.6B to 1.7B 4-bit
            model leaves RAM headroom for both Android and the Termux process.
          </li>
          <li>
            <strong>Add the endpoint in Blorple:</strong> open{' '}
            <strong>Set up a model › Connect Local Ollama</strong> and save{' '}
            <code>http://127.0.0.1:11434</code>.
          </li>
          <li>
            <strong>Allow background execution for Termux:</strong> disable
            battery restrictions on Termux if Android kills the daemon when you
            switch back to Blorple.
          </li>
        </ol>

        <h2>How Strict Offline treats loopback</h2>
        <p>
          <strong>Strict Offline Mode</strong> blocks non-loopback requests
          while keeping <code>127.0.0.1</code> and <code>localhost</code> open.
          You can block external internet traffic in Blorple and still chat with
          an Ollama daemon running on the same phone.
        </p>
        <p>
          One limitation: Ollama&apos;s model tags endpoint does not report
          vision support in a way Blorple relies on, so image attachments remain
          disabled on Ollama endpoints.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Airplane mode AI 2026                                              */
/* ================================================================== */

export function AirplaneModeAiPost() {
  return (
    <BlogArticle
      path="/blog/airplane-mode-ai-android-2026"
      kicker="Offline test"
      muted="Offline AI on Android: "
      title="what works in airplane mode."
      breadcrumb="Offline AI in airplane mode"
      lede="See every Blorple feature that runs with Wi-Fi and mobile data off, and what you must download before leaving."
      published="2026-11-30"
      schemaTitle="Offline AI on Android: what works in airplane mode"
      schemaDescription="Checklist of what runs inside Blorple with all radios turned off: GGUF and LiteRT-LM chat, PDF RAG, offline translation, Whisper audio transcription, and local tools."
      relatedPaths={[
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/local-rag-pdf-android',
        '/blog/offline-translator-android',
        '/blog/whisper-offline-voice-android',
      ]}
      sources={[
        { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
        { label: 'Security policy', href: SECURITY_URL },
      ]}
      ctaTitle="Test it in airplane mode."
      ctaBody="Free, MIT licensed, and no account required. Download the APK and verify offline chat on your own phone."
    >
      <Prose>
        <p>
          Blorple ships with zero model weights inside the APK. Download or
          import at least one GGUF or LiteRT-LM model on Wi-Fi before switching
          on airplane mode. Once your files are on the phone, chat, document
          search, and local tools work with every radio off.
        </p>

        <h2>Features that run with every radio off</h2>
        <ul>
          <li>
            <strong>On-device chat (arm64-v8a and x86_64):</strong>{' '}
            <code>.gguf</code> models run through <code>llama.cpp</code>,{' '}
            <code>.litertlm</code> bundles run through LiteRT-LM, and legacy
            bundles run through Cactus.
          </li>
          <li>
            <strong>Local document RAG:</strong> imported text PDFs, TXT,
            Markdown, and CSV files stay searchable offline. Keyword search
            needs no extra model; semantic and hybrid search run offline once an
            embedding bundle is installed.
          </li>
          <li>
            <strong>59-language translator and camera OCR:</strong> works
            offline for any language pair whose ~30 MB ML Kit pack you already
            downloaded.
          </li>
          <li>
            <strong>Image Studio and background removal:</strong> local Stable
            Diffusion checkpoints in <code>image_models/</code> and on-device
            subject cutouts run without internet access.
          </li>
          <li>
            <strong>Whisper audio transcription:</strong> Audio Workspace
            transcribes voice recordings and audio files offline once the{' '}
            <code>whisper-tiny</code> bundle is installed.
          </li>
          <li>
            <strong>Local tools and encrypted backups:</strong> calculator,
            notes, reminders, calendar, clipboard, and AES-256-GCM{' '}
            <code>.pllm</code> backup exports run locally.
          </li>
        </ul>

        <h2>Features that need a connection</h2>
        <ul>
          <li>
            <strong>Model and language-pack downloads:</strong> fetching weights
            from Hugging Face or translation packs requires internet access.
          </li>
          <li>
            <strong>Web search and GitHub skill installs:</strong> blocked
            automatically when airplane mode or Strict Offline is active.
          </li>
          <li>
            <strong>PC Ollama or LM Studio servers:</strong> unreachable without
            Wi-Fi or Tailscale; only same-phone <code>127.0.0.1</code> loopback
            stays reachable.
          </li>
          <li>
            <strong>Cloud speech voices:</strong> live chat dictation and
            default TTS use Android&apos;s installed speech services unless an
            offline voice pack or local neural TTS model is installed.
          </li>
        </ul>

        <h2>Run a five-minute pre-trip check</h2>
        <p>
          While still on Wi-Fi, download a model that fits your RAM, import a
          test PDF, download any translation packs you need, then switch on both
          Android airplane mode and <strong>Strict Offline Mode</strong>. Send a
          prompt and check the network audit log to confirm zero outbound
          requests before you leave home.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* GGUF vs Cactus bundles                                             */
/* ================================================================== */

export function GgufVsCactusPost() {
  return (
    <BlogArticle
      path="/blog/gguf-vs-cactus-bundles"
      kicker="Architecture"
      muted="Inside our model runtimes: "
      title="llama.cpp, LiteRT-LM, and Cactus."
      breadcrumb="llama.cpp, LiteRT-LM & Cactus"
      lede="Learn why Blorple moved from Cactus bundles to llama.cpp and LiteRT-LM, and how each APK split packages native runtimes."
      published="2026-11-30"
      schemaTitle="Why Blorple runs llama.cpp and LiteRT-LM instead of Cactus alone"
      schemaDescription="Why Blorple pairs llama.cpp GGUF inference with LiteRT-LM (.litertlm) bundles while keeping legacy Cactus compatibility behind an adapter."
      relatedPaths={[
        '/blog/run-gguf-models-on-android',
        '/blog/building-flutter-on-device-llm-app',
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/run-gemma-4-on-android-offline',
      ]}
      sources={[
        { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
        {
          label: 'Device compatibility benchmarks',
          href: `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`,
        },
      ]}
      ctaTitle="Bring your own GGUF or LiteRT-LM."
      ctaBody="Download a pinned starter model, search Hugging Face, or import any GGUF file straight from phone storage."
    >
      <Prose>
        <p>
          Blorple runs three local model formats on Android: standard{' '}
          <code>.gguf</code> files through <code>llama.cpp</code> (
          <code>llamadart</code>), <code>.litertlm</code> bundles through
          LiteRT-LM, and legacy <code>config.txt</code> plus{' '}
          <code>.weights</code> folders through the Cactus runtime.
        </p>

        <h2>Why Cactus alone hit a ceiling</h2>
        <p>
          Early versions relied solely on Cactus Flutter 1.3 for local
          inference. Upstream development on Cactus Flutter was archived in July
          2026, while new open-weight releases shipped first on Hugging Face as
          GGUF quantizations and LiteRT-LM mobile bundles.
        </p>
        <p>
          To support new models without breaking existing installs, Blorple
          kept Cactus behind a narrow adapter, made <code>llama.cpp</code> (via{' '}
          <code>llamadart 0.21.0</code>) the default GGUF engine, and added
          LiteRT-LM in v1.0.63.
        </p>

        <h2>What llama.cpp and LiteRT-LM add</h2>
        <ul>
          <li>
            <strong>Open model ecosystem:</strong> search Hugging Face directly
            in the Model Store, pick from 10 SHA-256-pinned starter GGUF models,
            load mobile <code>.litertlm</code> files such as Gemma 4 E2B, or
            import weights from local storage.
          </li>
          <li>
            <strong>Predictable context and RAM management:</strong>{' '}
            <code>llama.cpp</code> defaults to a 4,096-token context window with
            replies up to 2,048 tokens in chat (4,096 in Code mode) and retries
            at 2,048 context if memory is tight.
          </li>
          <li>
            <strong>Safe hardware defaults:</strong> GGUF models default to CPU
            execution so phones stay stable across diverse GPU drivers, while
            LiteRT-LM filters out incompatible desktop or browser bundles.
          </li>
        </ul>

        <h2>Which native libraries ship in each APK</h2>
        <ul>
          <li>
            <strong><code>arm64-v8a</code>:</strong> includes{' '}
            <code>llama.cpp</code>, LiteRT-LM support, and legacy{' '}
            <code>libcactus.so</code> for modern 64-bit phones.
          </li>
          <li>
            <strong><code>x86_64</code>:</strong> includes{' '}
            <code>llama.cpp</code> for desktop Android emulators and x86
            tablets.
          </li>
          <li>
            <strong><code>armeabi-v7a</code>:</strong> omits local model
            runtimes and acts as a lightweight client for remote Ollama or
            OpenAI-compatible servers.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Local RAG PDF on Android                                           */
/* ================================================================== */

export function LocalRagPdfPost() {
  return (
    <BlogArticle
      path="/blog/local-rag-pdf-android"
      kicker="Documents"
      muted="Chat with PDFs "
      title="offline on Android."
      breadcrumb="Chat with PDFs offline on Android"
      lede="Import PDF, Markdown, TXT, and CSV files into your phone's app sandbox and search them offline with source citations."
      published="2026-11-30"
      schemaTitle="Chat with a PDF offline on Android using local RAG"
      schemaDescription="Import PDF, TXT, Markdown, and CSV files on Android and query them offline with BM25 keyword search, semantic vectors, hybrid re-ranking, and source citations."
      relatedPaths={[
        '/blog/airplane-mode-ai-android-2026',
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/best-local-llm-8gb-android',
        '/blog/no-analytics-policy',
      ]}
      sources={[
        { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
        {
          label: 'RAG service implementation',
          href: `${GITHUB_REPO}/blob/main/lib/services/rag_service.dart`,
        },
      ]}
      ctaTitle="Ask your own files offline."
      ctaBody="Import PDFs, Markdown, or CSVs locally with zero cloud uploads and no account."
    >
      <Prose>
        <p>
          Every document answer in Blorple attaches tappable source-passage
          chips. Tap a chip to inspect the exact retrieved chunk and page
          context passed to the model, all stored inside the app&apos;s private
          Android sandbox.
        </p>

        <h2>Import files without broad storage permissions</h2>
        <p>
          Blorple never requests Android&apos;s{' '}
          <code>MANAGE_EXTERNAL_STORAGE</code> permission. When you pick a file
          in Knowledge Base, the Android system file picker grants one-file
          access, and Blorple parses text PDFs, TXT, Markdown, and CSV files
          locally.
        </p>

        <h2>Keyword, semantic, and hybrid search</h2>
        <ul>
          <li>
            <strong>Keyword search (BM25):</strong> works immediately with zero
            extra downloads. Best for exact names, clauses, part numbers, and
            error codes.
          </li>
          <li>
            <strong>Semantic and hybrid search:</strong> combines BM25 scores,
            vector embeddings, and Maximal Marginal Relevance (MMR) re-ranking
            once you install a local embedding bundle from the catalog.
          </li>
        </ul>

        <h2>Limits with scanned or encrypted PDFs</h2>
        <p>
           PDFs with selectable text index cleanly. Password-protected,
          corrupted, or image-only PDFs return a clear error instead of
          pretending to index empty pages. Attached photos can run through
          on-device Google ML Kit Latin OCR, while multi-page scanned-PDF OCR
          remains unverified on physical phones.
        </p>
        <p>
          Pair Knowledge Base with a 1B to 4B local model and{' '}
          <strong>Strict Offline Mode</strong> when reading private contracts,
          research papers, or travel confirmations. Your files never leave the
          phone.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Local OpenAI API on Android                                        */
/* ================================================================== */

export function LocalOpenAiApiPost() {
  return (
    <BlogArticle
      path="/blog/local-openai-api-android"
      kicker="Developer"
      muted="Run a local "
      title="OpenAI API server on Android."
      breadcrumb="Local OpenAI API on Android"
      lede="Expose your loaded phone model over an authenticated loopback or LAN OpenAI API with streaming chat, embeddings, and a browser UI."
      published="2026-11-30"
      schemaTitle="Run a local OpenAI-compatible API server on Android"
      schemaDescription="How Blorple's embedded OpenAI-compatible HTTP server serves /v1/models, /v1/chat/completions with SSE, /v1/embeddings, and a /ui web chat on Android."
      relatedPaths={[
        '/blog/ollama-on-android-termux',
        '/blog/ai-coding-agent-on-android-termux',
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/audit-network-traffic-netguard',
      ]}
      sources={[
        {
          label: 'Embedded OpenAI server source',
          href: `${GITHUB_REPO}/blob/main/lib/services/openai_server_service.dart`,
        },
        { label: 'Security policy (SECURITY.md)', href: SECURITY_URL },
      ]}
      ctaTitle="Run your own local endpoint."
      ctaBody="Authenticated loopback API built into the Android app, with zero cloud dependency."
    >
      <Prose>
        <p>
          Blorple includes an embedded HTTP server that binds to{' '}
          <code>127.0.0.1</code> (and IPv6 loopback when available) on port{' '}
          <code>8080</code> by default. It requires a bearer key stored in
          Android secure storage and validates <code>Host</code> and{' '}
          <code>Origin</code> headers. Because it speaks plain HTTP without TLS,
          LAN mode should only be switched on inside a trusted private network.
        </p>

        <h2>Available endpoints</h2>
        <p>
          Implemented in <code>lib/services/openai_server_service.dart</code>,
          the server exposes three OpenAI-compatible routes plus a browser chat
          interface at <code>/ui</code>:
        </p>
        <ul>
          <li>
            <code>GET /v1/models</code>: lists models currently configured in
            Blorple.
          </li>
          <li>
            <code>POST /v1/chat/completions</code>: returns JSON completions or
            Server-Sent Events when <code>stream: true</code> is set.
          </li>
          <li>
            <code>POST /v1/embeddings</code>: generates vectors when a
            compatible embedding model is installed.
          </li>
        </ul>

        <h2>Built-in request guards</h2>
        <ul>
          <li>
            <strong>Mandatory bearer token:</strong> every API request must send
            the generated bearer key in <code>Authorization</code>.
          </li>
          <li>
            <strong>Loopback Host validation:</strong> when{' '}
            <code>localhostOnly</code> is active, non-loopback <code>Host</code>{' '}
            headers are rejected to block DNS-rebinding attacks from open tabs.
          </li>
          <li>
            <strong>Strict Origin allowlist:</strong> browser requests carrying
            an <code>Origin</code> header return HTTP <code>403</code> unless
            that exact <code>scheme://host[:port]</code> is allow-listed.
          </li>
          <li>
            <strong>Concurrency and timeout limits:</strong> caps active
            requests at 2 with a 5-minute idle timeout and 30-second body read
            timeout.
          </li>
        </ul>

        <h2>Call the server from Termux</h2>
        <pre>
          <code>{`curl http://127.0.0.1:8080/v1/chat/completions \\
  -H "Authorization: Bearer YOUR_APP_API_KEY" \\
  -H "Content-Type: application/json" \\
  -d '{
    "model": "qwen3-0.6b",
    "messages": [{"role": "user", "content": "Summarize in one sentence."}]
  }'`}</code>
        </pre>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Building a Flutter on-device LLM app                               */
/* ================================================================== */

export function BuildingFlutterLlmPost() {
  return (
    <BlogArticle
      path="/blog/building-flutter-on-device-llm-app"
      kicker="Engineering"
      muted="Building an on-device "
      title="LLM app in Flutter."
      breadcrumb="Flutter on-device LLM architecture"
      lede="See how Blorple wraps llama.cpp and LiteRT-LM in Flutter, splits native ABIs, verifies SHA-256 hashes, and guards phone RAM."
      published="2026-11-30"
      schemaTitle="How we built an on-device LLM app in Flutter"
      schemaDescription="How Blorple wraps llama.cpp (llamadart) and LiteRT-LM behind clean Dart interfaces, packages split ABIs, verifies SHA-256 downloads, and estimates RAM."
      relatedPaths={[
        '/blog/gguf-vs-cactus-bundles',
        '/blog/best-local-llm-8gb-android',
        '/blog/how-we-benchmark-on-real-phones',
        '/blog/debug-signed-apks',
      ]}
      sources={[
        {
          label: 'pubspec.yaml dependencies',
          href: `${GITHUB_REPO}/blob/main/pubspec.yaml`,
        },
        { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
      ]}
      ctaTitle="Inspect the Flutter source."
      ctaBody="MIT licensed, pinned CI toolchain, and automated privacy regression suites."
    >
      <Prose>
        <p>
          Mobile inference libraries change quickly. Putting every engine behind
          a single Dart <code>InferenceService</code> interface let Blorple
          adopt <code>llama.cpp</code> (<code>llamadart</code> 0.21.0) and{' '}
          <code>LiteRT-LM</code> without rewriting chat state, tool calling, or
          context compaction.
        </p>

        <h2>1. Adapter boundaries keep engines replaceable</h2>
        <p>
          Blorple started on Cactus Flutter 1.3 before that plugin was archived
          in July 2026. Keeping Cactus behind its own adapter preserved Whisper
          transcription and legacy model folders while new text and vision
          models moved to <code>llama.cpp</code> and LiteRT-LM.
        </p>

        <h2>2. Split-ABI APKs keep downloads lean</h2>
        <p>
          Native C++ inference libraries add tens of megabytes per CPU
          architecture, so releases ship as per-ABI APKs:
        </p>
        <ul>
          <li>
            <strong><code>arm64-v8a</code>:</strong> ships{' '}
            <code>libllama.so</code>, LiteRT-LM support, and legacy{' '}
            <code>libcactus.so</code> for 64-bit Android phones.
          </li>
          <li>
            <strong><code>x86_64</code>:</strong> ships <code>llama.cpp</code>{' '}
            for desktop emulators and x86 devices.
          </li>
          <li>
            <strong><code>armeabi-v7a</code>:</strong> leaves out native model
            engines (~54 MB APK) to act as a client for remote Ollama or
            OpenAI-compatible servers on older 32-bit hardware.
          </li>
        </ul>

        <h2>3. Pinned hashes and header-based RAM checks</h2>
        <p>
          Multi-gigabyte downloads over mobile networks fail if truncated files
          go unnoticed. Starter catalog entries pin exact byte counts, SHA-256
          hashes, and licences, resuming partial transfers cleanly and rejecting
          corrupted files before registration.
        </p>
        <p>
          Before loading a model, <code>DeviceModelFitService</code> and{' '}
          <code>RuntimeMemoryEstimator</code> inspect the GGUF header alongside
          total device RAM and CPU core count. On-device <code>llama.cpp</code>{' '}
          defaults to a 4,096-token context, compacts older turns above 75%
          usage, retries at 2,048 tokens on low memory, and remembers safe
          context limits after any native crash.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* How we benchmark on real phones                                    */
/* ================================================================== */

export function RealPhoneBenchmarksPost() {
  return (
    <BlogArticle
      path="/blog/how-we-benchmark-on-real-phones"
      kicker="Benchmarks"
      muted="How we benchmark "
      title="local LLMs on real phones."
      breadcrumb="How we benchmark on real phones"
      lede="Run our open-source Flutter benchmark test on your own Android phone to measure load time, first-token latency, and thermal slowdown."
      published="2026-11-30"
      schemaTitle="How we benchmark local LLMs on Android phones"
      schemaDescription="Inside integration_test/llama_bench_test.dart and tool/bench_report.py: 4 consecutive rounds, 160 tokens, 2,048 context, CPU thermal logging, and in-app runs."
      relatedPaths={[
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/best-local-llm-8gb-android',
        '/blog/run-gguf-models-on-android',
        '/blog/building-flutter-on-device-llm-app',
      ]}
      sources={[
        {
          label: 'Benchmark integration test',
          href: `${GITHUB_REPO}/blob/main/integration_test/llama_bench_test.dart`,
        },
        {
          label: 'Benchmark report generator',
          href: `${GITHUB_REPO}/blob/main/tool/bench_report.py`,
        },
        {
          label: 'Device compatibility record',
          href: `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`,
        },
      ]}
      ctaTitle="Measure your own hardware."
      ctaBody="Run the built-in benchmark or integration test and contribute real numbers for your phone."
    >
      <Prose>
        <p>
          Desktop Android emulators run on workstation CPUs and hide mobile
          memory-bandwidth limits and thermal throttling. For example, an{' '}
          <code>x86_64</code> emulator ran Qwen3 0.6B at roughly 12 tok/s on a
          desktop processor, whereas a physical Pixel 10 (Tensor G5, 12 GB RAM,
          Android 17) reached an 18.8 tok/s median on CPU.
        </p>

        <h2>What the integration test measures</h2>
        <p>
          <code>integration_test/llama_bench_test.dart</code> loads a local{' '}
          <code>.gguf</code> file on a connected phone and runs four
          back-to-back generation rounds:
        </p>
        <ul>
          <li>
            <strong>4 consecutive rounds</strong> of up to 160 tokens each to
            expose thermal drops or OS scheduling pauses.
          </li>
          <li>
            <strong>2,048-token context, Q4_K_M quantization, CPU only</strong>,
            matching Blorple&apos;s default baseline.
          </li>
          <li>
            <strong>Load time, TTFT, median, best, and worst tok/s</strong>{' '}
            plus battery temperature before and after, logged as{' '}
            <code>BENCH &#123;json&#125;</code> lines.
          </li>
        </ul>

        <h2>Run the benchmark on your phone</h2>
        <pre>
          <code>{`adb push model.gguf /data/local/tmp/bench-model.gguf
flutter test integration_test/llama_bench_test.dart -d DEVICE \\
  --dart-define=MODEL_NAME=qwen3-0.6b \\
  --dart-define=ROUNDS=4 --dart-define=TOKENS=160 --dart-define=CTX=2048`}</code>
        </pre>
        <p>
          To test a single installed model without a computer, open{' '}
          <strong>Settings › System &amp; Updates › Benchmark</strong> inside
          Blorple and copy the summary straight to your clipboard.
        </p>

        <h2>Why worst-round speed matters</h2>
        <p>
          Peak numbers hide stalls. On our Pixel 10 run, Qwen3 0.6B peaked at
          24.7 tok/s with an 18.8 tok/s median, yet dipped to 1.8 tok/s on
          round three with battery temperature below 30 °C. Reporting median,
          best, and worst side by side shows what sustained chat actually feels
          like.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Audit network traffic with NetGuard                                */
/* ================================================================== */

export function AuditNetworkNetguardPost() {
  return (
    <BlogArticle
      path="/blog/audit-network-traffic-netguard"
      kicker="Verification"
      muted="Audit every network packet "
      title="with NetGuard."
      breadcrumb="Audit traffic with NetGuard"
      lede="Use NetGuard or PCAPdroid alongside Blorple's session audit log to verify that zero packets leave your phone in Strict Offline Mode."
      published="2026-11-30"
      schemaTitle="Audit Blorple network traffic on Android with NetGuard"
      schemaDescription="Verify zero background telemetry yourself by pairing Android NetGuard or PCAPdroid with Blorple's session audit log and Strict Offline Mode."
      relatedPaths={[
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/no-analytics-policy',
        '/blog/airplane-mode-ai-android-2026',
        '/blog/local-openai-api-android',
      ]}
      sources={[
        {
          label: 'Network policy manifest',
          href: `${GITHUB_REPO}/blob/main/assets/network_policy.json`,
        },
        {
          label: 'No-ads / no-analytics regression test',
          href: `${GITHUB_REPO}/blob/main/test/regressions/no_ads_or_analytics_test.dart`,
        },
      ]}
      ctaTitle="Verify every request yourself."
      ctaBody="Inspect the gateway source, run Strict Offline, and audit every connection in real time."
    >
      <Prose>
        <p>
          You do not have to take an offline app&apos;s privacy claims on trust.
          While CI tests in our repository block analytics SDKs and enforce
          per-hop redirect checks, you can watch live Android sockets on your
          own phone with NetGuard or PCAPdroid.
        </p>

        <h2>Step 1: Check Blorple&apos;s built-in audit log</h2>
        <p>
          App-managed HTTP traffic passes through <code>NetworkGateway</code>{' '}
          and <code>NetworkPolicyService</code>, governed by{' '}
          <code>assets/network_policy.json</code>. Enable{' '}
          <strong>Strict Offline Mode</strong> in{' '}
          <strong>Settings › Privacy &amp; Network</strong> and open the session
          audit log to inspect allowed loopback calls and blocked external
          requests.
        </p>

        <h2>Step 2: Capture OS sockets with NetGuard or PCAPdroid</h2>
        <ol>
          <li>
            <strong>Download a local model first</strong> on Wi-Fi (such as
            SmolLM2 360M or Qwen3 0.6B), then turn on{' '}
            <strong>Strict Offline Mode</strong> in Blorple.
          </li>
          <li>
            <strong>Start packet logging in NetGuard or PCAPdroid</strong>{' '}
            filtered to <code>app.blorple.android</code>.
          </li>
          <li>
            <strong>Run a full local session:</strong> chat with the model,
            query an imported PDF, and run the calculator tool. Confirm zero
            outbound internet connections appear.
          </li>
          <li>
            <strong>Trigger a blocked request:</strong> try searching Hugging
            Face with Strict Offline still on: Blorple refuses the call before
            opening a socket. Switch Strict Offline off and retry to see the
            exact host appear in both logs.
          </li>
        </ol>

        <h2>Why use both tools together</h2>
        <p>
          Strict Offline governs Blorple&apos;s own HTTP gateway, while a local
          VPN monitor such as NetGuard or PCAPdroid observes every socket across
          the Android process, including native libraries and third-party SDKs.
        </p>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Gemma 4 on Android, offline                                        */
/* ================================================================== */

export function Gemma4AndroidPost() {
  return (
    <BlogArticle
      path="/blog/run-gemma-4-on-android-offline"
      kicker="Guide"
      muted="Run Gemma 4 "
      title="offline on Android."
      breadcrumb="Run Gemma 4 offline on Android"
      lede="Download Gemma 4 E2B in LiteRT-LM format and run it on your Android phone with no internet connection."
      published="2026-12-02"
      schemaTitle="How to run Gemma 4 offline on Android"
      schemaDescription="Download Gemma 4 E2B in LiteRT-LM format and run it offline on Android with Blorple: exact file name, 2.6 GB storage, 3.4 GB RAM usage, and four setup steps."
      relatedPaths={[
        '/blog/best-local-llm-8gb-android',
        '/blog/run-gguf-models-on-android',
        '/blog/ai-coding-agent-on-android-termux',
        '/blog/airplane-mode-ai-android-2026',
      ]}
      sources={[
        {
          label: 'Gemma 4 E2B model card (LiteRT community)',
          href: 'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm',
        },
        {
          label: 'LiteRT-LM documentation for Gemma 4',
          href: 'https://developers.google.com/edge/litert-lm/models/gemma-4',
        },
        {
          label: 'Blorple known limitations',
          href: KNOWN_LIMITATIONS_URL,
        },
      ]}
      ctaTitle="Put a model in your pocket."
      ctaBody="Blorple runs LiteRT-LM and GGUF models on the phone, with no account and an MIT licence."
    >
      <Prose>
        <p>
          Gemma 4 E2B is Google&apos;s compact Apache 2.0 open model. Packaged
          in LiteRT-LM format, it runs directly on modern Android phones with
          no cloud backend. Once the file finishes downloading, chats work
          identically in airplane mode.
        </p>

        <h2>Requirements</h2>
      </Prose>

      <KeyValueTable
        headers={['Item', 'Detail']}
        rows={[
          {
            label: 'Model file',
            value: (
              <>
                <code>gemma-4-E2B-it.litertlm</code> from{' '}
                <code>litert-community/gemma-4-E2B-it-litert-lm</code>
              </>
            ),
          },
          {
            label: 'Free storage',
            value: 'About 2.6 GB (displayed as 2.41 GiB in the app).',
          },
          {
            label: 'RAM',
            value:
              'Used roughly 3.4 GB while chatting on a Pixel 10. Phones with 8 GB RAM or more fit it comfortably.',
          },
          { label: 'Account', value: 'None.' },
        ]}
      />

      <Prose>
        <h2>Set it up in four steps</h2>
        <ol>
          <li>
            <strong>Install the arm64-v8a APK</strong> from the{' '}
            <Link href="/download">download page</Link>.
          </li>
          <li>
            <strong>Open Model Store</strong> and filter to LiteRT-LM models.
            Select Gemma 4 E2B and pick <code>gemma-4-E2B-it.litertlm</code>{' '}
            (Blorple hides browser <code>-web.litertlm</code> and desktop Intel
            files automatically).
          </li>
          <li>
            <strong>Download over Wi-Fi.</strong> Blorple checks the file size
            against your phone&apos;s RAM before starting.
          </li>
          <li>
            <strong>Load the model and chat.</strong> Switch on{' '}
            <strong>Strict Offline Mode</strong> or airplane mode to verify it
            answers locally.
          </li>
        </ol>

        <h2>Speed and reasoning on a phone</h2>
        <p>
          The first message loads the model into memory, taking a couple of
          seconds longer than later turns; Blorple keeps the model resident when
          you switch apps. Because Gemma 4 can reason before answering, short
          direct prompts return fast while multi-step coding or tool prompts can
          take minutes on mobile hardware. Since v1.0.66, tool calls emitted
          inside Gemma 4&apos;s reasoning trace still surface the normal
          approval card.
        </p>

        <h2>Where Gemma 4 E2B fits best</h2>
        <ul>
          <li>
            <strong>Strong at:</strong> summarising imported notes or PDFs,
            rewriting drafts, explaining concepts, and writing short scripts.
          </li>
          <li>
            <strong>Weak at:</strong> live news without web search, unassisted
            arithmetic (Blorple routes sums to its calculator tool), and large
            multi-file repositories.
          </li>
          <li>
            <strong>On 4 GB or 6 GB phones:</strong> pick a smaller GGUF model
            such as Qwen3 0.6B or Qwen3 1.7B instead.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Coding agent on Android with Termux                                */
/* ================================================================== */

export function AndroidCodingAgentPost() {
  return (
    <BlogArticle
      path="/blog/ai-coding-agent-on-android-termux"
      kicker="Guide"
      muted="Run an AI coding agent "
      title="on Android with Termux."
      breadcrumb="AI coding agent on Android (Termux)"
      lede="Connect a model in Blorple to a real Termux shell on your phone so it can read, write, and run code with your approval."
      published="2026-12-02"
      schemaTitle="Run an AI coding agent on Android with Termux"
      schemaDescription="Pair Blorple Code with Termux over 127.0.0.1 using one setup command, five permission modes, multi-terminal shells, and command approval cards."
      relatedPaths={[
        '/blog/run-gemma-4-on-android-offline',
        '/blog/use-pc-ollama-lm-studio-from-android',
        '/blog/ollama-on-android-termux',
        '/blog/local-openai-api-android',
      ]}
      sources={[
        { label: 'Termux', href: 'https://github.com/termux/termux-app' },
        { label: 'Bridge source code', href: `${GITHUB_REPO}/tree/main/bridge` },
        { label: 'Setup script', href: 'https://www.blorple.app/setup.sh' },
        { label: 'Security policy', href: SECURITY_URL },
      ]}
      ctaTitle="Open a shell, ask for a script."
      ctaBody="Code mode is part of the free, MIT-licensed app. See the full walkthrough on the Code page."
    >
      <Prose>
        <p>
          Standard Android app sandboxes cannot run compilers, Git, or Python
          directly, while Termux provides a full Linux userland. Blorple Code
          links the two over a small Go loopback daemon bound strictly to{' '}
          <code>127.0.0.1</code> (with zero binaries bundled inside the APK),
          letting your chosen model work inside a real workspace folder on your
          phone.
        </p>

        <h2>Pair Termux in four steps</h2>
        <ol>
          <li>
            Install Termux (from F-Droid or GitHub Releases) and Blorple.
          </li>
          <li>
            Open <strong>Code</strong> from the Blorple sidebar, copy the setup
            line, and run it in Termux:
          </li>
        </ol>
        <pre>
          <code>
            curl -fsSL https://www.blorple.app/setup.sh -o ~/blorple-setup.sh
            &amp;&amp; bash ~/blorple-setup.sh
          </code>
        </pre>
        <ol start={3}>
          <li>
            The script verifies the bridge SHA-256 checksum, mints a 256-bit
            bearer token, acquires <code>termux-wake-lock</code>, and opens{' '}
            <code>blorple://pair</code>. Tap <strong>Pair bridge?</strong> to
            connect.
          </li>
          <li>
            Start a Code session and describe what to build. Install compilers
            or interpreters in Termux as needed (for example{' '}
            <code>pkg install python git</code>).
          </li>
        </ol>

        <h2>A real test on a Pixel 10</h2>
        <p>
          Running Gemma 4 E2B locally on a Pixel 10, we asked Code mode to
          write <code>squares.sh</code> printing the first five square numbers
          and run it with <code>bash</code>. In Manual mode, Blorple showed the
          full file diff for approval first, then showed an approval card for{' '}
          <code>bash squares.sh</code>, and returned <code>1, 4, 9, 16, 25</code>.
          With an on-device model reasoning through tool steps, expect multi-step
          coding runs to take a couple of minutes.
        </p>

        <h2>Five permission modes</h2>
      </Prose>

      <KeyValueTable
        headers={['Mode', 'Behaviour']}
        rows={[
          {
            label: 'Manual',
            value: 'Asks before every file write and shell command.',
          },
          {
            label: 'Accept edits',
            value: 'Applies workspace file writes automatically; asks before commands.',
          },
          {
            label: 'Plan',
            value: 'Read-only inspection; file writes and mutating commands are blocked.',
          },
          {
            label: 'Build',
            value: 'Allows standard workspace build and test commands automatically.',
          },
          {
            label: 'Bypass all',
            value:
              'Skips routine prompts after a warning dialog, while still holding catastrophic commands and sensitive Termux APIs.',
          },
        ]}
      />

      <Prose>
        <h2>Practical tips for phone coding</h2>
        <ul>
          <li>
            <strong>Keep Manual mode on first:</strong> inspect each shell
            command and path before tapping Approve.
          </li>
          <li>
            <strong>Scope tasks tightly:</strong> small phone models succeed far
            more often on one script or one bug fix than on sweeping refactors.
          </li>
          <li>
            <strong>Use the multi-terminal drawer:</strong> tap{' '}
            <code>+ New terminal</code> to run your own shell beside the agent
            and send terminal output back into chat with one tap.
          </li>
          <li>
            <strong>Pair a desktop model for big repos:</strong> connect Code
            mode to LM Studio or Ollama on your PC over Wi-Fi or Tailscale when
            you want 30B+ coding models driving your phone&apos;s shell.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Offline translator                                                 */
/* ================================================================== */

export function OfflineTranslatorPost() {
  return (
    <BlogArticle
      path="/blog/offline-translator-android"
      kicker="Guide"
      muted="Translate text and photos "
      title="offline on Android."
      breadcrumb="Offline translator on Android"
      lede="Download 30 MB language packs on Wi-Fi to translate 59 languages and camera text directly on your phone."
      published="2026-12-02"
      schemaTitle="How to translate text and photos offline on Android"
      schemaDescription="Translate 59 languages and camera photos offline on Android in Blorple: 30 MB language packs, Pixel 10 latency, and ML Kit diagnostic controls."
      relatedPaths={[
        '/blog/airplane-mode-ai-android-2026',
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/local-rag-pdf-android',
        '/blog/audit-network-traffic-netguard',
      ]}
      sources={[
        {
          label: 'ML Kit on-device translation',
          href: 'https://developers.google.com/ml-kit/language/translation',
        },
        {
          label: 'ML Kit data disclosure',
          href: 'https://developers.google.com/ml-kit/android-data-disclosure',
        },
        {
          label: 'Translator service source',
          href: `${GITHUB_REPO}/blob/main/lib/services/offline_translator_service.dart`,
        },
      ]}
      ctaTitle="Translate with the radio off."
      ctaBody="Download the packs you need on Wi-Fi, then translate anywhere."
    >
      <Prose>
        <p>
          Cloud translation apps send every sentence to a remote API. Blorple
          runs translation on your phone: download each language pack once on
          Wi-Fi, and every phrase or photo you translate stays on the handset.
        </p>

        <h2>Download language packs before your trip</h2>
        <ol>
          <li>
            Open <strong>Translator</strong> from the sidebar and review the
            first-use Google ML Kit consent prompt.
          </li>
          <li>
            Select your source and target languages and download their packs
            (59 supported languages, roughly 30 MB per pack).
          </li>
          <li>
            Type or paste text, or tap <strong>Camera</strong> or{' '}
            <strong>Photo</strong> to extract and translate signs, menus, and
            labels.
          </li>
        </ol>
        <p>
          Once the Spanish pack was installed on a Pixel 10, short English
          sentences translated in roughly 100 milliseconds with no network
          connection.
        </p>

        <h2>Privacy and Google ML Kit diagnostics</h2>
        <p>
          Your translated text never leaves the phone, and{' '}
          <strong>Strict Offline Mode</strong> blocks new pack downloads while
          active. However, Google&apos;s proprietary ML Kit SDK collects device
          and performance diagnostics. Blorple asks before enabling ML Kit on
          first use, and you can disable ML Kit anytime in{' '}
          <strong>Settings › Privacy &amp; Network</strong>.
        </p>

        <h2>Where compact packs work best</h2>
        <ul>
          <li>
            <strong>Everyday travel and chat:</strong> 30 MB models handle
            menus, transit signs, and short messages well, though idioms and
            dense technical prose are less accurate than multi-gigabyte LLMs.
          </li>
          <li>
            <strong>Camera OCR lighting:</strong> hold the camera steady in even
            light for clean text extraction.
          </li>
          <li>
            <strong>High-stakes documents:</strong> do not rely on compact
            machine translation alone for medical instructions or legal
            contracts.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Run GGUF models on Android                                         */
/* ================================================================== */

export function RunGgufAndroidPost() {
  return (
    <BlogArticle
      path="/blog/run-gguf-models-on-android"
      kicker="Guide"
      muted="How to run "
      title="GGUF models on Android."
      breadcrumb="Run GGUF models on Android"
      lede="Download a quantized GGUF model from Hugging Face or import a .gguf file from phone storage and run it offline in Blorple."
      published="2026-12-02"
      schemaTitle="How to run GGUF models on Android"
      schemaDescription="Step-by-step guide to running .gguf models on Android with llama.cpp in Blorple: picking Q4_K_M quantizations, searching Hugging Face, importing local files, and tuning context."
      relatedPaths={[
        '/blog/best-local-llm-8gb-android',
        '/blog/run-gemma-4-on-android-offline',
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/gguf-vs-cactus-bundles',
      ]}
      sources={[
        {
          label: 'Hugging Face GGUF format guide',
          href: 'https://huggingface.co/docs/hub/gguf',
        },
        {
          label: 'llama.cpp repository',
          href: 'https://github.com/ggml-org/llama.cpp',
        },
        {
          label: 'Blorple Hugging Face GGUF filter',
          href: `${GITHUB_REPO}/blob/main/lib/services/huggingface_service.dart`,
        },
        {
          label: 'Blorple GGUF header and sandbox importer',
          href: `${GITHUB_REPO}/blob/main/lib/services/model_storage_service.dart`,
        },
      ]}
      ctaTitle="Load your first GGUF on Android."
      ctaBody="Download a SHA-256-verified starter model or import any .gguf file from phone storage."
    >
      <Prose>
        <p>
          GGUF is the single-file weight format used by <code>llama.cpp</code>.
          Most open-weight releases on Hugging Face publish quantized{' '}
          <code>.gguf</code> files within hours of launch, and any modern 64-bit
          Android phone (<code>arm64-v8a</code>) can run them locally without
          Termux or a PC.
        </p>

        <h2>Pick a quantization that fits mobile RAM</h2>
        <p>
          A raw 16-bit checkpoint is too large and memory-bandwidth heavy for a
          phone. Quantization compresses weights down to 4 to 8 bits per
          parameter. When Blorple lists files from a Hugging Face repository, it
          sorts mobile-friendly quantizations to the top:
        </p>
      </Prose>

      <KeyValueTable
        headers={['Quantization', 'When to pick it on Android']}
        rows={[
          {
            label: 'Q4_K_M',
            value:
              'Default choice. Best balance of answer quality, file size, and speed across 0.6B to 4B models.',
          },
          {
            label: 'Q4_K_S / IQ4_XS / IQ4_NL',
            value:
              'Slightly smaller than Q4_K_M when your phone is tight on RAM or storage.',
          },
          {
            label: 'Q5_K_M',
            value:
              'Higher precision at roughly 15% more RAM than Q4_K_M; sensible for tiny 0.5B to 1B models.',
          },
          {
            label: 'Q8_0',
            value:
              'Near-lossless 8-bit weights, nearly double the size of Q4_K_M. Best reserved for small vision models such as SmolVLM 500M.',
          },
        ]}
      />

      <Prose>
        <h2>Three ways to load a GGUF model in Blorple</h2>
        <p>
          Install the <code>arm64-v8a</code> APK from the{' '}
          <Link href="/download">download page</Link> (the 32-bit{' '}
          <code>armeabi-v7a</code> build omits <code>libllama.so</code> and only
          connects to remote servers), then tap the model pill at the top of
          Chat to open <strong>Set up a model</strong>:
        </p>
        <ol>
          <li>
            <strong>Download a pinned starter model:</strong> tap{' '}
            <strong>Download On-Device Model</strong> to pick from 10
            hand-checked GGUF entries ranging from SmolLM2 360M (258 MB) to
            Qwen3 4B (2.33 GiB), plus SmolVLM 500M with its companion vision
            projector. Every starter entry verifies exact byte size and SHA-256
            digest before registering.
          </li>
          <li>
            <strong>Search Hugging Face in Model Store:</strong> browse any
            public GGUF repository (or add a Hugging Face token in secure
            storage for gated repos). Blorple automatically hides standalone{' '}
            <code>mmproj*.gguf</code> vision projectors and secondary split
            shards such as <code>-00002-of-00003.gguf</code> so you cannot
            accidentally download an unrunnable file.
          </li>
          <li>
            <strong>Import a .gguf file from phone storage:</strong> if you
            already copied a <code>.gguf</code> file onto your phone over USB,
            tap <strong>Import Local .gguf File</strong>. Blorple checks the
            4-byte <code>GGUF</code> magic header (<code>0x47 0x47 0x55 0x46</code>)
            and copies the file atomically into its own sandbox folder so
            Android scoped-storage permissions never expire.
          </li>
        </ol>

        <h2>Context window, KV cache, and CPU defaults</h2>
        <ul>
          <li>
            <strong>4,096-token default context:</strong> Blorple loads GGUF
            models at 4,096 tokens by default, compacts older chat turns above
            75% usage, and automatically retries at 2,048 tokens if a large
            model hits memory limits on load.
          </li>
          <li>
            <strong>KV cache quantization:</strong> in the context sheet you can
            switch KV cache keys and values from <code>F16</code> to{' '}
            <code>Q8_0</code> (cutting KV memory roughly in half) or{' '}
            <code>Q4_0</code> (roughly a quarter) to leave more room for long
            chats or PDF passages.
          </li>
          <li>
            <strong>CPU baseline:</strong> GGUF models run on the CPU by default
            because mobile Vulkan drivers vary widely across chipsets; GPU
            offloading remains an opt-in setting.
          </li>
          <li>
            <strong>Vision models need their projector:</strong> multimodal GGUF
            models require a matching <code>mmproj*.gguf</code> file in the same
            model folder. Starter SmolVLM downloads both files together; the
            camera button stays disabled whenever no vision projector is loaded.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Best local LLM for an 8 GB Android phone                           */
/* ================================================================== */

export function BestLocalLlm8GbAndroidPost() {
  return (
    <BlogArticle
      path="/blog/best-local-llm-8gb-android"
      kicker="Guide"
      muted="Best local LLMs "
      title="for an 8 GB Android phone."
      breadcrumb="Best local LLMs for 8 GB Android"
      lede="See how much memory an 8 GB Android phone actually leaves for an LLM, and pick the 1.7B to 4B models that run without crashing."
      published="2026-12-02"
      schemaTitle="Best local LLMs for an 8 GB Android phone"
      schemaDescription="How Android splits 8 GB of RAM between the OS, model weights, and KV cache, and which 1.7B to 4B GGUF and LiteRT-LM models fit comfortably."
      relatedPaths={[
        '/blog/run-gguf-models-on-android',
        '/blog/run-gemma-4-on-android-offline',
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/local-rag-pdf-android',
      ]}
      sources={[
        {
          label: 'Android memory management overview',
          href: 'https://developer.android.com/topic/performance/memory-overview',
        },
        {
          label: 'Blorple runtime memory estimator',
          href: `${GITHUB_REPO}/blob/main/lib/services/memory_estimator.dart`,
        },
        {
          label: 'Blorple device model-fit service',
          href: `${GITHUB_REPO}/blob/main/lib/services/device_model_fit_service.dart`,
        },
        {
          label: 'Qwen3 4B GGUF on Hugging Face',
          href: 'https://huggingface.co/unsloth/Qwen3-4B-GGUF',
        },
        {
          label: 'Phi-4 mini Instruct GGUF on Hugging Face',
          href: 'https://huggingface.co/unsloth/Phi-4-mini-instruct-GGUF',
        },
      ]}
      ctaTitle="Check what fits your phone."
      ctaBody="Blorple reads your phone's RAM and CPU cores to highlight models that fit without guessing."
    >
      <Prose>
        <p>
          An 8 GB Android phone never has 8 GB free for a model. Android&apos;s
          kernel, system UI, Google Play services, and background apps hold
          roughly 2.5 to 3.5 GB at all times, which is why loading a 7B or 8B{' '}
          <code>Q4_K_M</code> file (~4.5 to 5 GB of weights alone) triggers
          stutters or an immediate out-of-memory kill.
        </p>

        <h2>Where your 8 GB of RAM actually goes</h2>
        <p>
          Before loading a model, Blorple&apos;s{' '}
          <code>RuntimeMemoryEstimator</code> calculates{' '}
          <code>total = weights + KV cache + compute buffer</code> from the GGUF
          header. On an 8 GB handset (the <code>8 to 12 GB</code> tier),{' '}
          <code>DeviceModelFitService</code> caps the safe runtime budget at 68%
          of physical RAM (<strong>5.44 GB</strong>) and reserves about 28% of
          that budget for the 4,096-token KV cache and compute buffers.
        </p>
        <p>
          That leaves up to <strong>3.9 GiB</strong> for the model file on
          8-core 64-bit chips (or <strong>2.5 GiB</strong> on 6-core chips),
          putting <strong>1.7B to 4B 4-bit models</strong> right in the sweet
          spot.
        </p>

        <h2>Top models that fit an 8 GB phone</h2>
      </Prose>

      <KeyValueTable
        headers={['Model and file', 'Size and best use']}
        rows={[
          {
            label: 'Qwen3 4B (Qwen3-4B-Q4_K_M.gguf)',
            value:
              '2.33 GiB, Apache-2.0. Strongest all-round writing, multilingual chat, and tool use in the starter catalog.',
          },
          {
            label: 'Phi-4 mini Instruct (Phi-4-mini-instruct-Q4_K_M.gguf)',
            value:
              '2.32 GiB, MIT. Strong structured reasoning, logic, maths, and compact code snippets.',
          },
          {
            label: 'Gemma 3 4B (gemma-3-4b-it-Q4_K_M.gguf)',
            value:
              '2.32 GiB, Gemma Terms of Use. Clean prose rewriting and summarisation (runs text-only in this GGUF entry).',
          },
          {
            label: 'Gemma 4 E2B (gemma-4-E2B-it.litertlm)',
            value:
              '2.41 GiB, Apache-2.0. LiteRT-LM format; used roughly 3.4 GB of app RAM during Pixel 10 chat tests.',
          },
          {
            label: 'Llama 3.2 3B (Llama-3.2-3B-Instruct-Q4_K_M.gguf)',
            value:
              '1.88 GiB, Llama 3.2 Community License. Leaves extra headroom when heavy apps stay open in the background.',
          },
          {
            label: 'Qwen3 1.7B (Qwen3-1.7B-Q4_K_M.gguf)',
            value:
              '1.03 GiB, Apache-2.0. Snappy everyday model; measured at 14.9 tok/s median on a Pixel 10 CPU.',
          },
          {
            label: 'SmolVLM 500M (Q8_0 + mmproj)',
            value:
              '520 MB combined, Apache-2.0. Reads attached photos and screenshots locally with minimal RAM.',
          },
        ]}
      />

      <Prose>
        <h2>A plain note on speed numbers</h2>
        <p>
          In our repository benchmarks (<Link href="/benchmarks">Pixel 10</Link>
          ), only the five 360M to 1.7B GGUF models have published multi-round
          tok/s tables so far, alongside Gemma 4 E2B chat runs. The 3B and 4B
          starter GGUFs above are verified by SHA-256 and sized for 8 GB memory
          ceilings, and you can measure exact tok/s on your own chip in{' '}
          <strong>Settings › System &amp; Updates › Benchmark</strong>.
        </p>

        <h2>Three ways to prevent mid-chat crashes</h2>
        <ul>
          <li>
            <strong>Stick to Q4_K_M or Q4_K_S:</strong> jumping to{' '}
            <code>Q8_0</code> on a 4B model pushes weights past 4 GB and crowds
            out Android&apos;s page cache.
          </li>
          <li>
            <strong>Quantize the KV cache for long chats:</strong> switching KV
            cache type to <code>Q8_0</code> or <code>Q4_0</code> in the context sheet
            shrinks context memory without changing model weights.
          </li>
          <li>
            <strong>Heed the fit warning:</strong> Blorple warns when a
            model&apos;s estimated footprint exceeds your safe budget (while
            still letting you tap <em>Download Anyway</em> or{' '}
            <em>Continue Anyway</em>) and only hard-blocks files that exceed
            85% of total device RAM.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Use PC Ollama or LM Studio from Android                            */
/* ================================================================== */

export function PcOllamaLmStudioAndroidPost() {
  return (
    <BlogArticle
      path="/blog/use-pc-ollama-lm-studio-from-android"
      kicker="Guide"
      muted="Use your PC's LM Studio or Ollama "
      title="from an Android phone."
      breadcrumb="Use PC LM Studio or Ollama on Android"
      lede="Connect Blorple on Android to LM Studio or Ollama on your computer over home Wi-Fi or Tailscale to run desktop-sized models from your phone."
      published="2026-12-02"
      schemaTitle="Use your PC's LM Studio or Ollama from an Android phone"
      schemaDescription="Step-by-step setup to connect Blorple on Android to LM Studio (port 1234) or Ollama (port 11434) running on a PC or Mac over LAN Wi-Fi or Tailscale."
      relatedPaths={[
        '/blog/ollama-on-android-termux',
        '/blog/ai-coding-agent-on-android-termux',
        '/blog/local-openai-api-android',
        '/blog/strict-offline-is-not-airplane-mode',
      ]}
      sources={[
        {
          label: 'LM Studio OpenAI-compatible API docs',
          href: 'https://lmstudio.ai/docs/app/api',
        },
        {
          label: 'Ollama networking FAQ',
          href: 'https://docs.ollama.com/faq',
        },
        {
          label: 'Tailscale 100.x IP addresses',
          href: 'https://tailscale.com/docs/concepts/tailscale-ip-addresses',
        },
        {
          label: 'Blorple network policy (LAN and Tailscale HTTP rules)',
          href: `${GITHUB_REPO}/blob/main/lib/services/network_policy_service.dart`,
        },
      ]}
      ctaTitle="Pair your desktop GPU with your phone."
      ctaBody="Switch between on-device offline models and your home LM Studio or Ollama server from one model picker."
    >
      <Prose>
        <p>
          LM Studio has no official Android app, and phone RAM tops out around
          4B models on most handsets. Connecting Blorple to LM Studio or Ollama
          on your PC lets you drive 14B, 32B, or 70B models on desktop hardware
          while keeping chat history, local PDF search, personas, and Termux
          Code mode on your phone. Even older 32-bit <code>armeabi-v7a</code>{' '}
          phones work as full clients.
        </p>

        <h2>Option A: Connect to LM Studio (port 1234)</h2>
        <ol>
          <li>
            On your PC or Mac, open LM Studio, load a model, open the{' '}
            <strong>Developer / Local Server</strong> tab, enable{' '}
            <strong>Serve on Local Network</strong> (<code>0.0.0.0</code>), and
            start the server on port <code>1234</code>.
          </li>
          <li>
            Find your computer&apos;s private LAN IP address (run{' '}
            <code>ipconfig</code> on Windows or <code>ip a</code> /{' '}
            <code>ifconfig</code> on Linux and macOS; look for{' '}
            <code>192.168.x.x</code> or <code>10.x.x.x</code>) and allow TCP{' '}
            <code>1234</code> on your private network in your OS firewall.
          </li>
          <li>
            In Blorple on the same Wi-Fi, tap the top model pill and choose{' '}
            <strong>Set up a model › OpenAI-Compatible Server</strong> (which
            pre-fills <code>LM Studio</code>).
          </li>
          <li>
            Enter <code>http://YOUR_PC_IP:1234/v1</code>, type the loaded model
            identifier, leave the API key blank unless you enabled auth in LM
            Studio (stored in Android secure storage), and tap Connect.
          </li>
        </ol>

        <h2>Option B: Connect to Ollama on your PC (port 11434)</h2>
        <ol>
          <li>
            Ollama binds to <code>127.0.0.1:11434</code> by default, which hides
            it from your Wi-Fi network. Set{' '}
            <code>OLLAMA_HOST=0.0.0.0:11434</code> in your environment
            variables, restart Ollama, and allow TCP <code>11434</code> from
            your home subnet in your computer&apos;s firewall.
          </li>
          <li>
            In Blorple, tap{' '}
            <strong>Set up a model › Connect Local Ollama</strong>, enter{' '}
            <code>http://YOUR_PC_IP:11434</code>, and save.
          </li>
          <li>
            Open the model picker to select any tag returned by your PC. See the{' '}
            <Link href="/use-cases/ollama-android-client">
              Ollama Android client guide
            </Link>{' '}
            for platform-specific firewall notes.
          </li>
        </ol>

        <h2>Reach your PC away from home with Tailscale</h2>
        <p>
          Never port-forward unauthenticated port <code>1234</code> or{' '}
          <code>11434</code> on your home router. Instead, install Tailscale on
          both your computer and your Android phone, then replace{' '}
          <code>YOUR_PC_IP</code> with your computer&apos;s{' '}
          <code>100.x.y.z</code> Tailscale address or <code>.ts.net</code>{' '}
          MagicDNS hostname.
        </p>
        <p>
          Since v1.0.65, Blorple&apos;s <code>NetworkPolicyService</code> allows
          plain <code>http://</code> strictly for loopback, private LAN ranges
          (<code>10.0.0.0/8</code>, <code>172.16.0.0/12</code>,{' '}
          <code>192.168.0.0/16</code>), local mDNS names (<code>.local</code>,{' '}
          <code>.lan</code>, <code>.home.arpa</code>), and Tailscale (
          <code>100.64.0.0/10</code> and <code>.ts.net</code>), while rejecting
          plain <code>http://</code> to public internet addresses.
        </p>

        <h2>Two settings to check if connection fails</h2>
        <ul>
          <li>
            <strong>Turn off Strict Offline Mode:</strong> Strict Offline blocks
            all non-loopback traffic, including home Wi-Fi LAN and Tailscale
            addresses. Switch it back on when you return to on-device models.
          </li>
          <li>
            <strong>Image attachments:</strong> OpenAI-compatible servers enable
            the photo button only when vision support is switched on for that
            provider entry, while Ollama connections keep image input disabled
            because Ollama&apos;s tags endpoint does not report vision support.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Offline Whisper transcription and voice dictation on Android       */
/* ================================================================== */

export function WhisperOfflineVoiceAndroidPost() {
  return (
    <BlogArticle
      path="/blog/whisper-offline-voice-android"
      kicker="Guide"
      muted="Offline Whisper transcription "
      title="and voice dictation on Android."
      breadcrumb="Whisper & offline voice on Android"
      lede="Transcribe voice recordings and audio files offline with Whisper Tiny in Blorple, and set up Android's speech engine for offline live dictation."
      published="2026-12-02"
      schemaTitle="Offline Whisper transcription and voice dictation on Android"
      schemaDescription="How Blorple runs Whisper Tiny offline for voice recordings and audio files in Audio Workspace, and how live chat dictation uses Android's speech service."
      relatedPaths={[
        '/blog/airplane-mode-ai-android-2026',
        '/blog/offline-translator-android',
        '/blog/strict-offline-is-not-airplane-mode',
        '/blog/local-rag-pdf-android',
      ]}
      sources={[
        {
          label: 'OpenAI Whisper repository',
          href: 'https://github.com/openai/whisper',
        },
        {
          label: 'Android SpeechRecognizer API reference',
          href: 'https://developer.android.com/reference/android/speech/SpeechRecognizer',
        },
        {
          label: 'Blorple Whisper audio transcription service',
          href: `${GITHUB_REPO}/blob/main/lib/services/audio_transcription_service.dart`,
        },
        {
          label: 'Blorple live STT and neural TTS provider',
          href: `${GITHUB_REPO}/blob/main/lib/features/chat/presentation/providers/audio_provider.dart`,
        },
      ]}
      ctaTitle="Transcribe audio on your own phone."
      ctaBody="Install Whisper Tiny once on Wi-Fi and transcribe recordings inside the app sandbox with no cloud upload."
    >
      <Prose>
        <p>
          People searching for offline voice AI on Android usually want one of
          two things: transcribing recorded voice memos and audio files on the
          device, or dictating live into a chat box without sending audio to a
          cloud server. Blorple handles both, using two separate mechanisms you
          should understand before going offline.
        </p>

        <h2>Two separate voice paths in Blorple</h2>
      </Prose>

      <KeyValueTable
        headers={['Feature', 'Engine and offline behaviour']}
        rows={[
          {
            label: 'Audio Workspace (recordings and files)',
            value: (
              <>
                Runs OpenAI&apos;s <code>whisper-tiny</code> bundle directly on
                the phone inside <code>models/whisper-tiny</code>. Works
                completely offline once installed.
              </>
            ),
          },
          {
            label: 'Chat mic button and Voice Mode',
            value:
              'Uses Android’s system SpeechRecognizer (speech_to_text). Offline operation depends on the speech engine and offline packs installed in Android settings.',
          },
          {
            label: 'Spoken AI replies (TTS)',
            value:
              'Plays through an imported local neural TTS model (llamadart TextToSpeechEngine) when configured, or falls back to Android’s system TTS voice.',
          },
        ]}
      />

      <Prose>
        <h2>Transcribe recordings and audio files with Whisper Tiny</h2>
        <ol>
          <li>
            Open <strong>Audio Workspace</strong> and tap Set up on the{' '}
            <strong>Whisper Tiny speech model</strong> card while on Wi-Fi.
            Blorple downloads and validates the bundle through its audited{' '}
            <code>NetworkGateway</code> (silent background SDK downloads are
            disabled in code).
          </li>
          <li>
            Record a voice note directly in Audio Workspace or pick an existing{' '}
            <code>.wav</code>, <code>.mp3</code>, <code>.m4a</code>,{' '}
            <code>.aac</code>, or <code>.flac</code> file from storage.
          </li>
          <li>
            Choose <strong>Auto Detect</strong> or lock one of eight languages
            (English, Spanish, Chinese, Japanese, Korean, Hindi, German, or
            French) and start transcription.
          </li>
          <li>
            Copy the finished Markdown transcript to your clipboard or paste it
            into a local chat for summarisation.
          </li>
        </ol>

        <h2>Keep live chat dictation and Voice Mode offline</h2>
        <p>
          Tapping the microphone in the chat composer or opening hands-free{' '}
          <strong>Voice Mode</strong> (which loops through listening, thinking,
          and speaking with tap-to-interrupt barge-in and stops automatically
          after three silent turns) delegates recognition to Android&apos;s
          installed speech service rather than Whisper.
        </p>
        <p>
          To dictate live in airplane mode, open your phone&apos;s Android
          system settings before travelling and download an offline speech
          recognition language pack (or switch Android&apos;s default voice
          input provider to a dedicated local recognizer). Test a short spoken
          prompt in airplane mode to confirm your handset&apos;s speech engine
          does not require a network connection.
        </p>

        <h2>Practical limits to keep in mind</h2>
        <ul>
          <li>
            <strong>Plain transcript output:</strong> the current{' '}
            <code>whisper-tiny</code> runtime returns full transcript text and
            processing time, without per-word timestamps or speaker diarization.
          </li>
          <li>
            <strong>Compact model accuracy:</strong> Whisper Tiny is fast and
            small enough for phone RAM, so clear close-mic speech transcribes
            much better than noisy rooms or overlapping voices.
          </li>
          <li>
            <strong>Hardware testing scope:</strong> the transcription pipeline
            is unit tested in CI, while microphone gain and Bluetooth headset
            routing across diverse Android OEMs have not been formally
            benchmarked.
          </li>
        </ul>
      </Prose>
    </BlogArticle>
  );
}

/* ================================================================== */
/* Millie 2: a 177B model on an iPhone (r/LocalLLM community post)    */
/* ================================================================== */

const MILLIE_THREAD =
  'https://www.reddit.com/r/LocalLLM/comments/1ybd0lu/i_got_a_177b_model_running_on_my_iphone_at_10/';
const MILLIE_RUNTIME = 'https://github.com/llmsforall/millie-runtime#millie-2';
const MILLIE_PAPER = 'https://arxiv.org/abs/2611.41874';

function RedditUser({ name }: { name: string }) {
  return (
    <a href={`https://www.reddit.com/user/${name}/`} rel="noopener noreferrer">
      u/{name}
    </a>
  );
}

function ThreadQuote({ by, children }: { by: string; children: ReactNode }) {
  return (
    <blockquote>
      <p>{children}</p>
      <cite>
        <RedditUser name={by} /> on r/LocalLLM
      </cite>
    </blockquote>
  );
}

const MILLIE_FAQ = [
  {
    question: 'Can you run a 100B+ model on a phone?',
    answer:
      'Yes, with MoE expert streaming and attention streaming. Millie 2 runs an adapted 177B model (Qwen 3.8 Flash Next) on a 12 GB RAM iPhone 18 Pro at 14 tok/s on short prompts and 10 tok/s at 1M context by keeping weights and an 8-bit KV cache on storage. Prefilling a new long document runs at about 60 tok/s.',
  },
  {
    question: 'How much storage does Millie 2 need?',
    answer:
      'According to its author, 37 GB for the ternary build or 56 GB for the Q3 build, plus 13 GB for the attention cache when streaming at 1M context. That is about 50 GB or 69 GB in total.',
  },
  {
    question: 'Does running an LLM on a phone drain the battery?',
    answer:
      'Yes. Continuous Millie 2 inference lasts about 3 hours on an iPhone 18 Pro. Battery drain is a big reason many people run large models on a home server and connect from their phone over LAN or Tailscale.',
  },
  {
    question: 'Is it better to run models on the phone or on a home server?',
    answer:
      'A home server running Ollama or an OpenAI-compatible API saves phone storage and battery and handles large models when you have a connection. A smaller model in phone RAM works offline anywhere. Many people use one app that does both.',
  },
  {
    question: 'Can I run a local LLM on Android?',
    answer:
      'Yes. Millie 2 ran on an iPhone, but on Android you can run GGUF (llama.cpp) and Gemma (LiteRT-LM) models offline with free MIT apps like Blorple, which also connects to Ollama or any OpenAI-compatible server.',
  },
];

export function Millie2IphonePost() {
  return (
    <BlogArticle
      path="/blog/millie-2-177b-iphone-local-llm"
      kicker="Community"
      muted="A 177B model on an iPhone at 10 tok/s, "
      title="and the debate it started."
      breadcrumb="Millie 2: 177B on an iPhone"
      lede="Millie 2 streams a 177B model from storage on an iPhone 18 Pro with 1M tokens of context. Here is how it works, what it costs in storage and battery, and what r/LocalLLM thought."
      published="2026-12-03"
      schemaTitle="Run a 177B model on iPhone: how Millie 2 hits 10 tok/s"
      schemaDescription="Millie 2 runs a 177B model on an iPhone 18 Pro at 10 tok/s with 1M context. Real storage, battery and prefill limits, plus the phone vs home server debate."
      relatedPaths={[
        '/blog/use-pc-ollama-lm-studio-from-android',
        '/blog/best-local-llm-8gb-android',
        '/blog/pixel-10-llama-cpp-benchmark',
        '/blog/local-rag-pdf-android',
      ]}
      sources={[
        { label: 'r/LocalLLM thread by u/vacuumdecay0', href: MILLIE_THREAD },
        { label: 'millie-runtime: code, weights and setup', href: MILLIE_RUNTIME },
        { label: 'Millie 2 methods paper (arXiv:2611.41874)', href: MILLIE_PAPER },
      ]}
      ctaTitle="Local AI on Android, offline or from your home server."
      ctaBody="Run small models on the phone, or connect to Ollama and any OpenAI-compatible server from the same app. Free, MIT, no account."
    >
      <JsonLd data={faqPage(MILLIE_FAQ)} />
      <Prose>
        <p>
          A 177-billion-parameter model answering a question from 900,000
          tokens back in an FDA document is not what people expect from a
          phone. That is what <RedditUser name="vacuumdecay0" /> shared in{' '}
          <a href={MILLIE_THREAD} rel="noopener noreferrer">
            this r/LocalLLM thread
          </a>
          : Millie 2, an adapted Qwen 3.8 Flash Next (177B) running on an
          iPhone 18 Pro at 14 tok/s on a short prompt and 10 tok/s at 1M
          context.
        </p>
        <p>
          About 18 hours in, the thread had 405 upvotes and 111 comments. Some
          people wanted to know how a model this size runs on a phone with 12
          GB of RAM. Others questioned the idea itself: why spend up to 69 GB
          of storage and a battery that lasts three hours instead of talking to
          a home server?
        </p>
        <p>
          All credit for the work goes to u/vacuumdecay0, who released the
          weights, the code and the paper:
        </p>
        <ul>
          <li>
            Code, weights and setup:{' '}
            <a href={MILLIE_RUNTIME} rel="noopener noreferrer">
              github.com/llmsforall/millie-runtime
            </a>
          </li>
          <li>
            Methods paper:{' '}
            <a href={MILLIE_PAPER} rel="noopener noreferrer">
              arXiv:2611.41874
            </a>
          </li>
        </ul>

        <h2>How expert streaming and attention streaming work</h2>
        <p>
          A 177B model does not fit in phone RAM, even at 1-bit, as{' '}
          <RedditUser name="MeetRepulsive6447" /> pointed out. The{' '}
          <a href={MILLIE_PAPER} rel="noopener noreferrer">
            methods paper
          </a>{' '}
          puts the compressed weights plus 1M-token attention data at about
          69.5 GB, running on a phone with 12 GB of RAM. The trick is to keep
          most of it on flash storage and read only what each token needs. The
          author summed it up like this:
        </p>
        <ThreadQuote by="vacuumdecay0">
          The short summary is, keep the model and attention kv on the disk,
          only load what you need for each token, tweak the model so less
          weights and attention kv needs to be loaded at each token (because
          disk reads are slow), and train the model to recover from those
          changes so that you still get strong performance.
        </ThreadQuote>
        <p>
          The{' '}
          <a href={MILLIE_RUNTIME} rel="noopener noreferrer">
            millie-runtime
          </a>{' '}
          builds on <code>llama.cpp</code>. Four pieces do the work:
        </p>
        <ul>
          <li>
            <strong>Expert streaming.</strong> A Mixture-of-Experts model only
            uses some of its weights per token. Millie 2 reuses experts already
            in RAM and starts the other reads early, so most of the wait hides
            behind compute.
          </li>
          <li>
            <strong>Attention streaming.</strong> Instead of holding the whole
            KV cache in RAM, it streams the blocks it needs from storage. The
            paper calls this Residency-Biased Attention.
          </li>
          <li>
            <strong>8-bit KV cache.</strong> When <RedditUser name="chyuhua" />{' '}
            asked whether 1M context meant a 4-bit KV cache, the author said it
            is 8-bit, because streaming from disk means it does not need heavy
            compression.
          </li>
          <li>
            <strong>Recovery training.</strong> After changing the model so it
            reads less per token, it is trained to win back the accuracy.
          </li>
        </ul>

        <h2>The numbers, and the real limits</h2>
        <ul>
          <li>
            <strong>Speed:</strong> 14 tok/s on a short prompt and 10 tok/s at
            1M context (14.1 and 9.9 in the paper).
          </li>
          <li>
            <strong>Prefill at 1M context:</strong> about 60 tok/s. The demo
            used a KV cache saved after prefilling on the phone.
          </li>
          <li>
            <strong>Storage:</strong> 37 GB for the ternary build or 56 GB for
            Q3, plus 13 GB of attention cache at 1M context, per the
            author&apos;s reply to <RedditUser name="Same_Ad6521" />.{' '}
            <RedditUser name="onebyamsey" /> was quick to spot the Q3 and
            ternary builds.
          </li>
          <li>
            <strong>Battery:</strong> about 3 hours of continuous running on an
            iPhone 18 Pro, in reply to <RedditUser name="asimovreak" />.
            Long-term battery wear was not measured.
          </li>
          <li>
            <strong>Benchmark:</strong> on a 70-task WebArena Lite subset served
            from the iPhone, Millie 2 finished 45 tasks, against 43 for the
            parent model on a server.
          </li>
        </ul>

        <h3>Long documents take a while to load</h3>
        <p>
          <RedditUser name="kr4ckhe4d" /> dared the author to fill the context
          past 128K. The demo already used 1M tokens, but from a saved cache.
          When <RedditUser name="Designer_Platypus_73" /> asked about the wait
          before the first token, the author was frank:
        </p>
        <ThreadQuote by="vacuumdecay0">
          It would make more sense if you had a large document you wanted to
          reuse to answer lots of questions, or if you had a very long
          conversation thread you wanted to maintain without resetting. A large
          document per question wouldn&apos;t be so practical.
        </ThreadQuote>

        <h3>No audio input</h3>
        <p>
          Answering <RedditUser name="YouDue3062" />, the author said Millie 2
          has vision but no audio encoder, because none was released with the
          parent model. Speech output would need a small separate TTS model
          next to it.
        </p>

        <h2>The debate: phone or home server?</h2>
        <p>
          People liked the engineering, but split on what makes a local model
          useful on a phone.
        </p>

        <h3>Battery says: use a home server</h3>
        <ThreadQuote by="WonderfulEagle7096">
          It&apos;s a cool experiment, but even if you don&apos;t mind low tps,
          you don&apos;t want to run LLMs on a small phone battery. A realistic
          local LLM solution is a home server running a model and the phone (+
          other devices) connecting to it via tailscale.
        </ThreadQuote>
        <p>
          If you have a PC or GPU box at home, this keeps the phone cool and
          saves 50 to 69 GB of storage.
        </p>

        <h3>A fast 30B MoE with tools instead</h3>
        <ThreadQuote by="batmanButthole">
          What I&apos;d want is a 30B ish Q4 MOE model generating 50tps, in a
          real useful harness with lots of tools, within the confines of an iOS
          app.
        </ThreadQuote>
        <p>
          <RedditUser name="Dramatic-Air6027" /> doubted a phone can reach that
          speed but said it was worth trying, especially with a reportedly
          leaked Qwen 4 35B A3B. <RedditUser name="no1nu" /> suggested wiring
          the model into native iOS tools, and joked it might replace Siri.
        </p>

        <h3>10 tok/s is fine for chat</h3>
        <ThreadQuote by="myreala">
          On a phone, you&apos;re not going to use the model for agentic
          coding. Most likely it will be just response and chat, for which 10
          tokens per second is actually pretty decent speed.
        </ThreadQuote>
        <p>
          That was the most upvoted comment. Offline, more built-in knowledge
          can matter more than raw speed.
        </p>

        <h3>Android users want in too</h3>
        <ThreadQuote by="StartupTim">
          If you created a release for both iPhones and Android, you might be
          onto something big!
        </ThreadQuote>
      </Prose>

      <Prose>
        <h2>Three ways to run a model from your phone</h2>
        <p>
          Only the Millie 2 row uses numbers from the thread. The other two are
          described in general terms.
        </p>
      </Prose>
      <div className="table-wrap">
        <table className="data-table">
          <caption className="visually-hidden">
            Millie 2 streaming compared with a small on-phone model and a phone
            talking to a home server.
          </caption>
          <thead>
            <tr>
              <th scope="col">Approach</th>
              <th scope="col">Speed</th>
              <th scope="col">Phone storage</th>
              <th scope="col">Battery</th>
              <th scope="col">Best for</th>
            </tr>
          </thead>
          <tbody>
            <tr>
              <th scope="row">Millie 2 streaming on the phone</th>
              <td>14 tok/s short, 10 tok/s at 1M, about 60 tok/s prefill</td>
              <td>37 or 56 GB, plus 13 GB cache at 1M</td>
              <td>About 3 hours continuous</td>
              <td>One big cached document or a long thread, offline</td>
            </tr>
            <tr>
              <th scope="row">Small model fully in phone RAM</th>
              <td>Fast on small weights, quick to start</td>
              <td>A few GB</td>
              <td>Drains while generating</td>
              <td>Everyday offline chat and PDF questions</td>
            </tr>
            <tr>
              <th scope="row">Phone plus home server (LAN or Tailscale)</th>
              <td>Depends on the server and network</td>
              <td>Almost none</td>
              <td>Low, the phone is only a client</td>
              <td>Big models and fresh long documents when online</td>
            </tr>
          </tbody>
        </table>
      </div>

      <Prose>
        <h2>Where Blorple fits on Android</h2>
        <p>
          To be clear up front: Blorple does not do Millie-style streaming of
          177B models. It covers the other two rows of that table, which is
          what most people in the thread were asking for, on Android 7.0 and
          up.
        </p>
        <ul>
          <li>
            <strong>On-device models:</strong> GGUF through{' '}
            <code>llama.cpp</code> and Gemma through LiteRT-LM, with a RAM and
            chip fit check before a model loads.
          </li>
          <li>
            <strong>Home server client:</strong> connect to Ollama on your LAN,
            over Tailscale, or to any OpenAI-compatible API. See{' '}
            <Link href="/blog/use-pc-ollama-lm-studio-from-android">
              how to use your PC&apos;s Ollama or LM Studio from Android
            </Link>
            .
          </li>
          <li>
            <strong>Offline PDF chat:</strong> ask questions about PDF, TXT,
            Markdown and CSV files with source citations, without loading a
            1M-token window.
          </li>
          <li>
            <strong>Termux coding mode:</strong> the model writes files and
            runs commands in Termux, and asks before every one by default. See
            the{' '}
            <Link href="/blog/ai-coding-agent-on-android-termux">
              Termux coding guide
            </Link>
            .
          </li>
        </ul>
        <p>
          Blorple is free, MIT licensed, with no ads and no account. You can
          join the <Link href="/beta">Google Play beta</Link> so you don&apos;t
          have to sideload APKs, or get the APKs and source on{' '}
          <a href={GITHUB_REPO} rel="noopener noreferrer">
            GitHub
          </a>
          .
        </p>

        <h2>FAQ</h2>
      </Prose>
      <FaqList items={MILLIE_FAQ} />
    </BlogArticle>
  );
}
