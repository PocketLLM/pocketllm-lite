import { expect, test } from '@playwright/test';

test('every page has its own title and heading', async ({ page }) => {
  const pages: [string, RegExp][] = [
    ['/', /Private AI that lives in your pocket/],
    ['/#/features', /^Features/],
    ['/#/docs', /^Docs/],
    ['/#/releases', /^Downloads/],
    ['/#/changelog', /^Changelog/],
    ['/#/privacy', /^Privacy Policy/],
    ['/#/terms', /^Terms of Service/],
  ];
  for (const [path, title] of pages) {
    await page.goto(path);
    await expect(page).toHaveTitle(title);
    await expect(page.getByRole('heading', { level: 1 }).first()).toBeVisible();
  }
});

test('the web app is marked coming soon', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('navigation', { name: 'Main' }).getByText('Soon')).toBeVisible();
  await page.goto('/#/app');
  await expect(page.getByRole('heading', { level: 1 })).toContainText('coming soon');
  await expect(page).toHaveTitle(/coming soon/);
});

test('releases list downloads from the build-time snapshot', async ({ page }) => {
  await page.goto('/#/releases');
  await expect(page.locator('.release-card').first()).toBeVisible();
  await page.getByLabel('Search releases').fill('zzzz-no-such-version');
  await expect(page.getByText(/No releases match/)).toBeVisible();
});

test('the download button gives the latest APK and offers other builds', async ({ page }) => {
  await page.goto('/');
  const button = page.getByRole('link', { name: /download for android/i }).first();
  await expect(button).toHaveAttribute('href', /\/releases\/download\/v[\d.]+\/.+\.apk$/);

  const note = page.locator('.hero-copy .download-note');
  // Only the way out to other builds; no version or size text.
  await expect(note).not.toContainText(/MB/);
  await expect(note.getByRole('link', { name: /older phone/i })).toHaveAttribute('href', '#/releases');
});

test('the screens gallery has no orbs card and no horizontal scroll on desktop', async ({ page }) => {
  await page.setViewportSize({ width: 1440, height: 900 });
  await page.goto('/');
  const rail = page.locator('.screens-rail');
  await expect(rail).toBeVisible();
  await expect(rail.getByText(/orbs/i)).toHaveCount(0);
  const overflow = await rail.evaluate((el) => el.scrollWidth - el.clientWidth);
  expect(overflow).toBeLessThanOrEqual(1);
  await expect(page.getByText('Run free, open-weight models from')).toHaveCount(0);
});
