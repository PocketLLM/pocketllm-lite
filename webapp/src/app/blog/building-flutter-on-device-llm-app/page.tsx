import type { Metadata } from 'next';
import { BuildingFlutterLlmPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/building-flutter-on-device-llm-app');

export default function Page() {
  return <BuildingFlutterLlmPost />;
}
