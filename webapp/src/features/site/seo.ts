import type { Metadata } from 'next';
import { SITE_NAME, SITE_URL, absoluteUrl } from './config';
import { getSitePage } from './routes';

/**
 * Every social card points at the dynamic Open Graph route. Search engines
 * index the page itself; social and chat apps get a fast 1200x630 PNG with the
 * page's own title, which is much better than one shared image for 25 pages.
 */
export function ogImageUrl(title: string, kicker = SITE_NAME): string {
  const params = new URLSearchParams({ title, kicker });
  return `/og?${params.toString()}`;
}

/** The home page uses the static brand card: wordmark and tagline only. */
export const HOME_OG_IMAGE = '/blorple-og.png';

export function pageMetadata(input: {
  title: string;
  description: string;
  path: string;
  /** Short label above the title on the social card. */
  kicker?: string;
  /** Article-style pages use `article`. */
  type?: 'website' | 'article' | 'profile';
  publishedTime?: string;
  modifiedTime?: string;
  keywords?: string[];
  noIndex?: boolean;
}): Metadata {
  const {
    title,
    description,
    path,
    kicker = SITE_NAME,
    type = 'website',
    publishedTime,
    modifiedTime,
    keywords,
    noIndex = false,
  } = input;

  const socialTitle = title.includes(SITE_NAME) ? title : `${title} · ${SITE_NAME}`;
  const image = path === '/' ? HOME_OG_IMAGE : ogImageUrl(title, kicker);
  const imageAlt = `${socialTitle} — ${description.slice(0, 120)}`;

  return {
    title: title.includes(SITE_NAME) ? { absolute: title } : title,
    description,
    keywords,
    alternates: { canonical: path },
    robots: noIndex
      ? { index: false, follow: false }
      : { index: true, follow: true },
    openGraph: {
      type: type === 'article' ? 'article' : 'website',
      title: socialTitle,
      description,
      url: absoluteUrl(path),
      siteName: SITE_NAME,
      locale: 'en_US',
      images: [{ url: image, width: 1200, height: 630, alt: imageAlt }],
      ...(type === 'article' && publishedTime
        ? { publishedTime, modifiedTime: modifiedTime ?? publishedTime }
        : {}),
    },
    twitter: {
      card: 'summary_large_image',
      title: socialTitle,
      description,
      images: [{ url: image, alt: imageAlt }],
    },
  };
}

/**
 * Metadata for a registered route. Keeping the title, description and social
 * card in the route registry means the sitemap, llms.txt and the page itself
 * cannot disagree.
 */
export function metadataFor(path: string): Metadata {
  const page = getSitePage(path);
  return pageMetadata({
    title: page.title,
    description: page.description,
    path: page.path,
    kicker: page.kicker,
    type: page.type === 'article' ? 'article' : 'website',
    publishedTime: page.publishedTime,
    modifiedTime: page.modifiedTime,
    keywords: page.keywords,
  });
}

/**
 * Stable dates in the sitemap: a page's own last-edit date, not the build
 * clock, so `lastModified` means something to crawlers.
 */
export function contentDate(date = '2026-11-30'): Date {
  return new Date(`${date}T00:00:00.000Z`);
}

export const siteOrigin = SITE_URL;
