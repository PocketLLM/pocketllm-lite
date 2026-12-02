import type { Metadata } from 'next';
import { RunGgufAndroidPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/run-gguf-models-on-android');

export default function Page() {
  return <RunGgufAndroidPost />;
}
