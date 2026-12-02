'use client';

import { useEffect, useState } from 'react';
import { SITE_URL } from './config';

type TocItem = { id: string; label: string };

function slugifyHeading(text: string): string {
  return text
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

/**
 * Sticky left-rail table of contents matching the article layout.
 * Reads H2 headings inside `.article-body` and keeps stable anchor IDs.
 */
export function ArticleToc() {
  const [items, setItems] = useState<TocItem[]>([]);
  const [active, setActive] = useState('');

  useEffect(() => {
    const body = document.querySelector('.article-body');
    if (!body) return;
    const headings = Array.from(body.querySelectorAll('h2'));
    const seen = new Map<string, number>();
    const collected: TocItem[] = [];

    headings.forEach((heading) => {
      const label = heading.textContent?.trim() ?? '';
      if (!label) return;
      let id = heading.id || slugifyHeading(label) || 'section';
      const count = seen.get(id) ?? 0;
      seen.set(id, count + 1);
      if (count > 0 && !heading.id) {
        id = `${id}-${count + 1}`;
      }
      if (!heading.id) {
        heading.id = id;
      }
      collected.push({ id: heading.id, label });
    });

    setItems(collected);
    if (collected[0]) setActive(collected[0].id);

    const observer = new IntersectionObserver(
      (entries) => {
        const visible = entries
          .filter((entry) => entry.isIntersecting)
          .sort(
            (a, b) => a.boundingClientRect.top - b.boundingClientRect.top
          )[0];
        if (visible?.target.id) {
          setActive(visible.target.id);
        }
      },
      { rootMargin: '-18% 0px -65% 0px' }
    );

    headings.forEach((heading) => observer.observe(heading));
    return () => observer.disconnect();
  }, []);

  if (items.length === 0) {
    return <aside className="article-toc" aria-hidden="true" />;
  }

  return (
    <aside className="article-toc" aria-label="On this page">
      <p className="article-toc-title">On this page</p>
      <nav className="article-toc-list">
        {items.map((item) => {
          const isCurrent = active === item.id;
          return (
            <a
              key={item.id}
              href={`#${item.id}`}
              className={isCurrent ? 'is-active' : undefined}
              aria-current={isCurrent ? 'location' : undefined}
              onClick={(event) => {
                event.preventDefault();
                document
                  .getElementById(item.id)
                  ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
                history.replaceState(null, '', `#${item.id}`);
                setActive(item.id);
              }}
            >
              {item.label}
            </a>
          );
        })}
      </nav>
    </aside>
  );
}

/** Compact share bar with copy-link feedback and social links. */
export function ArticleShare({ title, path }: { title: string; path: string }) {
  const [copied, setCopied] = useState(false);
  const url = `${SITE_URL}${path}`;
  const encodedUrl = encodeURIComponent(url);
  const encodedTitle = encodeURIComponent(title);

  async function handleCopy() {
    try {
      await navigator.clipboard.writeText(url);
      setCopied(true);
      window.setTimeout(() => setCopied(false), 1800);
    } catch {
      setCopied(false);
    }
  }

  return (
    <div className="article-share">
      <span className="article-share-label">
        {copied ? 'Copied link' : 'Share this note'}
      </span>
      <div className="article-share-buttons">
        <button
          type="button"
          className="share-btn"
          onClick={handleCopy}
          aria-label="Copy link to article"
          title="Copy link"
        >
          {copied ? (
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <polyline points="20 6 9 17 4 12" />
            </svg>
          ) : (
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
              <path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71" />
              <path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71" />
            </svg>
          )}
        </button>
        <a
          className="share-btn"
          href={`https://x.com/intent/tweet?url=${encodedUrl}&text=${encodedTitle}`}
          target="_blank"
          rel="noopener noreferrer"
          aria-label="Share on X"
          title="Share on X"
        >
          <svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
            <path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z" />
          </svg>
        </a>
        <a
          className="share-btn"
          href={`https://www.linkedin.com/sharing/share-offsite/?url=${encodedUrl}`}
          target="_blank"
          rel="noopener noreferrer"
          aria-label="Share on LinkedIn"
          title="Share on LinkedIn"
        >
          <svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
            <path d="M19 3a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h14m-.5 15.5v-5.3a3.26 3.26 0 0 0-3.26-3.26c-.85 0-1.84.52-2.28 1.3v-1.11h-2.79v8.37h2.79v-4.93c0-.77.62-1.4 1.39-1.4a1.4 1.4 0 0 1 1.4 1.4v4.93h2.75M6.88 8.56a1.68 1.68 0 0 0 1.68-1.68c0-.93-.75-1.69-1.68-1.69a1.69 1.69 0 0 0-1.69 1.69c0 .93.76 1.68 1.69 1.68m1.39 9.94v-8.37H5.5v8.37h2.77z" />
          </svg>
        </a>
        <a
          className="share-btn"
          href={`mailto:?subject=${encodedTitle}&body=${encodedUrl}`}
          aria-label="Share by email"
          title="Share by email"
        >
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            <rect width="20" height="16" x="2" y="4" rx="2" />
            <path d="m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7" />
          </svg>
        </a>
      </div>
    </div>
  );
}
