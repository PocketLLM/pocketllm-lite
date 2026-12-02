import type { NextConfig } from "next";

const isDev = process.env.NODE_ENV === "development";

/**
 * Content Security Policy for the website. Everything (scripts, styles,
 * fonts, images, video) is served from this origin; the only outbound call is
 * the server-side Hugging Face search in /api/hf, which the browser never
 * makes itself. 'unsafe-inline' is needed for Next's inline bootstrap and the
 * theme script; 'unsafe-eval' only in development, as Next's docs require.
 */
const csp = [
  "default-src 'self'",
  `script-src 'self' 'unsafe-inline'${isDev ? " 'unsafe-eval'" : ""}`,
  "style-src 'self' 'unsafe-inline'",
  "img-src 'self' blob: data:",
  "media-src 'self'",
  "font-src 'self'",
  `connect-src 'self'${isDev ? " ws:" : ""}`,
  "object-src 'none'",
  "base-uri 'self'",
  "form-action 'self'",
  "frame-ancestors 'none'",
  "worker-src 'self' blob:",
  "manifest-src 'self'",
  ...(isDev ? [] : ["upgrade-insecure-requests"]),
].join("; ");

const securityHeaders = [
  { key: "Content-Security-Policy", value: csp },
  { key: "X-Content-Type-Options", value: "nosniff" },
  { key: "X-Frame-Options", value: "DENY" },
  { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
  {
    key: "Permissions-Policy",
    value:
      "camera=(), microphone=(), geolocation=(), payment=(), usb=(), interest-cohort=()",
  },
  { key: "Cross-Origin-Opener-Policy", value: "same-origin" },
  {
    key: "Strict-Transport-Security",
    value: "max-age=63072000; includeSubDomains; preload",
  },
];

const nextConfig: NextConfig = {
  output: "standalone",
  reactStrictMode: false,
  poweredByHeader: false,
  async headers() {
    return [{ source: "/(.*)", headers: securityHeaders }];
  },
  async redirects() {
    return [
      {
        // The app was renamed to Blorple on 2026-12-02; the old Vercel
        // domain keeps working and lands on the new one.
        source: "/:path*",
        has: [{ type: "host", value: "pocketllm-lite.vercel.app" }],
        destination: "https://www.blorple.app/:path*",
        permanent: true,
      },
      {
        source: "/compare/pocketllm-vs-:slug",
        destination: "/compare/blorple-vs-:slug",
        permanent: true,
      },
      {
        source: "/releases",
        destination: "/download",
        permanent: true,
      },
      {
        source: "/downloads",
        destination: "/download",
        permanent: true,
      },
      {
        source: "/compare/pocketllm-lite-vs-pocketpal-ai",
        destination: "/compare/blorple-vs-pocketpal-ai",
        permanent: true,
      },
      {
        source: "/compare/pocketllm-lite-vs-mlc-chat",
        destination: "/compare/blorple-vs-mlc-llm",
        permanent: true,
      },
      {
        source: "/compare/pocketllm-lite-vs-ollama-termux",
        destination: "/compare/blorple-vs-ollama",
        permanent: true,
      },
      {
        source: "/compare/pocketllm-lite-vs-pocket-llm",
        destination: "/compare/blorple-vs-pocket-llm",
        permanent: true,
      },
      {
        source: "/privacy-policy",
        destination: "/privacy",
        permanent: true,
      },
      {
        source: "/terms-of-service",
        destination: "/terms",
        permanent: true,
      },
      {
        source: "/tos",
        destination: "/terms",
        permanent: true,
      },
    ];
  },
};

export default nextConfig;
