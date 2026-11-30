import type { Metadata } from 'next';
import { QuickstartPage } from '@/features/site/views/core';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/docs/quickstart');

export default function Page() {
  return <QuickstartPage />;
}
