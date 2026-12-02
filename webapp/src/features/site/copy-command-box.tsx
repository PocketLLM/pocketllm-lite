'use client';

import { useRef, useState } from 'react';

/**
 * A terminal card for a shell command. Each `&&` step gets its own line on
 * screen; the copy button copies the original one-line command.
 */
export function CopyCommandBox({
  command,
  title,
}: {
  command: string;
  title: string;
}) {
  const [copied, setCopied] = useState(false);
  const codeRef = useRef<HTMLElement>(null);
  const lines = command.split(' && ');

  const onCopy = async () => {
    try {
      await navigator.clipboard.writeText(command);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      // Clipboard blocked: select the text so it can be copied by hand.
      if (codeRef.current) {
        window.getSelection()?.selectAllChildren(codeRef.current);
      }
    }
  };

  return (
    <div className="term">
      <div className="term-bar">
        <span className="term-dots" aria-hidden="true">
          <i />
          <i />
          <i />
        </span>
        <span className="term-title">{title}</span>
        <button type="button" className="term-copy" onClick={onCopy}>
          <svg viewBox="0 0 24 24" width="15" height="15" aria-hidden="true">
            {copied ? (
              <path d="M5 12.5l4.5 4.5L19 7.5" />
            ) : (
              <>
                <rect x="9" y="9" width="11" height="11" rx="2.5" />
                <path d="M15 5.5A2 2 0 0 0 13 4H6a2 2 0 0 0-2 2v7a2 2 0 0 0 1.5 1.9" />
              </>
            )}
          </svg>
          <span aria-live="polite">{copied ? 'Copied' : 'Copy'}</span>
        </button>
      </div>
      <pre className="term-body">
        <code ref={codeRef}>
          {lines.map((line, index) => (
            <span
              className={index ? 'term-line term-cont' : 'term-line'}
              key={line}
            >
              {index ? '&& ' : ''}
              {line}
              {index < lines.length - 1 ? ' \\' : ''}
              {'\n'}
            </span>
          ))}
        </code>
      </pre>
    </div>
  );
}
