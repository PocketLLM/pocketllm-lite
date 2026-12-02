'use client';

import { useState } from 'react';

export function CopyCommandBox({ command }: { command: string }) {
  const [copied, setCopied] = useState(false);

  const onCopy = async () => {
    try {
      await navigator.clipboard.writeText(command);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      // Clipboard fallback ignored if blocked.
    }
  };

  return (
    <div className="code-cmd-box">
      <code>{command}</code>
      <button type="button" className="code-copy-btn" onClick={onCopy}>
        {copied ? 'Copied' : 'Copy'}
      </button>
    </div>
  );
}
