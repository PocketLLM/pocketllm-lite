import type { Metadata } from 'next';
import { WhisperOfflineVoiceAndroidPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/whisper-offline-voice-android');

export default function Page() {
  return <WhisperOfflineVoiceAndroidPost />;
}
