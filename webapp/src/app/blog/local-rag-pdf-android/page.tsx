import type { Metadata } from 'next';
import { LocalRagPdfPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/local-rag-pdf-android');

export default function Page() {
  return <LocalRagPdfPost />;
}
