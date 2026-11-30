import type { Metadata } from 'next';
import Link from 'next/link';
import { PageHero, RelatedGrid } from '@/features/site/page-parts';

export const metadata: Metadata = {
  title: 'Page not found',
  description:
    'The page you requested does not exist on PocketLLM Lite. Browse downloads, docs, comparisons, blog posts, or the FAQ.',
  robots: { index: false, follow: true },
};

export default function NotFound() {
  return (
    <>
      <PageHero
        kicker="404"
        muted="Page"
        title=" not found."
        lede="That route does not exist on this site. Use one of the verified paths below to download the APK, read the docs, or inspect the comparisons."
      >
        <div className="hero-actions center-row">
          <Link className="btn-glow" href="/">
            <span>Back to home</span>
          </Link>
          <Link className="btn-ghost" href="/download">
            Download APK
          </Link>
        </div>
      </PageHero>
      <section className="section-tight">
        <div className="shell">
          <RelatedGrid
            items={[
              {
                label: 'Home',
                title: 'PocketLLM Lite overview',
                body: 'Offline AI chat for Android with on-device GGUF models and zero analytics.',
                href: '/',
              },
              {
                label: 'Download',
                title: 'Android APKs & checksums',
                body: 'Pick arm64-v8a, x86_64, or armeabi-v7a and verify the SHA-256.',
                href: '/download',
              },
              {
                label: 'Docs',
                title: 'Documentation & quickstart',
                body: 'Install, choose a model, connect Ollama, and test Strict Offline.',
                href: '/docs',
              },
              {
                label: 'Compare',
                title: 'Local AI app comparisons',
                body: 'Honest comparisons against PocketPal AI, MLC LLM, Pocket LLM, and Ollama.',
                href: '/compare',
              },
              {
                label: 'Blog',
                title: 'Engineering & setup notes',
                body: 'Termux Ollama guides, airplane mode checks, RAG, and benchmarks.',
                href: '/blog',
              },
              {
                label: 'FAQ',
                title: 'Frequently asked questions',
                body: 'Straight answers on signing, RAM limits, voice, and privacy.',
                href: '/faq',
              },
            ]}
          />
        </div>
      </section>
    </>
  );
}
