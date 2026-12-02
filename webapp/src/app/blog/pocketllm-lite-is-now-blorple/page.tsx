import type { Metadata } from 'next';
import { RenamePost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/pocketllm-lite-is-now-blorple');

export default function Page() {
  return <RenamePost />;
}
