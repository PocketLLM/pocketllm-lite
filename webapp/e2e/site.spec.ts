import { expect, test } from '@playwright/test';

const CORE_ROUTES: [string, RegExp][] = [
  ['/', /Blorple: Private, offline AI workspace for Android/],
  ['/features', /^Features/],
  ['/docs', /^Documentation/],
  ['/docs/quickstart', /^Quickstart/],
  ['/download', /^Download for Android/],
  ['/changelog', /^Changelog/],
  ['/benchmarks', /^Benchmarks/],
  ['/faq', /^Frequently asked questions/],
  ['/security', /^Security and privacy model/],
  ['/compare', /^Compare local AI apps/],
  ['/compare/blorple-vs-pocketpal-ai', /^Blorple vs PocketPal AI/],
  [
    '/compare/best-offline-ai-apps-android-2026',
    /^Best offline AI apps for Android in 2026/,
  ],
  ['/use-cases', /^Use cases/],
  ['/use-cases/ollama-android-client', /^Ollama on Android/],
  ['/blog', /^Blorple blog/],
  ['/blog/ollama-on-android-termux', /^How to run Ollama on Android/],
  ['/blog/local-openai-api-android', /^Run a local OpenAI-compatible API server on Android/],
  ['/blog/building-flutter-on-device-llm-app', /^How we built an on-device LLM app in Flutter/],
  ['/blog/how-we-benchmark-on-real-phones', /^How we benchmark local LLMs/],
  ['/blog/audit-network-traffic-netguard', /^Audit Blorple network traffic on Android/],
  ['/blog/pocketllm-lite-is-now-blorple', /^PocketLLM Lite is now Blorple/],
  ['/privacy', /^Privacy policy/],
  ['/terms', /^Terms of service/],
];

test('every core route renders with unique title, single H1, and canonical URL', async ({
  page,
}) => {
  for (const [path, titlePattern] of CORE_ROUTES) {
    const response = await page.goto(path);
    expect(response?.status(), path).toBe(200);
    await expect(page).toHaveTitle(titlePattern);

    const title = await page.title();
    const brandMatches = title.match(/Blorple/g) ?? [];
    expect(brandMatches.length, `Duplicate brand in title: ${title}`).toBeLessThanOrEqual(1);

    await expect(page.locator('h1:visible'), path).toHaveCount(1);

    const canonical = await page
      .locator('link[rel="canonical"]')
      .getAttribute('href');
    expect(canonical, path).toMatch(
      /^https:\/\/www\.blorple\.app(\/.*)?$/
    );
  }
});

test('no literal HTML apostrophe entities appear in rendered copy', async ({
  page,
}) => {
  for (const path of ['/faq', '/security', '/compare']) {
    await page.goto(path);
    const bodyText = await page.locator('main').innerText();
    expect(bodyText, path).not.toContain('&apos;');
  }
});

test('faq includes GGUF vs Cactus and supported languages answers', async ({
  page,
}) => {
  await page.goto('/faq');
  await expect(
    page.getByText('What is the difference between GGUF models and Cactus bundles?')
  ).toBeVisible();
  await expect(
    page.getByText('What languages does Blorple support?')
  ).toBeVisible();
});

test('structured data JSON-LD is emitted on key pages', async ({ page }) => {
  for (const path of [
    '/',
    '/faq',
    '/blog/ollama-on-android-termux',
    '/compare/blorple-vs-pocketpal-ai',
    '/privacy',
    '/terms',
  ]) {
    await page.goto(path);
    const count = await page
      .locator('script[type="application/ld+json"]')
      .count();
    expect(count, path).toBeGreaterThanOrEqual(1);
  }
});

test('discovery endpoints and OG image route respond with 200', async ({
  request,
}) => {
  const sitemap = await request.get('/sitemap.xml');
  expect(sitemap.status()).toBe(200);
  const sitemapText = await sitemap.text();
  expect(sitemapText).toContain('https://www.blorple.app/privacy');
  expect(sitemapText).toContain(
    'https://www.blorple.app/blog/ollama-on-android-termux'
  );
  expect(sitemapText).toContain('https://www.blorple.app/use-cases');

  const robots = await request.get('/robots.txt');
  expect(robots.status()).toBe(200);
  expect(await robots.text()).toContain(
    'Sitemap: https://www.blorple.app/sitemap.xml'
  );

  const llms = await request.get('/llms.txt');
  expect(llms.status()).toBe(200);
  expect(await llms.text()).toContain('# Blorple');

  const og = await request.get('/og?title=Test&kicker=Test');
  expect(og.status()).toBe(200);
  expect(og.headers()['content-type']).toContain('image/png');
});

