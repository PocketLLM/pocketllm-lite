import type { Metadata } from 'next';
import { HomePage } from '@/features/site/views/core';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/');

export default function Page() {
  return <HomePage />;
}
