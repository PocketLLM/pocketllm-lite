import type { Metadata } from 'next';
import { AndroidCodingAgentPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/ai-coding-agent-on-android-termux');

export default function Page() {
  return <AndroidCodingAgentPost />;
}
