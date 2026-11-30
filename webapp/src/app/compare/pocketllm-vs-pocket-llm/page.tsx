import type { Metadata } from 'next';
import { PocketLlmComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare/pocketllm-vs-pocket-llm');

export default function Page() {
  return <PocketLlmComparison />;
}
