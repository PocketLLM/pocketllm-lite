import type { Metadata } from 'next';
import { OllamaComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/compare/blorple-vs-ollama');

export default function Page() {
  return <OllamaComparison />;
}
