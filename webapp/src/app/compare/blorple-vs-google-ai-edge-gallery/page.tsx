import type { Metadata } from 'next';
import { GoogleAiEdgeGalleryComparison } from '@/features/site/views/compare';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor(
  '/compare/blorple-vs-google-ai-edge-gallery'
);

export default function Page() {
  return <GoogleAiEdgeGalleryComparison />;
}
