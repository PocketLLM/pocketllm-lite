import { getSitePage } from '@/features/site/routes';
import { pageMetadata } from '@/features/site/seo';
import { CodePage } from '@/features/site/views/code';

export const metadata = pageMetadata(getSitePage('/code'));

export default function Page() {
  return <CodePage />;
}
