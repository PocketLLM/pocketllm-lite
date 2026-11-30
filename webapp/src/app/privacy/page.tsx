import type { Metadata } from 'next';
import { PrivacyPage } from '@/features/site/views/legal';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/privacy');

export default function Page() {
  return <PrivacyPage />;
}
