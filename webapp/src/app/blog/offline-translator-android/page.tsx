import type { Metadata } from 'next';
import { OfflineTranslatorPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/offline-translator-android');

export default function Page() {
  return <OfflineTranslatorPost />;
}
