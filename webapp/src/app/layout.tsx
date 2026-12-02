import type { Metadata, Viewport } from "next";
import "./globals.css";
import "../features/site/site.css";
import {
  Caveat,
  Inter,
  Instrument_Serif,
  JetBrains_Mono,
  Manrope,
  Outfit,
} from "next/font/google";
import { ThemeProvider } from "next-themes";
import { Analytics } from "@vercel/analytics/next";
import { SpeedInsights } from "@vercel/speed-insights/next";
import { Toaster } from "@/components/ui/toaster";
import { SiteHeader } from "@/features/site/chrome";
import { SiteFooter } from "@/features/site/site-footer";
import { SiteEffects } from "@/features/site/site-effects";
import { JsonLd, siteGraph } from "@/features/site/structured-data";
import { SITE_NAME, SITE_URL, SITE_TAGLINE } from "@/features/site/config";

/**
 * Fonts are downloaded at build time and served from this origin, so visitors
 * never contact Google Fonts. The CSS variables are consumed in globals.css.
 */
const inter = Inter({
  subsets: ["latin"],
  display: "swap",
  variable: "--ff-inter",
});
const outfit = Outfit({
  subsets: ["latin"],
  display: "swap",
  variable: "--ff-outfit",
});
const jetbrainsMono = JetBrains_Mono({
  subsets: ["latin"],
  display: "swap",
  variable: "--ff-jetbrains-mono",
});
const manrope = Manrope({
  subsets: ["latin"],
  display: "swap",
  variable: "--ff-manrope",
});
const instrumentSerif = Instrument_Serif({
  subsets: ["latin"],
  weight: "400",
  style: ["normal", "italic"],
  display: "swap",
  variable: "--ff-instrument-serif",
});
const caveat = Caveat({
  subsets: ["latin"],
  display: "swap",
  variable: "--ff-caveat",
});

const fontVariables = [
  inter,
  outfit,
  jetbrainsMono,
  manrope,
  instrumentSerif,
  caveat,
]
  .map((font) => font.variable)
  .join(" ");

/**
 * Root layout for Blorple.
 *
 * The marketing site is server rendered: every page has its own route,
 * metadata and canonical URL, and the interactive pieces (the header menu,
 * hero canvas, release search, docs scroll spy) are small client islands.
 *
 * `JsonLd` in the body describes the app, the project and the website once.
 * Pages add their own breadcrumb, FAQ or article nodes.
 */
export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: `${SITE_NAME} — Private, offline AI chat for Android`,
    template: `%s · ${SITE_NAME}`,
  },
  description:
    "Blorple is a free, open-source offline AI workspace for Android. Run GGUF (llama.cpp) and LiteRT-LM models on-device, chat with local PDFs, translate 59 languages offline, generate images, run 20+ tools and MCP servers, or connect Ollama — with no account and no analytics of its own.",
  keywords: [
    "Blorple",
    "offline AI Android",
    "local LLM Android",
    "private AI app Android",
    "PocketPal alternative",
    "GGUF Android",
    "LiteRT-LM Android",
    "llama.cpp Android",
    "Ollama Android client",
    "local RAG PDF Android",
    "offline AI translator Android",
    "local OpenAI API server Android",
    "open source private AI app",
    "MCP Android AI",
  ],
  authors: [{ name: "Blorple contributors" }],
  creator: "Blorple contributors",
  manifest: "/manifest.json",
  verification: {
    other: { "msvalidate.01": "AA04226B656D3072326DEAA267A13148" },
  },
  icons: {
    icon: [
      { url: "/favicon.ico", sizes: "48x48" },
      { url: "/blorple-32.png", type: "image/png", sizes: "32x32" },
      { url: "/blorple-192.png", type: "image/png", sizes: "192x192" },
    ],
    apple: "/apple-touch-icon.png",
  },
  formatDetection: { telephone: false, email: false, address: false },
  openGraph: {
    title: `${SITE_NAME} — Private, offline AI chat for Android`,
    description: SITE_TAGLINE,
    type: "website",
    url: SITE_URL,
    siteName: SITE_NAME,
    locale: "en_US",
    images: [
      {
        url: "/blorple-og.png",
        width: 1200,
        height: 630,
        alt: "blorple — Private AI that lives on your phone.",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title: `${SITE_NAME} — Private, offline AI chat for Android`,
    description: SITE_TAGLINE,
    images: ["/blorple-og.png"],
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#FAFAFA" },
    { media: "(prefers-color-scheme: dark)", color: "#FAFAFA" },
  ],
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" suppressHydrationWarning className={fontVariables}>
      <body className="antialiased bg-background text-foreground min-h-screen">
        <ThemeProvider
          attribute="class"
          defaultTheme="system"
          enableSystem
          disableTransitionOnChange
        >
          <div className="site">
            <a className="skip-link" href="#main">
              Skip to content
            </a>
            <SiteHeader />
            <main id="main" tabIndex={-1}>
              {children}
            </main>
            <SiteFooter />
          </div>
          <SiteEffects />
          <Toaster />
        </ThemeProvider>
        <JsonLd data={siteGraph()} />
        {/* Vercel Web Analytics + Speed Insights. In production both scripts and
            their beacons are served from this origin (/_vercel/...), so the
            CSP and the "no third-party request" test still hold. */}
        <Analytics />
        <SpeedInsights />
      </body>
    </html>
  );
}
