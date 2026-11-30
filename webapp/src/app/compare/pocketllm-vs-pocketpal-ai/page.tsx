import type { Metadata } from 'next';
import { PocketPalComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare/pocketllm-vs-pocketpal-ai');

export default function Page() {
  return <PocketPalComparison />;
}
