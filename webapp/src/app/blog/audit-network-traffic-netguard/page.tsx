import type { Metadata } from 'next';
import { AuditNetworkNetguardPost } from '@/features/site/views/blog';
import { metadataFor } from '@/features/site/seo';

export const metadata: Metadata = metadataFor('/blog/audit-network-traffic-netguard');

export default function Page() {
  return <AuditNetworkNetguardPost />;
}
