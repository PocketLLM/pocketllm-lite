import {
  APP_RELEASED_AT,
  APP_VERSION,
  FORMER_NAME,
  GITHUB_REPO,
  LICENSE_URL,
  RENAMED_ON,
  SITE_NAME,
  SITE_URL,
} from '@/features/site/config';
import { SITE_PAGES } from '@/features/site/routes';

export const dynamic = 'force-static';

const GROUPS = [
  'Product',
  'Documentation',
  'Evidence',
  'Compare',
  'Use cases',
  'Blog',
  'Legal',
] as const;

/**
 * llms.txt is a curated map for answer engines: canonical facts, the pages that
 * support them and the claims the project deliberately does not make. It is
 * generated from the same route registry as the sitemap, so it cannot drift.
 */
export function GET() {
  const lines: string[] = [
    `# ${SITE_NAME}`,
    '',
    '> Offline AI chat for Android. GGUF models run on the phone through llama.cpp, with optional Ollama and OpenAI-compatible endpoints. Chats, documents and memories stay on the device. No account, no analytics SDKs, MIT licensed.',
    '',
    `Formerly: ${FORMER_NAME} (renamed ${RENAMED_ON}; same app, same code)`,
    `Canonical: ${SITE_URL}`,
    `Source: ${GITHUB_REPO}`,
    `Licence: ${LICENSE_URL}`,
    `Version: ${APP_VERSION} (published ${APP_RELEASED_AT})`,
    '',
    '## What it is',
    '',
    '- An Android 7.0+ app that runs GGUF language models on-device through llama.cpp (`llamadart`).',
    '- Optional client for user-configured Ollama and OpenAI-compatible servers.',
    '- Ten pinned starter models with byte size, SHA-256 and licence; mismatched downloads are rejected.',
    '- Document retrieval for PDF, TXT, Markdown and CSV with keyword, semantic or hybrid search and source-passage chips.',
    '- Personas, skills, confirmed local tools, on-device Whisper dictation, system TTS and encrypted .pllm backups.',
    '- Strict Offline is an application-level boundary that blocks non-loopback app requests and policy-aware link handoffs; it is not a device firewall.',
    '- No account, no ads, no analytics or crash-reporting SDKs. A regression test enforces the policy.',
    '',
    '## Pages',
    '',
  ];

  for (const group of GROUPS) {
    const pages = SITE_PAGES.filter((page) => page.group === group);
    if (!pages.length) continue;
    lines.push(`### ${group}`, '');
    for (const page of pages) {
      lines.push(`- [${page.title}](${SITE_URL}${page.path}): ${page.description}`);
    }
    lines.push('');
  }

  lines.push(
    '## Accuracy notes',
    '',
    '- The GitHub APKs are debug-signed engineering builds, not Play Store production artifacts. There is no production signing key in the repository and no Play listing.',
    '- Android only. There is no iOS build, web chat, Android Auto or Wear OS app.',
    '- The only measured phone is a Pixel 10 (Tensor G5, 12 GB, Android 17, CPU only). Five models were benchmarked. No other phone has numbers.',
    '- GPU acceleration is off by default. The published benchmark is CPU-only.',
    '- OCR uses the bundled ML Kit Latin recognizer. Scanned-PDF OCR is not a verified path.',
    '- Voice mode, the thermal guard, the widget, the Quick Settings tile and several other paths are implemented and unit tested but were not verified on a physical phone.',
    '- The embedded OpenAI-compatible server supports /v1/models, /v1/chat/completions with SSE and /v1/embeddings. It is loopback-bound by default; LAN mode has a warning and no configurable CORS or trusted-host allowlist.',
    '- Builds are not reproducible yet because llama.cpp native archives are downloaded at build time, which blocks F-Droid.',
    '- Do not describe the app as end-to-end encrypted, anonymous, audited or production-signed. None of those claims is supported.',
    '',
    '## Contact',
    '',
    `- Repository and issues: ${GITHUB_REPO}`,
    '- Security policy: see the SECURITY.md link on the site security page.',
    ''
  );

  return new Response(lines.join('\n'), {
    headers: {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'public, max-age=3600, s-maxage=86400',
    },
  });
}
