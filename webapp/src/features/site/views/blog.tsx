import Link from 'next/link';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  KNOWN_LIMITATIONS_URL,
  SECURITY_URL,
} from '../config';
import {
  Callout,
  CtaBand,
  KeyValueTable,
  PageHero,
  Prose,
  RelatedGrid,
  SectionHead,
  Sources,
} from '../page-parts';
import { JsonLd, articleSchema, webPageSchema } from '../structured-data';
import { getLatestVersion } from '../releases-server';
import { SITE_PAGES } from '../routes';

const POST_PATHS = [
  '/blog/pocketllm-lite-is-now-blorple',
  '/blog/ollama-on-android-termux',
  '/blog/airplane-mode-ai-android-2026',
  '/blog/gguf-vs-cactus-bundles',
  '/blog/local-rag-pdf-android',
  '/blog/local-openai-api-android',
  '/blog/building-flutter-on-device-llm-app',
  '/blog/how-we-benchmark-on-real-phones',
  '/blog/audit-network-traffic-netguard',
  '/blog/no-analytics-policy',
  '/blog/pixel-10-llama-cpp-benchmark',
  '/blog/debug-signed-apks',
  '/blog/strict-offline-is-not-airplane-mode',
];

const POSTS = POST_PATHS.map((path) => {
  const page = SITE_PAGES.find((candidate) => candidate.path === path);
  if (!page) throw new Error(`Unknown blog route: ${path}`);
  return page;
});

const READING_TIME: Record<string, number> = {
  '/blog/pocketllm-lite-is-now-blorple': 4,
  '/blog/ollama-on-android-termux': 6,
  '/blog/airplane-mode-ai-android-2026': 6,
  '/blog/gguf-vs-cactus-bundles': 7,
  '/blog/local-rag-pdf-android': 6,
  '/blog/local-openai-api-android': 7,
  '/blog/building-flutter-on-device-llm-app': 7,
  '/blog/how-we-benchmark-on-real-phones': 6,
  '/blog/audit-network-traffic-netguard': 6,
  '/blog/no-analytics-policy': 7,
  '/blog/pixel-10-llama-cpp-benchmark': 8,
  '/blog/debug-signed-apks': 7,
  '/blog/strict-offline-is-not-airplane-mode': 8,
};

function formatDate(date?: string): string {
  if (!date) return CONTENT_UPDATED;
  return new Date(`${date}T00:00:00.000Z`).toLocaleDateString('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    timeZone: 'UTC',
  });
}

function PostMeta({
  path,
  published,
}: {
  path: string;
  published?: string;
}) {
  return (
    <div className="article-meta">
      <span>{formatDate(published)}</span>
      <span>{READING_TIME[path] ?? 6} min read</span>
      <span>By the Blorple developer</span>
    </div>
  );
}

function PostCards() {
  return (
    <div className="post-grid">
      {POSTS.map((post) => (
        <Link className="post-card" key={post.path} href={post.path}>
          <span className="post-meta">
            {post.kicker} · {formatDate(post.publishedTime)}
          </span>
          <h2>{post.title}</h2>
          <p>{post.description}</p>
          <span className="explore-arrow" aria-hidden="true">
            →
          </span>
        </Link>
      ))}
    </div>
  );
}

/* ================================================================== */
/* Blog index                                                         */
/* ================================================================== */

export function BlogIndexPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'PocketLLM Lite blog',
          description:
            'Notes from building a local-first AI app: the analytics decision, real benchmark numbers, how the APKs are signed and what Strict Offline actually blocks.',
          path: '/blog',
        })}
      />
      <PageHero
        kicker="Blog"
        muted="Notes from"
        title=" a local-first build."
        lede="Thirteen engineering and setup notes grounded in the shipped codebase: the rename to Blorple, Termux Ollama setups, airplane mode testing, GGUF vs Cactus, local PDF RAG, the local OpenAI server, Flutter runtime engineering, real-phone benchmarks, NetGuard verification, and zero analytics."
        trail={[{ name: 'Blog', path: '/blog' }]}
      >
        <div className="pill-row">
          <span className="pill">Engineering notes</span>
          <span className="pill">Checked {CONTENT_UPDATED}</span>
          <span className="pill">No sponsored posts</span>
        </div>
      </PageHero>

      <section className="section-tight">
        <div className="shell">
          <Callout title="Why this blog exists" tone="neutral">
            <p>
              A local-first app makes claims that are easy to repeat and hard to
              check. These posts take one claim at a time, show the code or the
              numbers behind it, and say where the evidence stops. If a post
              cannot cite the repository, it does not get published here.
            </p>
          </Callout>

          <div className="section" style={{ paddingBottom: 0 }}>
            <SectionHead
              eyebrow="The posts"
              title={
                <>
                  <span className="display-muted">Thirteen notes</span> worth
                  writing down.
                </>
              }
              body="Read in order or pick the one that matches the setup or decision in front of you."
            />
            <PostCards />
          </div>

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
  const version = getLatestVersion();
  const repoLabel = GITHUB_REPO.replace('https://', '');
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'PocketLLM Lite is now Blorple',
          description:
            'Same app, same MIT code, same developer, new name. Why the app was renamed on 2026-12-02, what changes, what stays identical, and what v1.0.61 does.',
          path: '/blog/pocketllm-lite-is-now-blorple',
          datePublished: '2026-12-02',
          dateModified: '2026-12-02',
        })}
      />
      <PageHero
        kicker="Announcement"
        muted="PocketLLM Lite"
        title=" is now Blorple."
        lede="Same app, same code, same developer. A new name, a new logo and a new address. This post covers why, what changes, what does not, and what the latest release actually does."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'PocketLLM Lite is now Blorple',
            path: '/blog/pocketllm-lite-is-now-blorple',
          },
        ]}
      >
        <PostMeta path="/blog/pocketllm-lite-is-now-blorple" published="2026-12-02" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="The short version" tone="good">
            <p>
              On 2026-12-02 PocketLLM Lite was renamed to Blorple. Nothing you
              installed has to change: the Android package name stays the same,
              so the next release installs over the one you have and keeps your
              chats, models and settings.
            </p>
          </Callout>

          <Prose>
            <h2>Why rename at all</h2>
            <p>
              &ldquo;PocketLLM&rdquo; was never only ours. There is an Android
              app called Pocket LLM, there are other projects called PocketLLM,
              and search results, store listings and directory pages mixed them
              up. People asked whether they were the same app. They are not, and
              a name that only fits one of them is the simplest fix.
            </p>
            <p>
              Blorple comes from a 1985 text adventure, where it is a spell that
              reveals an object&rsquo;s hidden connections. Finding the
              connections in your own documents is a large part of what this app
              does, so the name stuck.
            </p>

            <h2>What stays exactly the same</h2>
          </Prose>

          <KeyValueTable
            headers={['Thing', 'Status']}
            rows={[
              { label: 'Licence', value: 'MIT, unchanged.' },
              {
                label: 'Code and history',
                value: 'The same repository and the same commit history. Nothing was rewritten.',
              },
              { label: 'Developer', value: 'The same person, working in the open.' },
              {
                label: 'Android package',
                value: (
                  <>
                    <code>com.pocketllm.pocketllm_lite</code>, unchanged, so updates
                    install in place.
                  </>
                ),
              },
              {
                label: 'Releases and signing',
                value:
                  'Published on GitHub and signed with the same production key used since v1.0.60.',
              },
              {
                label: 'No-analytics policy',
                value:
                  'The app still ships with no advertising, analytics or crash-reporting SDKs, and the regression test that enforces it is still there.',
              },
              {
                label: 'Your data',
                value:
                  'Nothing moves. Chats, documents, memories and models stay on your phone.',
              },
            ]}
          />

          <Prose>
            <h2>What changes</h2>
            <ul>
              <li>
                <strong>The name.</strong> Blorple, written in lowercase in the
                wordmark.
              </li>
              <li>
                <strong>The logo.</strong> A small purple blob that looks a bit
                like a speech bubble, because that is mostly what the app is.
              </li>
              <li>
                <strong>The website.</strong> www.blorple.app. The old
                pocketllm-lite.vercel.app address redirects here, page by page.
              </li>
              <li>
                <strong>The repository.</strong>{' '}
                <a href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
                  {repoLabel} ↗
                </a>
                . Old GitHub links, release downloads and clone URLs keep working
                through GitHub&rsquo;s redirect.
              </li>
            </ul>
            <p>
              Two honest gaps. The in-app name changes with the next release;
              {version ? ` ${version}` : ' the current release'} still says
              PocketLLM Lite on your phone. And the screenshots on this site show
              the old name until they are re-captured from a rebranded build. I
              would rather leave them than fake them.
            </p>

            <h2>What the latest release does</h2>
            <p>
              v1.0.61, published on 2026-11-30, is about making small on-device
              models behave. Each point below is in the shipped code.
            </p>
            <ul>
              <li>
                <strong>A per-turn intent check.</strong> Before each reply the
                app decides what the message needs. A greeting gets no tools, no
                document or memory lookup and no thinking. Other messages are
                offered only the tools they point at.
              </li>
              <li>
                <strong>Forced tools for unambiguous requests.</strong> An
                arithmetic expression, &ldquo;set a timer&rdquo; or &ldquo;set an
                alarm&rdquo; offers only that tool and requires the first step to
                call it. Before this change, Qwen3 0.6B on the emulator answered
                &ldquo;1234 * 56&rdquo; with 67,080. The right answer is 69,104.
              </li>
              <li>
                <strong>Bounded thinking.</strong> Reasoning is switched off for
                simple turns and capped at 512 tokens when it is on, so a reply
                can no longer end inside the model&rsquo;s thoughts.
              </li>
              <li>
                <strong>Calmer streaming.</strong> The chat follows a streaming
                reply while you are near the bottom and stops when you scroll up
                to read. The reply re-renders about 15 times a second instead of
                50, which leaves more CPU for the model.
              </li>
            </ul>
            <p>
              The full notes are on the <Link href="/changelog">changelog</Link>,
              and every build is on the <Link href="/download">download page</Link>.
            </p>
          </Prose>
        </div>
      </section>

      <CtaBand version={version} />
    </>
  );
}

