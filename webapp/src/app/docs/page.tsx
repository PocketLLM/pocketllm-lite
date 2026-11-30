import type { Metadata } from 'next';
import { DocsPage } from '@/features/site/views/core';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/docs');

export default function Page() {
  return <DocsPage />;
}
