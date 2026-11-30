import type { Metadata } from 'next';
import { DebugSignedPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/debug-signed-apks');

export default function Page() {
  return <DebugSignedPost />;
}
