import type { Metadata } from 'next';
import { Gemma4AndroidPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/run-gemma-4-on-android-offline');

export default function Page() {
  return <Gemma4AndroidPost />;
}
