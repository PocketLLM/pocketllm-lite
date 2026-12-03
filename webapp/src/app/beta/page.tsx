import { getSitePage } from '@/features/site/routes';
import { pageMetadata } from '@/features/site/seo';
import { BetaPage } from '@/features/site/views/beta';

export const metadata = pageMetadata(getSitePage('/beta'));

export default function Page() {
  return <BetaPage />;
}
