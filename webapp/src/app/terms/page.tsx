import type { Metadata } from 'next';
import { TermsPage } from '@/features/site/views/legal';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/terms');

export default function Page() {
  return <TermsPage />;
}
