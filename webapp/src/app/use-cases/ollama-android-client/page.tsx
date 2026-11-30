import type { Metadata } from 'next';
import { OllamaGuidePage } from '@/features/site/views/use-cases';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/use-cases/ollama-android-client');

export default function Page() {
  return <OllamaGuidePage />;
}
