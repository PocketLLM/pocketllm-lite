'use client';

/**
 * Root page — the only user-visible route.
 *
 * Renders the PocketLLM Lite website. Pages are hash routes (#/features,
 * #/docs, #/releases, …) so the site works on any static host. The web chat
 * (#/app) is not offered yet: that route shows a "coming soon" page. The old
 * web workspace code stays in src/features/app but is not routed.
 */
import { Site } from '@/features/site/site';

export default function Page() {
  return <Site />;
}
