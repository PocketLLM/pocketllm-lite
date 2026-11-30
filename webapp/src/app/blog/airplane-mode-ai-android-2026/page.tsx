import type { Metadata } from 'next';
import { AirplaneModeAiPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/airplane-mode-ai-android-2026');

export default function Page() {
  return <AirplaneModeAiPost />;
}
