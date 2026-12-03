'use client';

import { useState, type FormEvent } from 'react';

type State =
  | { kind: 'idle' }
  | { kind: 'sending' }
  | { kind: 'done' }
  | { kind: 'error'; message: string };

export function BetaForm() {
  const [state, setState] = useState<State>({ kind: 'idle' });

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const data = new FormData(event.currentTarget);
    setState({ kind: 'sending' });
    try {
      const res = await fetch('/api/beta', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          email: data.get('email'),
          website: data.get('website'),
        }),
      });
      const body = (await res.json().catch(() => ({}))) as { error?: string };
      if (res.ok) setState({ kind: 'done' });
      else setState({ kind: 'error', message: body.error ?? 'Something went wrong.' });
    } catch {
      setState({ kind: 'error', message: 'No connection. Try again.' });
    }
  }

  if (state.kind === 'done') {
    return (
      <p className="beta-done" role="status">
        You&apos;re on the list. Watch your inbox for the Google Play invite.
      </p>
    );
  }

  return (
    <form className="beta-form" onSubmit={submit} noValidate={false}>
      <label className="sr-only" htmlFor="beta-email">
        Google account email
      </label>
      <input
        id="beta-email"
        name="email"
        type="email"
        required
        autoComplete="email"
        placeholder="you@gmail.com"
        maxLength={254}
      />
      <input
        className="beta-trap"
        name="website"
        type="text"
        tabIndex={-1}
        autoComplete="off"
        aria-hidden="true"
      />
      <button className="btn-glow" type="submit" disabled={state.kind === 'sending'}>
        <span>{state.kind === 'sending' ? 'Joining…' : 'Join the beta'}</span>
      </button>
      {state.kind === 'error' ? (
        <p className="beta-error" role="alert">
          {state.message}
        </p>
      ) : null}
    </form>
  );
}