/* ================================================================== */
/* No analytics                                                       */
/* ================================================================== */

export function NoAnalyticsPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'Why this app has no analytics',
          description:
            'No ads, no analytics, no crash SDKs. What that costs the project, what still contacts the network, and how to verify the claim yourself.',
          path: '/blog/no-analytics-policy',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Engineering"
        muted="No analytics."
        title=" Here is the bill."
        lede="PocketLLM Lite has no advertising, analytics or crash-reporting SDKs. That is a product decision with real costs. This post describes the rule, the test that enforces it, what still uses the network, and what the claim does not cover."
        trail={[
          { name: 'Blog', path: '/blog' },
          { name: 'Why this app has no analytics', path: '/blog/no-analytics-policy' },
        ]}
      >
        <PostMeta path="/blog/no-analytics-policy" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="The claim, precisely" tone="good">
            <p>
              The Android app does not include advertising, analytics or remote
              crash-reporting SDKs, and it does not upload diagnostic logs
              automatically. It does use the network for features you enable or
              destinations you configure. &ldquo;No analytics&rdquo; is not the
              same as &ldquo;never makes a request&rdquo;.
            </p>
          </Callout>

          <Prose>
            <h2>What is actually missing</h2>
            <p>
              There is no ad network, no Firebase Analytics, no Crashlytics, no
              Adjust, Amplitude, Mixpanel, PostHog or AppsFlyer. There is no
              remote config, no experiment assignment and no usage funnel. The
              privacy policy puts it plainly: chats remain on the device with
              local inference, and crash reports and activity logs are stored
              locally in Hive boxes.
            </p>
            <p>
              The point is not that the app is incapable of making a request.
              It is that the app does not carry a general-purpose measurement
              SDK that reports how you use it.
            </p>

            <h2>The rule is enforced by a test, not a promise</h2>
            <p>
              A regression test scans the project’s dependency manifest and
              source imports for ad and analytics packages. It looks for names
              such as <code>google_mobile_ads</code>,{' '}
              <code>firebase_analytics</code> and{' '}
              <code>firebase_crashlytics</code>, and for imports such as{' '}
              <code>adjust</code>, <code>amplitude</code>,{' '}
              <code>mixpanel</code>, <code>posthog</code> and{' '}
              <code>appsflyer</code>. If one appears, the test fails. The README
              states the policy; the test is what makes a future pull request
              notice.
            </p>
            <p>
              You can read the test in{' '}
              <a
                href={`${GITHUB_REPO}/blob/main/test/regressions/no_ads_or_analytics_test.dart`}
                target="_blank"
                rel="noopener noreferrer"
              >
                test/regressions/no_ads_or_analytics_test.dart ↗
              </a>{' '}
              and run it yourself if you build the project.
            </p>

            <h2>What still uses the network</h2>
            <p>
              A no-analytics policy is only useful if the exceptions are listed.
              The privacy policy lists these, and the app’s network audit records
              them when they happen:
            </p>
          </Prose>

          <KeyValueTable
            headers={['Destination', 'When it is contacted']}
            rows={[
              {
                label: 'api.github.com',
                value:
                  'Optional update checks. Disabled by default and skipped in Strict Offline mode.',
              },
              {
                label: 'huggingface.co and download hosts',
                value:
                  'When you search for or download a GGUF model. Starter downloads are checked against a pinned size and SHA-256.',
              },
              {
                label: 'api.tavily.com',
                value:
                  'When web search is on and you approve a search. The query goes to the provider named in the confirmation (DuckDuckGo with no key, or one you set up), with your key when that provider needs one.',
              },
              {
                label: 'raw.githubusercontent.com',
                value:
                  'When you install a skill manifest from GitHub at your request.',
              },
              {
                label: 'Your Ollama host',
                value:
                  'When you configure a remote or LAN endpoint. The app warns before connecting to a remote host.',
              },
              {
                label: 'Your OpenAI-compatible host',
                value:
                  'When you configure a provider. Prompts, relevant history and requested attachments or embedding text go to that endpoint.',
              },
              {
                label: 'A link you open',
                value:
                  'After the network policy records the destination. The browser or receiving app is outside PocketLLM Lite.',
              },
            ]}
          />

          <Prose>
            <h2>What it costs the project</h2>
            <p>
              No crash telemetry means the maintainer cannot see the stack trace
              from your phone unless you report it. No analytics means the
              project cannot tell which features are used, where onboarding
              loses people or which model is most popular. No experiments mean
              changes ship on judgement and issue reports, not on a measured
              funnel.
            </p>
            <p>
              Those are real disadvantages. A team with a growth dashboard would
              call this flying blind. The trade is deliberate: fewer SDKs, a
              smaller data surface and no behavioural profile to leak or sell.
              Whether that is the right trade is a product question, not a moral
              one.
            </p>

            <h2>What the claim does not cover</h2>
            <p>
              This website is a separate surface. The app is not this site, and
              hosting providers keep their own request logs. Android, your
              keyboard and any app you share to are outside PocketLLM Lite’s
              process. A remote model provider sees what you send it. The app
              can block its own non-loopback requests with Strict Offline, but
              it is not a device firewall.
            </p>

            <h2>How to check it yourself</h2>
            <p>
              Read <code>pubspec.yaml</code> and the regression test. Install
              the app, open Settings → Privacy &amp; Network Centre, turn on
              Strict Offline, then use chat and documents. Try web search and a
              remote endpoint: both should be refused. Turn on airplane mode for
              a stronger, OS-level test. The two controls are different, and
              the <Link href="/blog/strict-offline-is-not-airplane-mode">next post</Link>{' '}
              explains why.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Security',
                  title: 'The boundary in detail',
                  body: 'What Strict Offline blocks, allows and cannot reach.',
                  href: '/security',
                },
                {
                  label: 'Privacy',
                  title: 'The full privacy policy',
                  body: 'Local storage, optional connections, voice and deletion.',
                  href: '/privacy',
                },
                {
                  label: 'Compare',
                  title: 'How other apps handle it',
                  body: 'PocketPal, Pocket LLM, MLC and Ollama, with sources.',
                  href: '/compare',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'PocketLLM Lite README (no ads, no analytics)',
                href: GITHUB_REPO,
              },
              {
                label: 'No-ads/analytics regression test',
                href: `${GITHUB_REPO}/blob/main/test/regressions/no_ads_or_analytics_test.dart`,
              },
              {
                label: 'PocketLLM Lite privacy policy',
                href: '/privacy',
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
        title="Fewer SDKs, fewer surprises."
        body="The APK is free and MIT licensed. Read the privacy policy, then decide what you want to put on it."
        version={version}
      />
    </>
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
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'What 27.6 tokens per second feels like',
          description:
            'The method behind the only benchmark this project has, the two rounds that made no sense, and why a tokens-per-second number is not a buying guide.',
          path: '/blog/pixel-10-llama-cpp-benchmark',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Benchmark"
        muted="What 27.6 tokens"
        title=" per second feels like."
        lede="One phone, five models, CPU only. This is the only speed evidence the project has. It is useful if you read the method and the outliers; it is misleading if you turn it into a phone ranking."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'What 27.6 tokens per second feels like',
            path: '/blog/pixel-10-llama-cpp-benchmark',
          },
        ]}
      >
        <PostMeta
          path="/blog/pixel-10-llama-cpp-benchmark"
          published="2026-11-30"
        />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="The setup" tone="neutral">
            <p>
              A Pixel 10 (Tensor G5, 12 GB), Android 17, llama.cpp through{' '}
              <code>llamadart</code> 0.21.0, CPU only. Four back-to-back replies
              of up to 160 tokens, context 2,048, Q4_K_M, measured on 26 November
              2026 with <code>integration_test/llama_bench_test.dart</code>.
            </p>
          </Callout>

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
            Battery temperature stayed under 30 °C in these runs. The thermal
            guard did not trigger. The full table and method are on the{' '}
            <Link href="/benchmarks">benchmarks page</Link>.
          </p>

          <Prose>
            <h2>What the number feels like</h2>
            <p>
              A 160-token reply at 18.8 tokens per second takes about eight and a
              half seconds to generate; at 27.6 it takes under six; at 14.9 it
              takes about eleven. That is the honest translation. The smallest
              model feels quick. The 1B models feel usable. The 1.7B model asks
              for a little patience.
            </p>
            <p>
              Time to first token matters as much as the rate. SmolLM2 starts in
              about a tenth of a second. The two Qwen models take roughly seven
              tenths of a second before the first token appears. On a phone held
              in one hand, that difference is noticeable even when the median
              rate is fine.
            </p>

            <h2>Why median and worst are both shown</h2>
            <p>
              The median is the typical reply. The worst round is the slowest of
              the four back-to-back replies, which is where heat, scheduling or
              Android pausing the app would show up. A single low worst value is
              not proof of throttling: Android also pauses apps when the screen
              is off. Keep the screen on and use the foreground notification for
              long replies.
            </p>

            <h2>The two numbers that made no sense</h2>
            <p>
              Qwen3 0.6B had one round at 1.8 tokens per second while its median
              was 18.8. Gemma 3 1B had one round at 9.5 while its median was
              18.3. Battery temperature stayed below 30 °C and Android reported
              no thermal status, so heat is not a supported explanation. The
              cause is unknown. Treat a single round far below the median as an
              unexplained stall until someone reproduces it.
            </p>

            <h2>What this does not measure</h2>
            <ul>
              <li>Any phone other than this Pixel 10.</li>
              <li>Battery drain over a day, sustained heat or charging behaviour.</li>
              <li>Prompt processing on long documents, or retrieval quality.</li>
              <li>GPU or NPU backends. The app uses the CPU by default.</li>
              <li>Llama 3.2 3B, Qwen3 4B, Phi-4 mini or Gemma 3 4B. No numbers exist.</li>
              <li>Answer quality. Speed is not quality.</li>
            </ul>

            <h2>How to use this as a buying guide (carefully)</h2>
            <p>
              If your phone has about 4 GB of RAM, start with a 1B model and see
              whether the pace is acceptable. If it has 2 GB, SmolLM2 360M is the
              safest first download. If it has 6 GB or more and you want a
              stronger writer, Qwen3 1.7B is the next step, with the slower
              first token as the cost. None of those recommendations is a
              guarantee for your device: the only measured phone is this one.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Benchmarks',
                  title: 'The full evidence page',
                  body: 'Method, temperatures and the caveats in one table.',
                  href: '/benchmarks',
                },
                {
                  label: 'Quickstart',
                  title: 'Load your first model',
                  body: 'Pick by RAM and storage, then test in airplane mode.',
                  href: '/docs/quickstart',
                },
                {
                  label: 'Download',
                  title: 'Pick the right APK',
                  body: 'arm64, x86_64 and the server-only armeabi-v7a build.',
                  href: '/download',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Device compatibility and measured speed',
                href: `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`,
              },
              {
                label: 'Benchmark integration test',
                href: `${GITHUB_REPO}/blob/main/integration_test/llama_bench_test.dart`,
              },
              {
                label: 'PocketLLM Lite known limitations',
                href: KNOWN_LIMITATIONS_URL,
              },
              {
                label: 'Performance notes',
                href: `${GITHUB_REPO}/blob/main/docs/PERFORMANCE.md`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Measure your own phone."
        body="The app includes a benchmark, and the test is in the repository. One Pixel 10 is a data point, not a verdict."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Debug-signed APKs                                                  */
/* ================================================================== */

export function DebugSignedPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'The APKs are debug-signed. Here is what that means.',
          description:
            'The GitHub builds are engineering artifacts, not Play Store releases. What the debug certificate changes about updates, backups and trust.',
          path: '/blog/debug-signed-apks',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Release engineering"
        muted="The APKs are"
        title=" debug-signed."
        lede="The download works. The update path is the part people miss. These builds use the Android debug certificate because no production signing key exists in the checkout. Here is what that changes, and what it does not."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'The APKs are debug-signed',
            path: '/blog/debug-signed-apks',
          },
        ]}
      >
        <PostMeta path="/blog/debug-signed-apks" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="Update, 30 November 2026" tone="good">
            <p>
              v1.0.60 is signed with a PocketLLM Lite production key
              (certificate CN=PocketLLM Lite). The fingerprint is published in{' '}
              <a href="https://github.com/PocketLLM/pocketllm-lite/blob/main/SECURITY.md">
                SECURITY.md
              </a>
              , and you can check it with{' '}
              <code>apksigner verify --print-certs</code>. It carries a v3
              rotation lineage from the old debug certificate, so on Android 9
              and newer it installs as a normal update over older builds and
              keeps your data. Android 7 and 8 cannot read the lineage, so
              those users still use the backup, uninstall, install and restore
              steps below. The rest of this post is the original text from when
              the builds were debug-signed, up to v1.0.58. There is still no
              Play Store listing and no independent security audit.
            </p>
          </Callout>

          <Callout title="The short version (original post)" tone="warn">
            <p>
              These are engineering builds, not Play Store production artifacts.
              They install, and v1.0.58 installs as an upgrade over v1.0.52–v1.0.57
              because those builds share the same debug certificate. A future
              production-signed build will not install over them. Back up before
              you switch.
            </p>
          </Callout>

          <Prose>
            <h2>What Android checks</h2>
            <p>
              An APK is signed with a certificate. Android identifies an app by
              its package name plus its signing certificate. An update must be
              signed by the same key as the installed app. That is why a build
              from a different key is refused instead of silently replacing your
              data.
            </p>
            <p>
              The debug certificate is the one the Android toolchain generates
              for development. It is not secret and it is not a trust signal. It
              is convenient: every engineering build can share it and install
              over the last one. It is not what a store release should use.
            </p>

            <h2>Why the project is here</h2>
            <p>
              The repository has no production signing key. The project’s own
              signing notes say so directly, and the release notes repeat it:
              the APKs are signed with the Android debug certificate, consistent
              with the previous engineering builds, and are not Play Store
              production artifacts.
            </p>
            <p>
              The same notes record a keystore file that was committed to public
              history and later removed. The maintainer still has to determine
              whether it was ever used to sign anything public. Until that is
              resolved, treat the current certificate as an engineering key, not
              as a long-term trust anchor.
            </p>

            <h2>What it means for updates</h2>
            <p>
              If you stay on debug-signed builds, updates can install in place.
              If the project later moves to a production key, the transition is
              a reinstall, not an update. The documented path is:
            </p>
          </Prose>

          <ol className="step-list">
            <li>
              <strong>Export an encrypted .pllm backup.</strong>
              In the old app, open Settings → Chats &amp; Local Data, create a
              backup with a password you will remember, and copy the file off
              the app’s private storage.
            </li>
            <li>
              <strong>Uninstall the old app.</strong>
              Installed models and caches are deleted with it. They are not part
              of the backup.
            </li>
            <li>
              <strong>Install the new APK and verify its SHA-256.</strong>
              Compare it with <code>SHA256SUMS.txt</code> from the same GitHub
              release.
            </li>
            <li>
              <strong>Restore the backup and re-download models.</strong>
              Confirm that chats, notes, memories and documents are present.
              The full uninstall/reinstall/restore path has automated coverage
              but was not executed end to end on physical hardware in the
              signing pass.
            </li>
          </ol>

          <Prose>
            <h2>What it does not mean</h2>
            <p>
              Debug signing is not a virus warning. It means the artifact has no
              store review, no production identity and no update channel beyond
              the place you downloaded it. The trust has to come from somewhere
              else: the source, the checksum and the release page.
            </p>
            <p>
              Verify the checksum. On Windows PowerShell:
            </p>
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
              Compare the result with the line in{' '}
              <code>SHA256SUMS.txt</code>. Download both from the same GitHub
              release. A repackaged APK with the same name will not match.
            </p>

            <h2>Why F-Droid is not the escape hatch</h2>
            <p>
              F-Droid needs a build it can reproduce. This project fetches
              llama.cpp native archives from release assets at build time, so
              the build is not reproducible yet. That is documented in the known
              limitations, and it blocks F-Droid until the runtime is vendored or
              built from source.
            </p>

            <h2>What would fix it</h2>
            <p>
              A production keystore, held offline, with a published certificate
              fingerprint, a properly signed release and an update path. The
              repository already contains the build configuration to require
              signing instead of falling back to debug. The missing piece is the
              key and the release decision, not code. No date is promised here.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Download',
                  title: 'Assets, sizes and checksums',
                  body: 'Pick the ABI and verify the build before installing.',
                  href: '/download',
                },
                {
                  label: 'FAQ',
                  title: 'Signing and update questions',
                  body: 'What happens when the key changes, and what to back up.',
                  href: '/faq',
                },
                {
                  label: 'Compare',
                  title: 'Apps with store distribution',
                  body: 'PocketPal and Pocket LLM if a normal update path matters more.',
                  href: '/compare/best-offline-ai-apps-android-2026',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Release signing notes',
                href: `${GITHUB_REPO}/blob/main/docs/RELEASE_SIGNING.md`,
              },
              {
                label: 'v1.0.58 release notes and signing notice',
                href: `${GITHUB_REPO}/releases/tag/v1.0.58`,
              },
              {
                label: 'PocketLLM Lite known limitations',
                href: KNOWN_LIMITATIONS_URL,
              },
              {
                label: 'Security policy',
                href: SECURITY_URL,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Verify before you install."
        body="Download from the GitHub release, check the SHA-256 and the signing certificate. The app is free and MIT licensed either way."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Strict Offline                                                     */
/* ================================================================== */

export function StrictOfflinePost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'Strict Offline is not airplane mode',
          description:
            'An application-level boundary is smaller than an OS firewall and larger than a toggle. What it blocks, what it deliberately allows, and how to test it.',
          path: '/blog/strict-offline-is-not-airplane-mode',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Security"
        muted="Strict Offline is"
        title=" not airplane mode."
        lede="One is a policy inside the app. The other turns off radios for the whole phone. They sound similar and fail in different ways. This post separates them, then shows how to test both."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Strict Offline is not airplane mode',
            path: '/blog/strict-offline-is-not-airplane-mode',
          },
        ]}
      >
        <PostMeta
          path="/blog/strict-offline-is-not-airplane-mode"
          published="2026-11-30"
        />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="The one-sentence difference" tone="neutral">
            <p>
              Airplane mode is an operating-system switch that turns off radios.
              Strict Offline is an app-level policy that refuses non-loopback
              requests before the app makes them. Neither is a complete
              security boundary on its own.
            </p>
          </Callout>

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
                  <td>The whole device and its radios</td>
                  <td>PocketLLM Lite’s own requests and link handoffs</td>
                </tr>
                <tr>
                  <th scope="row">Who enforces it</th>
                  <td>Android</td>
                  <td>The app’s network policy code</td>
                </tr>
                <tr>
                  <th scope="row">Loopback</th>
                  <td>Usually still available with Wi-Fi re-enabled</td>
                  <td>Allowed by design</td>
                </tr>
                <tr>
                  <th scope="row">Remote Ollama</th>
                  <td>Blocked while the radio is off</td>
                  <td>Blocked, including private LAN hosts</td>
                </tr>
                <tr>
                  <th scope="row">Other apps</th>
                  <td>Affected too</td>
                  <td>Not affected at all</td>
                </tr>
                <tr>
                  <th scope="row">After a handoff</th>
                  <td>Depends on the radio state</td>
                  <td>Outside the app’s control</td>
                </tr>
                <tr>
                  <th scope="row">Best for</th>
                  <td>Proving the app works with no network</td>
                  <td>Keeping the app local while the phone stays online</td>
                </tr>
              </tbody>
            </table>
          </div>

          <Prose>
            <h2>What Strict Offline actually does</h2>
            <p>
              In Settings → Privacy &amp; Network Centre, the toggle blocks all
              non-loopback application-owned requests and policy-aware HTTP(S)
              link handoffs. Loopback is allowed. The setting is described in the
              app’s privacy policy and in the security notes, not just in a
              marketing sentence.
            </p>
            <p>
              That means model downloads stop, web search stops, a remote Ollama
              or OpenAI-compatible endpoint stops and a link the app would hand
              to a browser is refused. On-device inference, local documents and
              a loopback server on the same phone can continue. The network
              audit still records what the app attempted.
            </p>

            <h2>What it deliberately allows</h2>
            <p>
              Loopback is the important exception. A loopback request stays
              inside the phone, so it does not cross the boundary the setting is
              trying to draw. That is also why Strict Offline and a LAN Ollama
              server are alternatives: enabling the server means turning the
              boundary off.
            </p>

            <h2>What it cannot do</h2>
            <p>
              It is not a device firewall. It cannot stop Android, another app,
              the keyboard, notifications, screenshots or a determined piece of
              spyware. Once the app opens a browser, an email composer or the
              package installer, that component is outside its transport. It
              does not encrypt the database, defeat forensic extraction or make
              an APK trustworthy just because it is signed.
            </p>

            <h2>Airplane mode has edges too</h2>
            <p>
              Airplane mode is a stronger isolation test for the radio, but it
              is still an OS setting. Wi-Fi can be switched back on, Bluetooth
              may be managed separately, and the phone can still do local work.
              It is not a promise that no process can reach a network. Use it to
              prove that a chat works with no connection, not as a complete
              security architecture.
            </p>

            <h2>How to test both</h2>
            <ol>
              <li>
                Download the model and documents first. Then turn on Strict
                Offline.
              </li>
              <li>
                Open the network audit. Try web search and a remote Ollama
                endpoint. Both should be refused, and the attempts should be
                visible.
              </li>
              <li>
                Chat with the local model and search a local document. Both should
                still work.
              </li>
              <li>
                Turn on airplane mode and repeat the local chat. This is the
                stronger test: the radio is off, not just the app policy.
              </li>
              <li>
                Turn Strict Offline off only when you intentionally want a
                network feature. Turn it back on when you are done.
              </li>
            </ol>

            <h2>The honest summary</h2>
            <p>
              Strict Offline is a useful, visible control for one app’s traffic.
              It is not a substitute for a threat model, device security,
              encrypted storage or a network you trust. If your adversary can
              control the phone, the app’s toggle is not the thing that saves
              you.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Security',
                  title: 'The full security model',
                  body: 'Boundary, local server, backups and the gaps.',
                  href: '/security',
                },
                {
                  label: 'Use case',
                  title: 'Private AI for journalists',
                  body: 'A practical workflow for sensitive material.',
                  href: '/use-cases/private-ai-for-journalists',
                },
                {
                  label: 'Blog',
                  title: 'Why there are no analytics',
                  body: 'The policy, the test and what still uses the network.',
                  href: '/blog/no-analytics-policy',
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
                label: 'Network policy implementation',
                href: `${GITHUB_REPO}/blob/main/lib/services/network_policy_service.dart`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="A boundary you can see."
        body="PocketLLM Lite is free and MIT licensed. Turn on Strict Offline, open the audit and watch what the app does."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Ollama on Android via Termux                                       */
/* ================================================================== */

export function OllamaAndroidTermuxPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'How to run Ollama on Android without a PC (Termux + PocketLLM Lite)',
          description:
            'Step-by-step guide to pointing PocketLLM Lite at Ollama in Termux on 127.0.0.1:11434, what Ollama officially supports, and when native llama.cpp is simpler.',
          path: '/blog/ollama-on-android-termux',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Guide"
        muted="Ollama on Android,"
        title=" without a desktop."
        lede="How to point PocketLLM Lite at a local Ollama daemon in Termux over loopback, what Ollama officially supports, and when running GGUF natively via llama.cpp is the better path."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Ollama on Android (Termux)',
            path: '/blog/ollama-on-android-termux',
          },
        ]}
      >
        <PostMeta path="/blog/ollama-on-android-termux" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="Support caveat first" tone="warn">
            <p>
              Ollama officially documents macOS, Windows, and Linux.
              Android/Termux builds are community-maintained and are not
              certified by PocketLLM Lite. For most phones, running GGUF models
              directly inside PocketLLM Lite through <code>llama.cpp</code> is
              simpler and avoids keeping a separate Termux background process
              alive.
            </p>
          </Callout>

          <Prose>
            <h2>Two ways to run local models on one phone</h2>
            <p>
              If you want an offline chat on Android with zero PC involved, you
              have two options with PocketLLM Lite:
            </p>
            <ul>
              <li>
                <strong>Built-in llama.cpp (recommended for most users):</strong>{' '}
                open <strong>Set up a model</strong>, download a verified GGUF
                starter model or import any <code>.gguf</code> file, and run it
                inside the app with no terminal setup.
              </li>
              <li>
                <strong>Termux + Ollama loopback:</strong> run a community Ollama
                server inside Termux on <code>127.0.0.1:11434</code> and connect
                PocketLLM Lite as the Android chat client.
              </li>
            </ul>
            <p>
              The Termux path makes sense if you already manage custom Modelfiles
              in Ollama, want a shared local endpoint for multiple Termux tools,
              or are testing on an <code>armeabi-v7a</code> build that omits the
              in-app native runtime.
            </p>

            <h2>Connecting PocketLLM Lite to Termux Ollama</h2>
            <ol>
              <li>
                <strong>Keep Ollama bound to loopback:</strong> in Termux, keep
                the host at <code>127.0.0.1:11434</code> rather than binding{' '}
                <code>0.0.0.0</code>, so other devices on public Wi-Fi cannot
                reach the server.
              </li>
              <li>
                <strong>Pull a model sized for phone RAM:</strong> a 0.6B to
                1.7B Q4 model leaves headroom for both Android and the Termux
                daemon.
              </li>
              <li>
                <strong>Add the endpoint in PocketLLM Lite:</strong> open{' '}
                <strong>Set up a model → Connect Local Ollama</strong> (or{' '}
                <strong>Settings → Providers &amp; Ollama</strong>) and enter{' '}
                <code>http://127.0.0.1:11434</code>.
              </li>
              <li>
                <strong>Test the connection:</strong> confirm the model list
                loads before starting a chat. Keep Termux exempted from aggressive
                battery killing if Android suspends background terminals.
              </li>
            </ol>

            <h2>Why Strict Offline still allows it</h2>
            <p>
              Enabling <strong>Strict Offline Mode</strong> blocks non-loopback
              app-managed requests before they leave the app, while keeping{' '}
              <code>127.0.0.1</code> and <code>localhost</code> open by design.
              That means you can lock down external internet access and still
              talk to a Termux Ollama server running on the same handset.
            </p>
            <p>
              Note one safety boundary: Ollama&apos;s model tags endpoint does
              not confirm vision input capability for PocketLLM Lite, so image
              attachments stay fail-closed unless the configured provider
              explicitly confirms vision support.
            </p>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Use case',
                  title: 'Ollama Android client guide',
                  body: 'All three setups (loopback, laptop, LAN) and firewall notes.',
                  href: '/use-cases/ollama-android-client',
                },
                {
                  label: 'Compare',
                  title: 'PocketLLM Lite vs Ollama',
                  body: 'When to run GGUF in-app versus connecting an Ollama host.',
                  href: '/compare/pocketllm-vs-ollama',
                },
                {
                  label: 'Benchmarks',
                  title: 'Pixel 10 llama.cpp speeds',
                  body: 'Measured tok/s and TTFT for five starter GGUF models.',
                  href: '/benchmarks',
                },
              ]}
            />
          </div>

          <Sources
            items={[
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
          />
        </div>
      </section>

      <CtaBand
        title="Run GGUF or connect Ollama."
        body="One Android workspace for on-device llama.cpp models and your own local endpoints."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Airplane mode AI 2026                                              */
/* ================================================================== */

export function AirplaneModeAiPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'Airplane Mode AI: What actually works offline on Android in 2026',
          description:
            'An honest checklist of what runs with every radio turned off—llama.cpp chat, RAG, local tools, Whisper—and what still needs Wi-Fi or preparation.',
          path: '/blog/airplane-mode-ai-android-2026',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Offline test"
        muted="Airplane mode AI:"
        title=" what actually works."
        lede="“Offline AI” often falls apart the moment Wi-Fi turns off. Here is the exact split in PocketLLM Lite between features that run with zero radios and features that still require a connection."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Airplane Mode AI (2026)',
            path: '/blog/airplane-mode-ai-android-2026',
          },
        ]}
      >
        <PostMeta path="/blog/airplane-mode-ai-android-2026" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="The pre-flight rule" tone="good">
            <p>
              No weights are bundled inside the APK. You must download at least
              one GGUF model (or import one from storage) before turning on
              airplane mode. After that, local chat and document search work
              without a connection.
            </p>
          </Callout>

          <Prose>
            <h2>What works with every radio turned off</h2>
            <ul>
              <li>
                <strong>On-device GGUF chat (arm64-v8a / x86_64):</strong>{' '}
                models run locally through <code>llama.cpp</code> (or legacy
                Cactus bundles). Chats, branching, and thinking traces stay on
                the phone.
              </li>
              <li>
                <strong>Local Document RAG:</strong> text PDFs, TXT, Markdown,
                and CSV files already imported remain searchable offline. Keyword
                retrieval works with no extra download; semantic and hybrid
                retrieval work offline once a compatible embedding bundle is
                installed.
              </li>
              <li>
                <strong>Local tools &amp; device connectors:</strong> safe
                calculator, live device/time context, local notes, reminders,
                clipboard, and local RAG lookup run locally.
              </li>
              <li>
                <strong>On-device Whisper dictation:</strong> works offline
                after you install a SHA-256-verified Whisper bundle, though
                physical-device voice quality and Bluetooth audio still have
                limited verification.
              </li>
              <li>
                <strong>Encrypted backups:</strong> exporting and validating{' '}
                <code>.pllm</code> AES-256-GCM archives happens entirely
                on-device.
              </li>
            </ul>

            <h2>What stops working in airplane mode</h2>
            <ul>
              <li>
                <strong>Model downloads &amp; Hugging Face search:</strong>{' '}
                requires a connection to <code>huggingface.co</code> (or the
                Cactus catalog for legacy bundles).
              </li>
              <li>
                <strong>Web search &amp; GitHub skill installs:</strong>{' '}
                disabled automatically when Strict Offline or airplane mode is on.
              </li>
              <li>
                <strong>Remote Ollama or LAN OpenAI servers:</strong> a laptop
                or homelab server is unreachable without Wi-Fi (only same-device
                loopback remains reachable).
              </li>
              <li>
                <strong>Cloud-backed system TTS voices:</strong> Android&apos;s
                text-to-speech delegates to your phone&apos;s installed speech
                engine; make sure an offline voice pack is downloaded in Android
                accessibility settings if you want spoken replies mid-flight.
              </li>
            </ul>

            <h2>Five-minute airplane mode verification</h2>
            <p>
              Before relying on your phone on a trip, test the exact workflow on
              Wi-Fi first: download a small model such as SmolLM2 360M or Qwen3
              0.6B, import a test document, turn on Airplane Mode and{' '}
              <strong>Strict Offline Mode</strong>, and send a prompt. Watch the
              live network audit log confirm zero non-loopback requests.
            </p>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Use case',
                  title: 'Offline AI for travel',
                  body: 'Model sizing by RAM and packing checklist before a flight.',
                  href: '/use-cases/offline-ai-for-travel',
                },
                {
                  label: 'Quickstart',
                  title: 'APK to first offline answer',
                  body: 'Verify checksums, pick a model, and test airplane mode.',
                  href: '/docs/quickstart',
                },
                {
                  label: 'Blog',
                  title: 'Strict Offline is not airplane mode',
                  body: 'What the app policy gateway blocks and what loopback allows.',
                  href: '/blog/strict-offline-is-not-airplane-mode',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
              { label: 'Security policy', href: SECURITY_URL },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Test it in airplane mode."
        body="Free, MIT licensed, and no account required. Download the APK and verify offline chat on your own phone."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* GGUF vs Cactus bundles                                             */
/* ================================================================== */

export function GgufVsCactusPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'GGUF vs Cactus bundles: Why PocketLLM Lite moved to llama.cpp',
          description:
            'Why PocketLLM Lite switched primary on-device inference to llama.cpp and standard GGUF weights while keeping legacy Cactus bundles working.',
          path: '/blog/gguf-vs-cactus-bundles',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Architecture"
        muted="GGUF vs Cactus:"
        title=" why we moved to llama.cpp."
        lede="Earlier builds relied on Cactus bundles. Current PocketLLM Lite releases run standard GGUF files through llama.cpp while keeping legacy Cactus support intact. Here is why."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'GGUF vs Cactus bundles',
            path: '/blog/gguf-vs-cactus-bundles',
          },
        ]}
      >
        <PostMeta path="/blog/gguf-vs-cactus-bundles" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="Do not expect a phone to load arbitrary formats blindly" tone="neutral">
            <p>
              Your phone cannot load an arbitrary desktop model checkpoint
              directly without a compatible native runtime and quantization.
              PocketLLM Lite runs standard <code>.gguf</code> weights via{' '}
              <code>llama.cpp</code> (<code>llamadart</code>) and legacy{' '}
              <code>config.txt</code> + <code>.weights</code> bundles via the
              archived Cactus runtime.
            </p>
          </Callout>

          <Prose>
            <h2>Why Cactus alone hit a ceiling</h2>
            <p>
              Early versions of PocketLLM Lite used the Cactus Flutter plugin for
              on-device inference. In July 2026, Cactus Flutter 1.3 was archived
              upstream. At the same time, most open-weight community releases
              land first on Hugging Face in standard GGUF quantizations such as{' '}
              <code>Q4_K_M</code>, not custom Cactus directories.
            </p>
            <p>
              Rather than breaking older installs or locking users into a
              single catalog format, PocketLLM Lite isolated Cactus behind an
              adapter and adopted <code>llama.cpp</code> (via{' '}
              <code>llamadart 0.21.0</code>) as the primary local engine.
            </p>

            <h2>What GGUF via llama.cpp gives you</h2>
            <ul>
              <li>
                <strong>Any GGUF from storage or Hugging Face:</strong> browse
                GGUF quantizations in the Model Store, download one of 10 pinned
                starter models (checked by byte size and SHA-256), or import a{' '}
                <code>.gguf</code> file you already copied to your phone.
              </li>
              <li>
                <strong>Predictable context &amp; RAM guards:</strong>{' '}
                <code>llama.cpp</code> runs with a 4,096-token default context,
                replies up to 1,536 tokens, automatic 2,048-token fallback on
                tight memory, and system memory-pressure auto-unload.
              </li>
              <li>
                <strong>Thermally conservative defaults:</strong> GPU backends
                such as Android Vulkan are experimental and off by default; CPU
                execution is the safer baseline across diverse phones.
              </li>
            </ul>

            <h2>How ABIs affect the runtime</h2>
            <p>
              Not every Android APK carries the same native libraries. In the
              current split-ABI builds:
            </p>
            <ul>
              <li>
                <strong><code>arm64-v8a</code>:</strong> bundles both{' '}
                <code>libllama.so</code> and legacy <code>libcactus.so</code>.
              </li>
              <li>
                <strong><code>x86_64</code>:</strong> bundles{' '}
                <code>llama.cpp</code> only (for desktop emulators and x86
                tablets).
              </li>
              <li>
                <strong><code>armeabi-v7a</code>:</strong> omits native model
                runtimes entirely and connects to remote Ollama/OpenAI endpoints
                instead.
              </li>
            </ul>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Download',
                  title: 'Pick the right ABI APK',
                  body: 'Compare arm64-v8a, x86_64, and armeabi-v7a capabilities.',
                  href: '/download',
                },
                {
                  label: 'Benchmarks',
                  title: 'Pixel 10 GGUF measurements',
                  body: 'Real tokens per second and TTFT for five starter models.',
                  href: '/benchmarks',
                },
                {
                  label: 'Features',
                  title: 'Under the hood',
                  body: 'Every runtime, context window, and verification detail.',
                  href: '/features',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
              { label: 'Device compatibility benchmarks', href: `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md` },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Bring your own GGUF."
        body="Download a pinned starter model or import any GGUF file straight from phone storage."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Local RAG PDF on Android                                           */
/* ================================================================== */

export function LocalRagPdfPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'Local RAG on Android: Ask your PDFs without uploading them',
          description:
            'How PocketLLM Lite parses PDF, TXT, Markdown, and CSV files on-device with keyword, semantic, and hybrid search—and the limits on scanned PDFs.',
          path: '/blog/local-rag-pdf-android',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Documents"
        muted="Local RAG:"
        title=" ask your PDFs offline."
        lede="How PocketLLM Lite indexes PDF, TXT, Markdown, and CSV files inside your Android app sandbox—and the honest boundaries around scanned PDFs and source chips."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Local RAG on Android',
            path: '/blog/local-rag-pdf-android',
          },
        ]}
      >
        <PostMeta path="/blog/local-rag-pdf-android" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="What source chips actually guarantee" tone="warn">
            <p>
              When a reply shows tappable source-passage chips, those chips
              show the document passages retrieved and handed to the model—not
              mathematical proof that the model quoted or interpreted them
              without error. Always verify critical facts against the cited
              page.
            </p>
          </Callout>

          <Prose>
            <h2>Ingestion without broad storage access</h2>
            <p>
              PocketLLM Lite does not ask for Android&apos;s{' '}
              <code>MANAGE_EXTERNAL_STORAGE</code> permission. When you import a
              file in the Document Manager, Android&apos;s system picker grants
              access only to the file you selected. Text PDFs, TXT, Markdown,
              and CSV files are parsed locally and stored inside the app
              sandbox.
            </p>

            <h2>Keyword vs. semantic vs. hybrid retrieval</h2>
            <ul>
              <li>
                <strong>Keyword retrieval (BM25-style):</strong> works out of
                the box with zero extra downloads. Great for exact part numbers,
                names, error codes, and headings.
              </li>
              <li>
                <strong>Semantic &amp; hybrid retrieval:</strong> combines BM25
                keyword matching, vector similarity, and MMR re-ranking when you
                install a compatible embedding bundle from the catalog.
              </li>
            </ul>

            <h2>Honest boundaries on PDFs and OCR</h2>
            <p>
              Text-based PDFs work reliably, while encrypted, malformed, or
              image-only PDFs return an explicit error instead of silently
              pretending the file was indexed. On-device OCR uses Google ML Kit
              Latin for attached images; scanned-PDF OCR is implemented and unit
              tested in the codebase, but has not yet been verified on a
              physical phone.
            </p>
            <p>
              Pair local RAG with a 1B–1.7B GGUF model and Strict Offline Mode
              when working through private contracts, notes, or travel docs—the
              files stay in your sandbox from import to answer.
            </p>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Docs',
                  title: 'Knowledge Base documentation',
                  body: 'Supported formats, retrieval modes, and citation chips.',
                  href: '/docs#knowledge',
                },
                {
                  label: 'Use case',
                  title: 'Private AI for journalists',
                  body: 'Sensitive document workflows and sandbox limits.',
                  href: '/use-cases/private-ai-for-journalists',
                },
                {
                  label: 'Security',
                  title: 'Where documents live',
                  body: 'App sandbox isolation and encrypted .pllm backups.',
                  href: '/security',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
              {
                label: 'RAG service implementation',
                href: `${GITHUB_REPO}/blob/main/lib/services/rag_service.dart`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Ask your own files offline."
        body="Import PDFs, Markdown, or CSVs locally with zero cloud uploads and no account."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Local OpenAI API on Android                                        */
/* ================================================================== */

export function LocalOpenAiApiPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'Local OpenAI API on your phone: Use Android as a loopback LLM server',
          description:
            'How PocketLLM Lite’s embedded OpenAI-compatible server exposes /v1/models, /v1/chat/completions with SSE, and /v1/embeddings—with loopback defaults and LAN security caveats.',
          path: '/blog/local-openai-api-android',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Developer"
        muted="Local OpenAI API"
        title=" on your phone."
        lede="PocketLLM Lite can run an authenticated OpenAI-compatible HTTP server inside the Android app, letting other apps or tools on the same phone share one loaded model."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Local OpenAI API on Android',
            path: '/blog/local-openai-api-android',
          },
        ]}
      >
        <PostMeta path="/blog/local-openai-api-android" published="2026-11-30" />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="Loopback by default, plaintext HTTP in LAN mode" tone="warn">
            <p>
              The embedded server binds to loopback (<code>127.0.0.1</code> and
              IPv6 loopback when available) on port <code>8080</code> by
              default, requires a bearer API key stored in platform secure
              storage, and checks <code>Host</code> and browser{' '}
              <code>Origin</code> headers. There is no TLS: if you switch on LAN
              mode, traffic and the bearer token travel over unencrypted HTTP on
              that network.
            </p>
          </Callout>

          <Prose>
            <h2>Supported OpenAI-compatible endpoints</h2>
            <p>
              In <code>lib/services/openai_server_service.dart</code>, the
              embedded server exposes three standard endpoints for your active
              model and RAG embedding setup:
            </p>
            <ul>
              <li>
                <code>GET /v1/models</code> — lists available models configured
                in the app.
              </li>
              <li>
                <code>POST /v1/chat/completions</code> — supports standard JSON
                responses and Server-Sent Events (<code>stream: true</code>).
              </li>
              <li>
                <code>POST /v1/embeddings</code> — serves embeddings when a
                compatible embedding path is available.
              </li>
            </ul>

            <h2>Guards built into the HTTP listener</h2>
            <p>
              Local development servers on phones are often left wide open.
              PocketLLM Lite enforces five controls by default:
            </p>
            <ul>
              <li>
                <strong>Bearer token required:</strong> every API call must
                carry the generated bearer key stored in Android secure storage.
              </li>
              <li>
                <strong>Loopback-only binding &amp; Host check:</strong> when
                <code>localhostOnly</code> is enabled, only loopback{' '}
                <code>Host</code> names are accepted, blocking DNS-rebinding
                attacks from web pages.
              </li>
              <li>
                <strong>Exact browser Origin allowlist:</strong> requests from a
                browser carrying an <code>Origin</code> header are rejected with
                HTTP <code>403</code> unless that exact{' '}
                <code>scheme://host[:port]</code> origin is explicitly
                allow-listed (with no wildcards).
              </li>
              <li>
                <strong>Concurrency and timeout caps:</strong> default
                concurrency is capped at 2 concurrent requests with a 5-minute
                request idle timeout and 30-second body timeout.
              </li>
            </ul>

            <h2>Example loopback call (Termux or local script)</h2>
            <pre>
              <code>{`curl http://127.0.0.1:8080/v1/chat/completions \\
  -H "Authorization: Bearer YOUR_APP_API_KEY" \\
  -H "Content-Type: application/json" \\
  -d '{
    "model": "qwen3-0.6b",
    "messages": [{"role": "user", "content": "Summarize in one sentence."}]
  }'`}</code>
            </pre>

            <p>
              Keep the server in loopback mode unless you are on a trusted
              private LAN behind a firewall and understand that there is no TLS
              layer.
            </p>
            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Security',
                  title: 'Security & network boundary',
                  body: 'Full breakdown of loopback, Strict Offline, and LAN warnings.',
                  href: '/security',
                },
                {
                  label: 'Docs',
                  title: 'Documentation',
                  body: 'Endpoints, models, backups, and settings.',
                  href: '/docs',
                },
                {
                  label: 'Terms',
                  title: 'Local server risk disclosures',
                  body: 'Read the responsibility notice for exposing ports on LAN.',
                  href: '/terms',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Embedded OpenAI server source',
                href: `${GITHUB_REPO}/blob/main/lib/services/openai_server_service.dart`,
              },
              { label: 'Security policy (SECURITY.md)', href: SECURITY_URL },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Run your own local endpoint."
        body="Authenticated loopback API built into the Android app, with zero cloud dependency."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Building a Flutter on-device LLM app                               */
