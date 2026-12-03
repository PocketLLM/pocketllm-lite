/**
 * Beta tester sign-ups, stored in a Cloudflare D1 database through the
 * Cloudflare REST API. Runs on the server only: the browser posts to
 * /api/beta on this origin and never talks to Cloudflare itself.
 *
 * Table (created once in the D1 console):
 *   CREATE TABLE beta_signups (
 *     email TEXT PRIMARY KEY,
 *     created_at TEXT NOT NULL
 *   );
 */

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

/** Lower-cased, trimmed address, or null when it is not a plausible email. */
export function normalizeEmail(input: unknown): string | null {
  if (typeof input !== 'string') return null;
  const email = input.trim().toLowerCase();
  if (email.length > 254 || !EMAIL.test(email)) return null;
  return email;
}

export type D1Config = {
  accountId: string;
  databaseId: string;
  token: string;
};

export function d1ConfigFromEnv(env: Record<string, string | undefined> = process.env): D1Config | null {
  const accountId = env.CF_ACCOUNT_ID;
  const databaseId = env.CF_D1_DATABASE_ID;
  const token = env.CF_D1_TOKEN;
  if (!accountId || !databaseId || !token) return null;
  return { accountId, databaseId, token };
}

/** Saves the address once; signing up again with the same address is a no-op. */
export async function saveSignup(
  email: string,
  config: D1Config,
  fetchImpl: typeof fetch = fetch
): Promise<void> {
  const url = `https://api.cloudflare.com/client/v4/accounts/${config.accountId}/d1/database/${config.databaseId}/query`;
  const res = await fetchImpl(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${config.token}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      sql: 'INSERT OR IGNORE INTO beta_signups (email, created_at) VALUES (?, ?)',
      params: [email, new Date().toISOString()],
    }),
    signal: AbortSignal.timeout(10_000),
  });
  const body = (await res.json().catch(() => null)) as { success?: boolean } | null;
  if (!res.ok || !body?.success) {
    throw new Error(`D1 returned ${res.status}`);
  }
}
