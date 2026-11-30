import type { Metadata } from 'next';
import { FeaturesPage } from '@/features/site/views/core';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/features');

export default function Page() {
  return <FeaturesPage />;
}
