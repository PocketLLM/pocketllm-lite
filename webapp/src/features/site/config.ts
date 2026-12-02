/**
 * One place for the site's canonical identity.
 *
 * Every canonical URL, sitemap entry and structured-data reference points at
 * SITE_URL. The old Vercel domain redirects here (see next.config.ts).
 */
export const SITE_URL = 'https://www.blorple.app';
export const SITE_NAME = 'Blorple';
export const SITE_TAGLINE = 'Private AI that lives on your phone.';
/** Internal reference for legacy slugs and schema alternateName; never add a "Formerly" banner to the homepage. */
export const FORMER_NAME = 'PocketLLM Lite';
export const RENAMED_ON = '2026-12-02';
export const GITHUB_REPO = 'https://github.com/blorpleapp/blorple';
export const GITHUB_ORG = 'https://github.com/blorpleapp';
export const LICENSE_URL = `${GITHUB_REPO}/blob/main/LICENSE`;
export const SECURITY_URL = `${GITHUB_REPO}/blob/main/SECURITY.md`;
export const KNOWN_LIMITATIONS_URL = `${GITHUB_REPO}/blob/main/docs/KNOWN_LIMITATIONS.md`;
export const DEVICE_COMPAT_URL = `${GITHUB_REPO}/blob/main/docs/DEVICE_COMPATIBILITY.md`;
export const RELEASES_URL = `${GITHUB_REPO}/releases`;
export const SUPPORT_EMAIL = 'prashantc592114@gmail.com';

/** Facts about the shipped Android app. Keep these in sync with pubspec.yaml. */
export const APP_VERSION = '1.0.64';
export const APP_RELEASED_AT = '2026-12-02';
export const CONTENT_UPDATED = '2026-12-02';
export const ANDROID_MIN = 'Android 7.0 (API 24)';
export const PACKAGE_ID = 'com.pocketllm.pocketllm_lite';

export const DOWNLOAD_PATH = '/download';

export const NAV_LINKS: { label: string; href: string }[] = [
  { label: 'Code', href: '/code' },
  { label: 'Features', href: '/features' },
  { label: 'Docs', href: '/docs' },
  { label: 'Compare', href: '/compare' },
  { label: 'Blog', href: '/blog' },
];

export const FOOTER_PRODUCT = [
  { label: 'Code', href: '/code' },
  { label: 'Features', href: '/features' },
  { label: 'Download', href: DOWNLOAD_PATH },
  { label: 'Changelog', href: '/changelog' },
  { label: 'Benchmarks', href: '/benchmarks' },
  { label: 'Compare', href: '/compare' },
] as const;

export const FOOTER_RESOURCES = [
  { label: 'Documentation', href: '/docs' },
  { label: 'Quickstart', href: '/docs/quickstart' },
  { label: 'Blog', href: '/blog' },
  { label: 'FAQ', href: '/faq' },
  { label: 'Security', href: '/security' },
  { label: 'Known limitations', href: KNOWN_LIMITATIONS_URL },
] as const;

export const FOOTER_LEGAL = [
  { label: 'Privacy policy', href: '/privacy' },
  { label: 'Terms of service', href: '/terms' },
  { label: 'MIT licence', href: LICENSE_URL },
] as const;

export const FOOTER_USE_CASES = [
  { label: 'Offline AI for travel', href: '/use-cases/offline-ai-for-travel' },
  {
    label: 'Private AI for journalists',
    href: '/use-cases/private-ai-for-journalists',
  },
  {
    label: 'Ollama Android client',
    href: '/use-cases/ollama-android-client',
  },
] as const;

export function absoluteUrl(path = '/'): string {
  return new URL(path, SITE_URL).toString();
}
