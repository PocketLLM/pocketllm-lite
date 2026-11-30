import type { Metadata } from 'next';
import { LocalOpenAiApiPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/local-openai-api-android');

export default function Page() {
  return <LocalOpenAiApiPost />;
}
