import type { Metadata } from 'next';
import { StrictOfflinePost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/blog/strict-offline-is-not-airplane-mode'
);

export default function Page() {
  return <StrictOfflinePost />;
}