test('permanent redirects resolve cleanly to canonical slugs', async ({
  request,
}) => {
  const redirects: [string, string][] = [
    ['/releases', '/download'],
    [
      '/compare/pocketllm-lite-vs-pocketpal-ai',
      '/compare/blorple-vs-pocketpal-ai',
    ],
    ['/compare/pocketllm-vs-ollama', '/compare/blorple-vs-ollama'],
    ['/privacy-policy', '/privacy'],
    ['/terms-of-service', '/terms'],
  ];

  for (const [source, destination] of redirects) {
    const res = await request.get(source, { maxRedirects: 0 });
    expect(res.status(), source).toBe(308);
    expect(res.headers()['location'], source).toBe(destination);
  }
});

test('download page renders release cards from snapshot and filters search', async ({
  page,
}) => {
  await page.goto('/download');
  await expect(page.locator('.release-card').first()).toBeVisible();
  await page.getByLabel('Search releases').fill('zzzz-no-such-version');
  await expect(page.getByText(/No releases match/)).toBeVisible();
});

test('the screens gallery is one row that scrolls with the arrow buttons', async ({
  page,
}) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto('/');
  const rail = page.locator('.screens-rail');
  await expect(rail).toBeVisible();
  await expect(rail.getByText(/orbs/i)).toHaveCount(0);
  const firstTop = await rail.locator('.screen-card').first().evaluate((el) => el.getBoundingClientRect().top);
  const lastTop = await rail.locator('.screen-card').last().evaluate((el) => el.getBoundingClientRect().top);
  expect(lastTop).toBe(firstTop);
  await expect(page.getByRole('button', { name: 'Previous screens' })).toBeDisabled();
  await page.getByRole('button', { name: 'Next screens' }).click();
  await expect.poll(() => rail.evaluate((el) => el.scrollLeft)).toBeGreaterThan(0);
  const pageOverflow = await page.evaluate(
    () => document.documentElement.scrollWidth - window.innerWidth
  );
  expect(pageOverflow).toBeLessThanOrEqual(1);
});

test('footer lists directories and write-ups with safe, tappable links', async ({
  page,
}) => {
  await page.goto('/');
  for (const id of ['footer-listed-on', 'footer-read-more']) {
    const row = page.getByTestId(id);
    await expect(row).toBeVisible();
    const links = row.locator('a');
    expect(await links.count()).toBeGreaterThan(0);
    for (const link of await links.all()) {
      await expect(link).toHaveAttribute('target', '_blank');
      const rel = (await link.getAttribute('rel')) ?? '';
      expect(rel).toContain('noopener');
      expect(rel).not.toContain('nofollow');
      const box = await link.boundingBox();
      expect(box?.height ?? 0).toBeGreaterThanOrEqual(43);
    }
  }
  await expect(
    page.getByTestId('footer-listed-on').locator('a[href^="https://goodaitools.com/"] img'),
  ).toBeVisible();
});

test('blog posts filter by category, topic and search', async ({ page }) => {
  await page.goto('/blog');
  const cards = page.locator('.post-card');
  const total = await cards.count();
  expect(total).toBeGreaterThanOrEqual(20);

  await page.getByRole('button', { name: /^Benchmarks/ }).click();
  await expect(page).toHaveURL(/category=benchmarks/);
  await expect(cards).toHaveCount(2);

  await page.goto('/blog?topic=voice');
  await expect(cards).toHaveCount(2);

  await page.getByRole('searchbox').fill('no such post');
  await expect(cards).toHaveCount(0);
  await page.getByRole('button', { name: 'Clear filters' }).click();
  await expect(cards).toHaveCount(total);
});

test('the top bar leads to the beta sign-up', async ({ page, request }) => {
  await page.goto('/');
  await page.getByRole('link', { name: /Join the testers/ }).click();
  await expect(page).toHaveURL(/\/beta$/);
  await expect(page.getByRole('textbox', { name: 'Google account email' })).toBeVisible();

  const bad = await request.post('/api/beta', {
    headers: { origin: new URL(page.url()).origin },
    data: { email: 'not-an-email' },
  });
  expect(bad.status()).toBe(400);

  const foreign = await request.post('/api/beta', {
    headers: { origin: 'https://evil.example' },
    data: { email: 'me@example.com' },
  });
  expect(foreign.status()).toBe(403);
});
