import type { Metadata } from 'next';
import { BestLocalLlm8GbAndroidPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/best-local-llm-8gb-android');

export default function Page() {
  return <BestLocalLlm8GbAndroidPost />;
}
