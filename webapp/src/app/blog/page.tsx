import type { Metadata } from 'next';
import { BlogIndexPage } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog');

export default function Page() {
  return <BlogIndexPage />;
}
