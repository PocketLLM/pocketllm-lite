import type { Metadata } from 'next';
import { PcOllamaLmStudioAndroidPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/use-pc-ollama-lm-studio-from-android');

export default function Page() {
  return <PcOllamaLmStudioAndroidPost />;
}
