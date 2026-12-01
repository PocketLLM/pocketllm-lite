/**
 * Third-party pages that link to PocketLLM Lite, shown in the site footer.
 *
 * Only pages that are live belong here. A listing still under review is
 * added in one line when it goes live; nothing is claimed ahead of time.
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
      alt: "PocketLLM Lite on Good AI Tools",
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
    href: "https://pocketllm-lite.hashnode.dev",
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
