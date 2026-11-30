import type { Metadata } from 'next';
import { SecurityPage } from '@/features/site/views/answers';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/security');

export default function Page() {
  return <SecurityPage />;
}
