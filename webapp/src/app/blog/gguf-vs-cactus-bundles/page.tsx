import type { Metadata } from 'next';
import { GgufVsCactusPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/gguf-vs-cactus-bundles');

export default function Page() {
  return <GgufVsCactusPost />;
}
