import type { Metadata } from 'next';
import { OllamaAndroidTermuxPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/ollama-on-android-termux');

export default function Page() {
  return <OllamaAndroidTermuxPost />;
}
