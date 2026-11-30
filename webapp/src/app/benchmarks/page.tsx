import type { Metadata } from 'next';
import { BenchmarksPage } from '@/features/site/views/answers';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/benchmarks');

export default function Page() {
  return <BenchmarksPage />;
}
