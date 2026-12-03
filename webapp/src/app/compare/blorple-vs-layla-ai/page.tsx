import type { Metadata } from 'next';
import { LaylaComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare/blorple-vs-layla-ai');

export default function Page() {
  return <LaylaComparison />;
}
