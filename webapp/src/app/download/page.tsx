import type { Metadata } from 'next';
import { DownloadPage } from '@/features/site/views/core';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/download');

export default function Page() {
  return <DownloadPage />;
}
