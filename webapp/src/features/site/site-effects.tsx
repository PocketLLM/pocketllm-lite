'use client';

import { usePathname } from 'next/navigation';
import { useEffect, useRef } from 'react';

const LEGACY_PAGES: Record<string, string> = {
  features: '/features',
  docs: '/docs',
  releases: '/download',
  downloads: '/download',
  changelog: '/changelog',
  privacy: '/privacy',
  terms: '/terms',
  app: '/',
};

/**
 * Old links used hash routes (#/features, #/privacy, #/docs?ollama). Fragments
 * never reach the server, so a client-side hop is the only way to consolidate
 * them onto the real pages instead of rendering the home page.
 */
function useLegacyHashRedirect() {
  useEffect(() => {
    const raw = window.location.hash;
    if (!raw.startsWith('#/')) return;

    // "#/#screens" is the old home-with-anchor form.
    if (raw.startsWith('#/#')) {
      window.location.replace(`/#${raw.slice(2)}`);
      return;
    }

    const pathPart = raw.slice(2);
    const [beforeQuery, query] = pathPart.split('?');
    const [page, fragment] = beforeQuery.split('#');
    const target = LEGACY_PAGES[page];
    if (!target) return;

    const anchor = query || fragment;
    window.location.replace(anchor ? `${target}#${anchor}` : target);
  }, []);
}

/** Reveals .reveal elements as they enter the viewport, once per page. */
export function SiteEffects() {
  const pathname = usePathname();
  const previousPath = useRef(pathname);

  useLegacyHashRedirect();

  useEffect(() => {
    const root = document.querySelector('.site');
    if (!root) return;
    const items = Array.from(
      root.querySelectorAll<HTMLElement>('.reveal:not(.is-visible)')
    );
    if (!items.length) return;

    if (
      window.matchMedia('(prefers-reduced-motion: reduce)').matches ||
      !('IntersectionObserver' in window)
    ) {
      items.forEach((element) => element.classList.add('is-visible'));
      return;
    }

    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12, rootMargin: '0px 0px -40px' }
    );
    items.forEach((element) => observer.observe(element));
    return () => observer.disconnect();
  }, [pathname]);

  useEffect(() => {
    const changed = previousPath.current !== pathname;
    previousPath.current = pathname;
    if (!changed) return;

    if (window.location.hash) {
      const id = window.location.hash.slice(1);
      requestAnimationFrame(() => {
        document.getElementById(id)?.scrollIntoView({ block: 'start' });
      });
      return;
    }

    // A new page starts at the top; back/forward keeps its restored position.
    requestAnimationFrame(() => window.scrollTo({ top: 0 }));
  }, [pathname]);

  return null;
}
