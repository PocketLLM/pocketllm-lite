import type { Metadata } from 'next';
import { NoAnalyticsPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/no-analytics-policy');

export default function Page() {
  return <NoAnalyticsPost />;
}
