import type { Metadata } from 'next';
import { UseCasesIndexPage } from '@/features/site/views/use-cases';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/use-cases');

export default function Page() {
  return <UseCasesIndexPage />;
}
