import type { Metadata } from 'next';
import { RealPhoneBenchmarksPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/how-we-benchmark-on-real-phones');

export default function Page() {
  return <RealPhoneBenchmarksPost />;
}
