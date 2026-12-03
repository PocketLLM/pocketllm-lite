import { describe, expect, it, vi } from 'vitest';
import { d1ConfigFromEnv, normalizeEmail, saveSignup } from './beta-signup';

const config = { accountId: 'acct', databaseId: 'db', token: 'secret' };

describe('normalizeEmail', () => {
  it('trims and lower-cases', () => {
    expect(normalizeEmail('  Me@Example.COM ')).toBe('me@example.com');
  });

  it('rejects junk', () => {
    for (const bad of [undefined, 42, '', 'me', 'me@x', 'a b@c.de', `${'a'.repeat(250)}@x.com`]) {
      expect(normalizeEmail(bad)).toBeNull();
    }
  });
});

describe('d1ConfigFromEnv', () => {
  it('needs all three values', () => {
    expect(d1ConfigFromEnv({ CF_ACCOUNT_ID: 'a', CF_D1_DATABASE_ID: 'b' })).toBeNull();
    expect(
      d1ConfigFromEnv({ CF_ACCOUNT_ID: 'a', CF_D1_DATABASE_ID: 'b', CF_D1_TOKEN: 'c' })
    ).toEqual({ accountId: 'a', databaseId: 'b', token: 'c' });
  });
});

describe('saveSignup', () => {
  it('inserts with a bound parameter', async () => {
    const fetchImpl = vi.fn(async () => Response.json({ success: true }));
    await saveSignup('me@example.com', config, fetchImpl as unknown as typeof fetch);

    const [url, init] = fetchImpl.mock.calls[0] as unknown as [string, RequestInit];
    expect(url).toBe('https://api.cloudflare.com/client/v4/accounts/acct/d1/database/db/query');
    expect((init.headers as Record<string, string>).Authorization).toBe('Bearer secret');
    const body = JSON.parse(init.body as string);
    expect(body.sql).toContain('INSERT OR IGNORE INTO beta_signups');
    expect(body.params[0]).toBe('me@example.com');
  });

  it('throws when D1 reports a failure', async () => {
    const fetchImpl = vi.fn(async () => Response.json({ success: false }, { status: 400 }));
    await expect(
      saveSignup('me@example.com', config, fetchImpl as unknown as typeof fetch)
    ).rejects.toThrow('D1 returned 400');
  });
});
