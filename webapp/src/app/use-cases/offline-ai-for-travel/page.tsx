import type { Metadata } from 'next';
import { TravelPage } from '@/features/site/views/use-cases';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/use-cases/offline-ai-for-travel');

export default function Page() {
  return <TravelPage />;
}
