import type { Metadata } from 'next';
import { PixelBenchmarkPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/blog/pixel-10-llama-cpp-benchmark'
);

export default function Page() {
  return <PixelBenchmarkPost />;
}
