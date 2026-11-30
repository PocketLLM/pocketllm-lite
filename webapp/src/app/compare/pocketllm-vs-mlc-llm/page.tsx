import type { Metadata } from 'next';
import { MlcComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare/pocketllm-vs-mlc-llm');

export default function Page() {
  return <MlcComparison />;
}
