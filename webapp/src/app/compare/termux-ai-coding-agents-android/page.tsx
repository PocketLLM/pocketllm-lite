import type { Metadata } from 'next';
import { TermuxCodingAgentsComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/compare/termux-ai-coding-agents-android'
);

export default function Page() {
  return <TermuxCodingAgentsComparison />;
}
