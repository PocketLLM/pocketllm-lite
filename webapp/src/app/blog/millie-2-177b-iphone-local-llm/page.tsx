import type { Metadata } from 'next';
import { Millie2IphonePost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/millie-2-177b-iphone-local-llm');

export default function Page() {
  return <Millie2IphonePost />;
}
