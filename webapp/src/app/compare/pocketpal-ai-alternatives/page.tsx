import type { Metadata } from 'next';
import { PocketPalAlternativesPage } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/compare/pocketpal-ai-alternatives'
);

export default function Page() {
  return <PocketPalAlternativesPage />;
}
