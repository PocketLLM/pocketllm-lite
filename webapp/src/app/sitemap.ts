import type { MetadataRoute } from 'next';
import { absoluteUrl } from '@/features/site/config';
import { SITE_PAGES } from '@/features/site/routes';

/**
 * The sitemap is generated from the same route registry that supplies page
 * metadata, so a page cannot ship without appearing here. `lastModified` is the
 * page's own edit date, not the build time.
 */
export default function sitemap(): MetadataRoute.Sitemap {
  return SITE_PAGES.map((page) => ({
    url: absoluteUrl(page.path),
    lastModified: new Date(`${page.lastModified}T00:00:00.000Z`),
    changeFrequency: page.changeFrequency,
    priority: page.priority,
  }));
}

export const dynamic = 'force-static';
export const revalidate = 3600;