/* ================================================================== */

export function BuildingFlutterLlmPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'Building a Flutter app that runs LLMs on-device: llama.cpp and Cactus',
          description:
            'How PocketLLM Lite pairs llama.cpp (llamadart) with archived Cactus 1.3 behind adapters, enforces SHA-256 checks, and falls back to 2,048 context on tight RAM.',
          path: '/blog/building-flutter-on-device-llm-app',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Engineering"
        muted="Building a Flutter"
        title=" on-device LLM app."
        lede="Architecture notes from maintaining PocketLLM Lite: isolating an archived inference SDK, adopting llama.cpp via llamadart, verifying multi-hundred-MB weights, and handling tight mobile RAM."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Flutter on-device LLM architecture',
            path: '/blog/building-flutter-on-device-llm-app',
          },
        ]}
      >
        <PostMeta
          path="/blog/building-flutter-on-device-llm-app"
          published="2026-11-30"
        />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="Why adapters matter in mobile AI" tone="good">
            <p>
              Mobile inference SDKs move fast and sometimes stop receiving
              upstream updates. Isolating runtimes behind a common{' '}
              <code>InferenceService</code> interface let PocketLLM Lite switch
              primary inference to <code>llama.cpp</code> (<code>llamadart</code>{' '}
              0.21.0) without breaking existing Cactus bundles or chat history.
            </p>
          </Callout>

          <Prose>
            <h2>1. Surviving an upstream SDK archive</h2>
            <p>
              PocketLLM Lite initially shipped with Cactus Flutter 1.3, which was
              archived upstream in July 2026. Keeping Cactus isolated behind
              adapters (with telemetry disabled) allowed us to preserve support
              for existing Cactus bundles and Whisper transcription while moving
              active GGUF model execution onto <code>llama.cpp</code> through{' '}
              <code>llamadart</code>.
            </p>

            <h2>2. Split-ABI packaging without bloating 32-bit builds</h2>
            <p>
              Native shared libraries add tens of megabytes per CPU ABI.
              Shipping split APKs keeps each install focused:
            </p>
            <ul>
              <li>
                <strong><code>arm64-v8a</code>:</strong> includes both{' '}
                <code>libllama.so</code> and legacy <code>libcactus.so</code>.
              </li>
              <li>
                <strong><code>x86_64</code>:</strong> includes{' '}
                <code>llama.cpp</code> for desktop Android emulators and x86
                hardware.
              </li>
              <li>
                <strong><code>armeabi-v7a</code>:</strong> omits native model
                runtimes entirely (~54 MB) and serves as a lightweight client
                for Ollama or OpenAI-compatible servers.
              </li>
            </ul>

            <h2>3. Pinned starter weights &amp; RAM-aware context</h2>
            <p>
              Downloading 0.3–2.5 GB files over mobile connections fails
              regularly if you do not validate every byte. Starter models pin an
              exact byte size, SHA-256 digest, and upstream licence; partial files
              survive retries and mismatched hashes are rejected before
              registration.
            </p>
            <p>
              At runtime, PocketLLM Lite profiles free RAM, CPU cores, and ABI to
              rank starter models conservatively, defaults on-device{' '}
              <code>llama.cpp</code> to a 4,096-token context, falls back to
              2,048 tokens on tight memory, and automatically unloads weights on
              Android memory-pressure callbacks.
            </p>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Architecture',
                  title: 'GGUF vs Cactus bundles',
                  body: 'Why standard GGUF models replaced proprietary bundles.',
                  href: '/blog/gguf-vs-cactus-bundles',
                },
                {
                  label: 'Download',
                  title: 'Split-ABI APK matrix',
                  body: 'Compare arm64-v8a, x86_64, and armeabi-v7a builds.',
                  href: '/download',
                },
                {
                  label: 'Docs',
                  title: 'Contributing & build setup',
                  body: 'Pinned Flutter 3.41.9 toolchain and test commands.',
                  href: '/docs',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              { label: 'pubspec.yaml dependencies', href: `${GITHUB_REPO}/blob/main/pubspec.yaml` },
              { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Inspect the Flutter source."
        body="MIT licensed, pinned CI toolchain, and automated privacy regression suites."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* How we benchmark on real phones                                    */
/* ================================================================== */

export function RealPhoneBenchmarksPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'How we benchmark local LLMs on real phones, not just emulators',
          description:
            'Inside integration_test/llama_bench_test.dart and tool/bench_report.py: 4 rounds, 160 tokens, 2,048 context, CPU-only thermal logging, and why emulator numbers mislead.',
          path: '/blog/how-we-benchmark-on-real-phones',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Benchmarks"
        muted="Real phones,"
        title=" not desktop emulators."
        lede="Desktop emulators run on workstation CPUs and hide thermal throttling and Android background pauses. Here is the exact integration test and report script behind our Pixel 10 numbers."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'How we benchmark on real phones',
            path: '/blog/how-we-benchmark-on-real-phones',
          },
        ]}
      >
        <PostMeta
          path="/blog/how-we-benchmark-on-real-phones"
          published="2026-11-30"
        />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="One measured phone so far" tone="neutral">
            <p>
              Only a physical Pixel 10 (Tensor G5, 12 GB RAM, Android 17, CPU
              only) has been benchmarked across five models so far. An Android
              14 <code>x86_64</code> emulator ran Qwen3 0.6B at roughly 12 tok/s
              on a desktop CPU—which tells you nothing about phone thermals or
              memory bandwidth.
            </p>
          </Callout>

          <Prose>
            <h2>What integration_test/llama_bench_test.dart runs</h2>
            <p>
              Instead of guessing tokens per second from upstream desktop
              tables, PocketLLM Lite ships an on-device Flutter integration test
              that loads a pushed <code>.gguf</code> file and executes four
              back-to-back generation rounds:
            </p>
            <ul>
              <li>
                <strong>4 consecutive rounds</strong> of up to 160 tokens each
                (to surface thermal slowdown or system stalls between rounds).
              </li>
              <li>
                <strong>2,048-token context, Q4_K_M quantization, CPU only</strong>{' '}
                (matching the app&apos;s default non-Vulkan baseline).
              </li>
              <li>
                <strong>Time to first token (TTFT), median, best, and worst
                tok/s</strong> emitted as structured <code>BENCH &#123;json&#125;</code>{' '}
                lines.
              </li>
            </ul>

            <h2>Reproducing the run on your own Android phone</h2>
            <pre>
              <code>{`adb push model.gguf /data/local/tmp/bench-model.gguf
flutter test integration_test/llama_bench_test.dart -d DEVICE \\
  --dart-define=MODEL_NAME=qwen3-0.6b \\
  --dart-define=ROUNDS=4 --dart-define=TOKENS=160 --dart-define=CTX=2048`}</code>
            </pre>
            <p>
              You do not even need a PC to measure a single model: open{' '}
              <strong>Settings › System, Benchmark &amp; Updates › Inference
              Benchmark</strong> inside the app and copy the hardware-free
              compatibility summary to clipboard.
            </p>

            <h2>Why worst tok/s matters more than peak</h2>
            <p>
              On the Pixel 10 run, Qwen3 0.6B hit a 18.8 tok/s median and 24.7
              tok/s best, yet dropped to 1.8 tok/s in round 3 with battery
              temperature under 30 °C and no thermal warning. Publishing median,
              best, and worst side by side stops single-run cherry-picking.
            </p>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Benchmarks',
                  title: 'Full Pixel 10 benchmark table',
                  body: 'All five measured models, TTFT, load times, and outliers.',
                  href: '/benchmarks',
                },
                {
                  label: 'Story',
                  title: 'What 27.6 tokens per second feels like',
                  body: 'Reading speed versus model speed and thermal realities.',
                  href: '/blog/pixel-10-llama-cpp-benchmark',
                },
                {
                  label: 'Docs',
                  title: 'Quickstart guide',
                  body: 'Pick a model that fits your device RAM.',
                  href: '/docs/quickstart',
                },
              ]}
            />
          </div>

          <Sources
            items={[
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
          />
        </div>
      </section>

      <CtaBand
        title="Measure your own hardware."
        body="Run the built-in benchmark or integration test and contribute real numbers for your phone."
        version={version}
      />
    </>
  );
}

