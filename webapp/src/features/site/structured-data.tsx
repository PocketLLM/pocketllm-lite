import {
  APP_VERSION,
  FORMER_NAME,
  GITHUB_REPO,
  LICENSE_URL,
  SITE_NAME,
  SITE_TAGLINE,
  SITE_URL,
  absoluteUrl,
} from './config';
import { getLatestAPKUrl, getLatestVersion } from './releases-server';

/**
 * Structured data for search engines and AI answer engines. One @graph in the
 * root layout describes the product, the project and the site; pages add their
 * own breadcrumb / FAQ / article nodes.
 *
 * Deliberately absent: aggregateRating and review. We have no verified public
 * ratings to cite, and inventing them would be both false and a rich-result
 * policy violation.
 */
export function JsonLd({ data }: { data: Record<string, unknown> }) {
  const json = JSON.stringify(data).replace(/</g, '\\u003c');
  return (
    <script
      type="application/ld+json"
      dangerouslySetInnerHTML={{ __html: json }}
    />
  );
}

export function siteGraph(): Record<string, unknown> {
  const version = getLatestVersion();
  const apk = getLatestAPKUrl();
  const organizationId = `${SITE_URL}/#organization`;
  const websiteId = `${SITE_URL}/#website`;
  const appId = `${SITE_URL}/#software`;

  const authorNode = {
    '@type': 'Person',
    name: 'Prashant C',
    url: 'https://github.com/Mr-Dark-debug',
  };

  return {
    '@context': 'https://schema.org',
    '@graph': [
      {
        '@type': 'Organization',
        '@id': organizationId,
        name: SITE_NAME,
        url: SITE_URL,
        logo: absoluteUrl('/blorple-logo.png'),
        founder: authorNode,
        sameAs: [GITHUB_REPO, 'https://github.com/Mr-Dark-debug'],
        description:
          'The open-source project building Blorple, a local-first AI chat app for Android.',
      },
      {
        '@type': 'WebSite',
        '@id': websiteId,
        url: SITE_URL,
        name: SITE_NAME,
        alternateName: FORMER_NAME,
        description: SITE_TAGLINE,
        inLanguage: 'en',
        publisher: { '@id': organizationId },
      },
      {
        '@type': 'SoftwareApplication',
        '@id': appId,
        name: SITE_NAME,
        alternateName: FORMER_NAME,
        applicationCategory: 'ProductivityApplication',
        applicationSubCategory: 'Offline AI chat',
        operatingSystem: 'Android 7.0+',
        softwareVersion: version?.replace(/^v/, '') ?? APP_VERSION,
        description:
          'Offline AI chat for Android with GGUF models on-device through llama.cpp, legacy Cactus bundle support, optional Ollama and OpenAI-compatible endpoints, document RAG, tools, voice and an explicit network boundary.',
        url: SITE_URL,
        codeRepository: GITHUB_REPO,
        releaseNotes: absoluteUrl('/changelog'),
        downloadUrl: apk ?? absoluteUrl('/download'),
        installUrl: absoluteUrl('/download'),
        license: LICENSE_URL,
        isAccessibleForFree: true,
        offers: {
          '@type': 'Offer',
          price: '0',
          priceCurrency: 'USD',
        },
        featureList: [
          'On-device GGUF inference through llama.cpp',
          'Optional Ollama and OpenAI-compatible endpoints',
          'Document RAG with source passages',
          'Local tools and Android app connectors',
          'On-device Whisper transcription',
          'Strict Offline application-level network boundary',
          'Encrypted .pllm backups',
          'No account and no analytics SDKs',
        ],
        screenshot: [
          absoluteUrl('/pocketllm-website/screens/onboarding-globe-light.webp'),
          absoluteUrl('/pocketllm-website/screens/chat-shark-empty.webp'),
          absoluteUrl('/pocketllm-website/screens/model-setup-sheet.webp'),
          absoluteUrl('/pocketllm-website/screens/sidebar-glass.webp'),
          absoluteUrl('/pocketllm-website/screens/tools-permissions.webp'),
        ],
        image: absoluteUrl('/blorple-logo.png'),
        author: authorNode,
        publisher: { '@id': organizationId },
        sameAs: [GITHUB_REPO],
      },
    ],
  };
}

export function breadcrumbs(
  trail: { name: string; path: string }[]
): Record<string, unknown> {
  return {
    '@context': 'https://schema.org',
    '@type': 'BreadcrumbList',
    itemListElement: trail.map((item, index) => ({
      '@type': 'ListItem',
      position: index + 1,
      name: item.name,
      item: absoluteUrl(item.path),
    })),
  };
}

export function faqPage(
  items: { question: string; answer: string }[]
): Record<string, unknown> {
  return {
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: items.map((item) => ({
      '@type': 'Question',
      name: item.question,
      acceptedAnswer: {
        '@type': 'Answer',
        text: item.answer,
      },
    })),
  };
}

export function articleSchema(input: {
  title: string;
  description: string;
  path: string;
  datePublished: string;
  dateModified?: string;
  image?: string;
}): Record<string, unknown> {
  return {
    '@context': 'https://schema.org',
    '@type': 'BlogPosting',
    headline: input.title,
    description: input.description,
    url: absoluteUrl(input.path),
    mainEntityOfPage: absoluteUrl(input.path),
    datePublished: input.datePublished,
    dateModified: input.dateModified ?? input.datePublished,
    image: absoluteUrl(
      input.image ?? '/pocketllm-website/assets/hero-local-ai.webp'
    ),
    author: {
      '@type': 'Organization',
      name: SITE_NAME,
      url: SITE_URL,
    },
    publisher: {
      '@type': 'Organization',
      name: SITE_NAME,
      url: SITE_URL,
      logo: {
        '@type': 'ImageObject',
        url: absoluteUrl('/blorple-logo.png'),
      },
    },
    inLanguage: 'en',
    isPartOf: {
      '@type': 'WebSite',
      name: SITE_NAME,
      url: SITE_URL,
    },
  };
}

export function webPageSchema(input: {
  name: string;
  description: string;
  path: string;
  type?: 'WebPage' | 'AboutPage' | 'TechArticle';
}): Record<string, unknown> {
  return {
    '@context': 'https://schema.org',
    '@type': input.type ?? 'WebPage',
    name: input.name,
    description: input.description,
    url: absoluteUrl(input.path),
    inLanguage: 'en',
    isPartOf: {
      '@type': 'WebSite',
      name: SITE_NAME,
      url: SITE_URL,
    },
    publisher: {
      '@type': 'Organization',
      name: SITE_NAME,
      url: SITE_URL,
    },
  };
}
