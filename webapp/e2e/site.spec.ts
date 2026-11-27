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
