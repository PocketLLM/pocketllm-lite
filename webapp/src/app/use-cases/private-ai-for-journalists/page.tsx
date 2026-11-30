import type { Metadata } from 'next';
import { JournalistsPage } from '@/features/site/views/use-cases';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/use-cases/private-ai-for-journalists'
);

export default function Page() {
  return <JournalistsPage />;
}
