/**
 * Third-party pages that link to Blorple (listed as PocketLLM Lite before the
 * 2026-12-02 rename), shown in the site footer.
 *
 * Entries marked `pending` are submitted but not yet confirmed live. They are
 * shown on the owner's instruction; delete the entry if it never goes live.
 * Badge images are self-hosted in /public/badges so the site makes no
 * third-party requests.
 */
export type ListingGroup = "directory" | "writeup";

export interface Listing {
  /** Stable id, used as React key and in tests. */
  id: string;
  label: string;
  href: string;
  group: ListingGroup;
  /** Submitted but not yet confirmed live. */
  pending?: boolean;
  /** Self-hosted badge image; plain text link when absent. */
  badge?: { src: string; width: number; height: number; alt: string };
}

export const LISTINGS: readonly Listing[] = [
  {
    id: "goodaitools",
    label: "Good AI Tools",
    href: "https://goodaitools.com/ai/pocketllm-lite-vercel",
    group: "directory",
    badge: {
      src: "/badges/goodaitools.png",
      width: 207,
      height: 54,
      alt: "Blorple on Good AI Tools",
    },
  },
  {
    id: "altstack",
    label: "AltStack",
    href: "https://altstack.space/ai/tools/pocketllm-lite",
    group: "directory",
  },
  {
    id: "libhunt",
    label: "LibHunt",
    href: "https://www.libhunt.com/r/pocketllm-lite",
    group: "directory",
  },
  {
    id: "promptquorum",
    label: "PromptQuorum review",
    href: "https://www.promptquorum.com/power-local-llm/pocketllm-lite-review",
    group: "directory",
  },
  {
    id: "dang",
    label: "Dang.ai",
    href: "https://dang.ai",
    group: "directory",
  },
  {
    id: "fazier",
    label: "Fazier",
    href: "https://fazier.com",
    group: "directory",
  },
  {
    id: "alternativeto",
    label: "AlternativeTo",
    href: "https://alternativeto.net",
    group: "directory",
    pending: true,
  },
  {
    id: "openfuture",
    label: "OpenFuture.AI",
    href: "https://openfuture.ai",
    group: "directory",
    pending: true,
  },
  {
    id: "aivalley",
    label: "AI Valley",
    href: "https://aivalley.ai",
    group: "directory",
    pending: true,
  },
  {
    id: "verifiedtools",
    label: "VerifiedTools",
    href: "https://www.verifiedtools.info",
    group: "directory",
    pending: true,
  },
  {
    id: "turbo0",
    label: "Turbo0",
    href: "https://turbo0.com/item/blorple",
    group: "directory",
    pending: true,
    badge: {
      src: "/badges/turbo0.svg",
      width: 163,
      height: 54,
      alt: "Blorple listed on Turbo0",
    },
  },
  {
    id: "twelve",
    label: "Twelve Tools",
    href: "https://twelve.tools",
    group: "directory",
    pending: true,
  },
  {
    id: "producthunt",
    label: "Product Hunt",
    href: "https://www.producthunt.com",
    group: "directory",
    pending: true,
  },
  {
    id: "peerlist",
    label: "Peerlist",
    href: "https://peerlist.io/pocketllmprasha",
    group: "directory",
    pending: true,
  },
  {
    id: "hn-rename",
    label: "Hacker News: now Blorple",
    href: "https://news.ycombinator.com/item?id=50723486",
    group: "writeup",
  },
  {
    id: "dev-rename",
    label: "DEV: now Blorple",
    href: "https://dev.to/prashant_choudhary_98e226/pocketllm-lite-is-now-blorple-4obp",
    group: "writeup",
  },
  {
    id: "hn",
    label: "Hacker News",
    href: "https://news.ycombinator.com/item?id=50708151",
    group: "writeup",
  },
  {
    id: "dev-ollama",
    label: "DEV: Ollama on Android",
    href: "https://dev.to/prashant_choudhary_98e226/ollama-on-android-without-a-desktop-termux-pocketllm-lite-347n",
    group: "writeup",
  },
  {
    id: "dev-airplane",
    label: "DEV: Airplane-mode AI",
    href: "https://dev.to/prashant_choudhary_98e226/airplane-mode-ai-on-android-what-actually-works-offline-ml",
    group: "writeup",
  },
  {
    id: "hashnode",
    label: "Hashnode",
    href: "https://blorple.hashnode.dev",
    group: "writeup",
  },
  {
    id: "medium-analytics",
    label: "Medium: No analytics",
    href: "https://medium.com/@Newguys/why-this-app-has-no-analytics-pocketllm-lite-2648b76d9989",
    group: "writeup",
  },
  {
    id: "medium-offline",
    label: "Medium: Strict Offline",
    href: "https://medium.com/@Newguys/strict-offline-is-not-airplane-mode-pocketllm-lite-cd0b68d13e6d",
    group: "writeup",
  },
];

export const DIRECTORY_LISTINGS = LISTINGS.filter((l) => l.group === "directory");
export const WRITEUP_LISTINGS = LISTINGS.filter((l) => l.group === "writeup");
