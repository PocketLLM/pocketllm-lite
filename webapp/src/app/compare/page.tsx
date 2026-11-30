import type { Metadata } from 'next';
import { CompareHubPage } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare');

export default function Page() {
  return <CompareHubPage />;
}
