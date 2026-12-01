import { existsSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import { LISTINGS } from "./directories";

describe("footer listings", () => {
  it("has unique ids and unique https URLs", () => {
    expect(new Set(LISTINGS.map((l) => l.id)).size).toBe(LISTINGS.length);
    expect(new Set(LISTINGS.map((l) => l.href)).size).toBe(LISTINGS.length);
    for (const l of LISTINGS) expect(l.href).toMatch(/^https:\/\//);
  });

  it("self-hosts every badge image", () => {
    for (const l of LISTINGS) {
      if (!l.badge) continue;
      expect(l.badge.src.startsWith("/")).toBe(true);
      expect(existsSync(join(process.cwd(), "public", l.badge.src))).toBe(true);
    }
  });

  it("does not link to listings that are still pending", () => {
    const hosts = LISTINGS.map((l) => new URL(l.href).hostname);
    for (const pending of ["twelve.tools", "turbo0.com", "peerlist.io"]) {
      expect(hosts.some((h) => h.endsWith(pending))).toBe(false);
    }
  });
});