/* ================================================================== */
/* Audit network traffic with NetGuard                                */
/* ================================================================== */

export function AuditNetworkNetguardPost() {
  const version = getLatestVersion();
  return (
    <>
      <JsonLd
        data={articleSchema({
          title: 'How to audit PocketLLM Lite’s network traffic with NetGuard',
          description:
            'Verify zero background telemetry yourself: combine Android NetGuard or PCAPdroid with PocketLLM Lite’s built-in session audit log and Strict Offline Mode.',
          path: '/blog/audit-network-traffic-netguard',
          datePublished: '2026-11-30',
          dateModified: '2026-11-30',
        })}
      />
      <PageHero
        kicker="Verification"
        muted="Verify it yourself"
        title=" with NetGuard."
        lede="Do not trust any privacy claim on faith—including ours. Here is how to pair Android’s NetGuard or PCAPdroid with PocketLLM Lite’s network audit log and CI regression tests."
        trail={[
          { name: 'Blog', path: '/blog' },
          {
            name: 'Audit traffic with NetGuard',
            path: '/blog/audit-network-traffic-netguard',
          },
        ]}
      >
        <PostMeta
          path="/blog/audit-network-traffic-netguard"
          published="2026-11-30"
        />
      </PageHero>

      <section className="section-tight">
        <div className="shell narrow">
          <Callout title="What we verified vs. what you should verify" tone="good">
            <p>
              In the repository, automated unit/regression tests block ad and
              analytics SDKs and enforce per-hop redirect checks on the policy
              gateway, while Playwright verifies zero third-party requests on
              the website. On your own Android phone, you can independently
              watch OS-level sockets with NetGuard or PCAPdroid.
            </p>
          </Callout>

          <Prose>
            <h2>Step 1: Inspect the app&apos;s own gateway &amp; audit log</h2>
            <p>
              Every app-managed HTTP request in PocketLLM Lite routes through{' '}
              <code>NetworkGateway</code> and <code>NetworkPolicyService</code>,
              governed by <code>assets/network_policy.json</code>. Turn on{' '}
              <strong>Strict Offline Mode</strong> under{' '}
              <strong>Settings › Privacy &amp; Network</strong>, then open the
              session audit log to see allowed loopback connections versus
              blocked external attempts.
            </p>

            <h2>Step 2: Watch OS-level traffic with NetGuard or PCAPdroid</h2>
            <ol>
              <li>
                <strong>Download a GGUF model first</strong> on Wi-Fi (for
                example SmolLM2 360M or Qwen3 0.6B), then turn on{' '}
                <strong>Strict Offline Mode</strong> inside PocketLLM Lite.
              </li>
              <li>
                <strong>Enable logging in NetGuard or PCAPdroid</strong>{' '}
                filtered to the PocketLLM Lite package (
                <code>com.pocketllm.pocketllm_lite</code>).
              </li>
              <li>
                <strong>Run an offline session:</strong> open a chat, attach a
                local PDF for RAG, run a calculation tool, and leave the app
                open. You should see zero outbound external connections.
              </li>
              <li>
                <strong>Test an intentional action:</strong> trigger a Hugging
                Face search while Strict Offline is on—the app should block it
                before any packet leaves. Turn Strict Offline off and retry to
                see the exact destination host appear in both logs.
              </li>
            </ol>

            <h2>Why an OS firewall and an app boundary complement each other</h2>
            <p>
              Strict Offline is an application-level control: it cannot follow
              data after you hand a draft to an external email app or browser,
              and it does not override OS-level services such as your phone&apos;s
              installed TTS vendor. Running an OS VPN-based logger like NetGuard
              gives you a second, independent check at the Android socket layer.
            </p>

            <p>
              If you try it on your phone, open a GitHub issue or discussion
              with the model and device you ran — real hardware reports help
              everyone.
            </p>
          </Prose>

          <div className="section" style={{ paddingBottom: 0 }}>
            <RelatedGrid
              items={[
                {
                  label: 'Security',
                  title: 'Strict Offline is not airplane mode',
                  body: 'What the gateway blocks, what loopback allows, and edge cases.',
                  href: '/blog/strict-offline-is-not-airplane-mode',
                },
                {
                  label: 'Policy',
                  title: 'Why this app has no analytics',
                  body: 'The CI test that fails builds if telemetry packages appear.',
                  href: '/blog/no-analytics-policy',
                },
                {
                  label: 'Privacy',
                  title: 'Full Privacy Policy',
                  body: 'Complete permission table and data inventory.',
                  href: '/privacy',
                },
              ]}
            />
          </div>

          <Sources
            items={[
              {
                label: 'Network policy manifest',
                href: `${GITHUB_REPO}/blob/main/assets/network_policy.json`,
              },
              {
                label: 'No-ads / no-analytics regression test',
                href: `${GITHUB_REPO}/blob/main/test/regressions/no_ads_or_analytics_test.dart`,
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Verify every request yourself."
        body="Inspect the gateway source, run Strict Offline, and audit every connection in real time."
        version={version}
      />
    </>
  );
}
