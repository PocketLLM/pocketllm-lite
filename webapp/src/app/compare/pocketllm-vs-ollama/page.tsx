import type { Metadata } from 'next';
import { OllamaComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare/pocketllm-vs-ollama');

export default function Page() {
  return <OllamaComparison />;
}
