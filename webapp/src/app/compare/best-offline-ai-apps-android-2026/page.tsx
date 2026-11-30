import type { Metadata } from 'next';
import { BestOfflineAppsPage } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/compare/best-offline-ai-apps-android-2026'
);

export default function Page() {
  return <BestOfflineAppsPage />;
}
