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
});
