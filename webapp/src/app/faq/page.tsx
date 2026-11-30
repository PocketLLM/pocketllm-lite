import type { Metadata } from 'next';
import { FaqPage } from '@/features/site/views/answers';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/faq');

export default function Page() {
  return <FaqPage />;
}
