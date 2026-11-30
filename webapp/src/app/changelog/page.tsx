import type { Metadata } from 'next';
import { ChangelogPage } from '@/features/site/views/core';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/changelog');

export default function Page() {
  return <ChangelogPage />;
}
