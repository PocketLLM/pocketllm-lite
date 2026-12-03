/**
 * POST /api/beta: adds an email to the beta tester list (Cloudflare D1).
 * Same-origin form posts only; a hidden `website` field catches simple bots.
 */
import { NextRequest, NextResponse } from 'next/server';
import {
  d1ConfigFromEnv,
  normalizeEmail,
  saveSignup,
} from '@/features/site/beta-signup';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';

// Best effort per instance: a few tries per address per 10 minutes.
const WINDOW_MS = 10 * 60_000;
const MAX_TRIES = 5;
const tries = new Map<string, { count: number; since: number }>();

function tooMany(ip: string): boolean {
  const now = Date.now();
  const entry = tries.get(ip);
  if (!entry || now - entry.since > WINDOW_MS) {
    if (tries.size > 5_000) tries.clear();
    tries.set(ip, { count: 1, since: now });
    return false;
  }
  entry.count += 1;
  return entry.count > MAX_TRIES;
}

export async function POST(req: NextRequest) {
  const origin = req.headers.get('origin');
  if (!origin || new URL(origin).host !== req.headers.get('host')) {
    return NextResponse.json({ error: 'Bad origin' }, { status: 403 });
  }

  const ip = req.headers.get('x-forwarded-for')?.split(',')[0]?.trim() || 'unknown';
  if (tooMany(ip)) {
    return NextResponse.json(
      { error: 'Too many tries. Wait a few minutes.' },
      { status: 429 }
    );
  }

  const body = (await req.json().catch(() => null)) as {
    email?: unknown;
    website?: unknown;
  } | null;
  // Bots fill every field; people never see this one.
  if (body?.website) return NextResponse.json({ ok: true });

  const email = normalizeEmail(body?.email);
  if (!email) {
    return NextResponse.json({ error: 'Enter a valid email.' }, { status: 400 });
  }

  const config = d1ConfigFromEnv();
  if (!config) {
    return NextResponse.json(
      { error: 'Sign-ups are closed right now.' },
      { status: 503 }
    );
  }

  try {
    await saveSignup(email, config);
    return NextResponse.json({ ok: true });
  } catch {
    return NextResponse.json(
      { error: 'Could not save. Try again later.' },
      { status: 502 }
    );
  }
}
