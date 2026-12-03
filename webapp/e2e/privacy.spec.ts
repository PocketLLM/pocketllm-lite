import { expect, test } from '@playwright/test';

const PAGES = [
  '/',
  '/features',
  '/docs',
  '/download',
  '/beta',
  '/compare',
  '/use-cases',
  '/blog',
  '/privacy',
  '/terms',
  '/security',
];

/**
 * A privacy-first product cannot phone home from its own website: no
 * third-party fonts, scripts, analytics or GitHub API calls on any page.
 */
test('no page makes a third-party request', async ({ page, baseURL }) => {
  const origins = new Set<string>();
  page.on('request', (request) => {
    const url = new URL(request.url());
    if (url.protocol === 'http:' || url.protocol === 'https:') {
      origins.add(url.origin);
    }
  });

  for (const path of PAGES) {
    await page.goto(path);
    await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
    await page.waitForLoadState('networkidle');
  }

  expect([...origins]).toEqual([new URL(baseURL!).origin]);
});

test('responses carry the security headers', async ({ request }) => {
  const response = await request.get('/');
  const headers = response.headers();
  expect(headers['content-security-policy']).toContain("default-src 'self'");
  expect(headers['content-security-policy']).toContain("frame-ancestors 'none'");
  expect(headers['x-content-type-options']).toBe('nosniff');
  expect(headers['x-frame-options']).toBe('DENY');
  expect(headers['referrer-policy']).toBe('strict-origin-when-cross-origin');
  expect(headers['x-powered-by']).toBeUndefined();
});
