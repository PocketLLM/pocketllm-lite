'use client';

import { useEffect, useRef, useState } from 'react';
import { PRIVACY_HTML, TERMS_HTML } from '../marketing/legal-content';
import { latestApkRelease, universalAPK, type ReleaseInfo } from '../marketing/releases-data';
import { GITHUB_REPO, NAV_LINKS, PAGE_TITLES, hashToPage, type SitePage } from './data';
import {
  ChangelogPage,
  ComingSoonPage,
  DocsPage,
  FeaturesPage,
  HomePage,
  apkLabel,
  LegalPage,
  ReleasesPage,
  getReleases,
} from './pages';
import { SiteFooter } from './site-footer';

/** The in-page anchor a hash points at: "#screens", "#/#screens" or "#/docs?ollama". */
function anchorOf(hash: string): string | null {
  const match = hash.match(/[?#]([a-z][\w-]*)$/i);
  if (!match) return null;
  // A bare "#/features" has no anchor; "#features" is one.
  return hash.startsWith('#/') && !/[?#]/.test(hash.slice(2)) ? null : match[1];
}

/**
 * The PocketLLM Lite website: one client-side page with hash routes, so it
 * works on any static host. The web chat is not offered yet; its route shows
 * a "coming soon" page.
 */
export function Site() {
  const [page, setPage] = useState<SitePage>('home');
  const [menuOpen, setMenuOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const [latest, setLatest] = useState<ReleaseInfo | null>(null);
  const rootRef = useRef<HTMLDivElement>(null);
  const mainRef = useRef<HTMLElement>(null);

  // Routing: page from the hash, then scroll to the anchor (or the top).
  useEffect(() => {
    const apply = () => {
      const hash = window.location.hash;
      const next = hashToPage(hash);
      setPage(next);
      setMenuOpen(false);
      const anchor = anchorOf(hash);
      requestAnimationFrame(() =>
        requestAnimationFrame(() => {
          const target = anchor ? document.getElementById(anchor) : null;
          if (target) target.scrollIntoView({ block: 'start' });
          else window.scrollTo({ top: 0 });
        })
      );
    };
    apply();
    window.addEventListener('hashchange', apply);
    return () => window.removeEventListener('hashchange', apply);
  }, []);

  useEffect(() => {
    document.title = PAGE_TITLES[page];
  }, [page]);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 12);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    let cancelled = false;
    void getReleases().then((releases) => {
      if (!cancelled && releases.length) setLatest(latestApkRelease(releases) ?? releases[0]);
    });
    return () => {
      cancelled = true;
    };
  }, []);

  // Close the phone menu with Escape.
  useEffect(() => {
    if (!menuOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setMenuOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [menuOpen]);

  // Reveal on scroll.
  useEffect(() => {
    const root = rootRef.current;
    if (!root) return;
    const items = Array.from(root.querySelectorAll<HTMLElement>('.reveal:not(.is-visible)'));
    if (!items.length) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches || !('IntersectionObserver' in window)) {
      items.forEach((el) => el.classList.add('is-visible'));
      return;
    }
    const observer = new IntersectionObserver(
      (entries) =>
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            observer.unobserve(entry.target);
          }
        }),
      { threshold: 0.12, rootMargin: '0px 0px -40px' }
    );
    items.forEach((el) => observer.observe(el));
    return () => observer.disconnect();
  }, [page, latest]);

  const apk = latest ? universalAPK(latest) : null;
  const apkUrl = apk?.browser_download_url;
  const apkNote = apk ? apkLabel(apk) : undefined;
  const version = latest?.tag_name;

  const content = (() => {
    switch (page) {
      case 'features':
        return <FeaturesPage apkUrl={apkUrl} apkNote={apkNote} version={version} />;
      case 'docs':
        return <DocsPage />;
      case 'releases':
        return <ReleasesPage />;
      case 'changelog':
        return <ChangelogPage />;
      case 'privacy':
        return <LegalPage html={PRIVACY_HTML} />;
      case 'terms':
        return <LegalPage html={TERMS_HTML} />;
      case 'web-app':
        return <ComingSoonPage apkUrl={apkUrl} />;
      default:
        return <HomePage apkUrl={apkUrl} apkNote={apkNote} version={version} />;
    }
  })();

  const isCurrent = (href: string) => hashToPage(href) === page && page !== 'home';

  return (
    <div className="site" ref={rootRef}>
      <a
        className="skip-link"
        href="#main"
        onClick={(e) => {
          e.preventDefault();
          mainRef.current?.focus();
        }}
      >
        Skip to content
      </a>
      <header className={`site-header${scrolled ? ' is-scrolled' : ''}${menuOpen ? ' menu-open' : ''}`}>
        <div className="nav-bar">
          <a className="brand" href="#/" aria-label="PocketLLM Lite home">
            <img src="/logo.png" alt="" width={26} height={26} />
            <span>PocketLLM</span>
          </a>
          <nav className="nav-links" aria-label="Main">
            {NAV_LINKS.map((link) => (
              <a key={link.href} href={link.href} aria-current={isCurrent(link.href) ? 'page' : undefined}>
                {link.label}
                {link.soon ? <span className="soon-pill">Soon</span> : null}
              </a>
            ))}
          </nav>
          <a className="nav-cta" href={apkUrl ?? '#/releases'}>
            Download
          </a>
          <button
            type="button"
            className="menu-toggle"
            aria-expanded={menuOpen}
            aria-controls="mobile-menu"
            aria-label={menuOpen ? 'Close menu' : 'Open menu'}
            onClick={() => setMenuOpen((v) => !v)}
          >
            <span />
            <span />
          </button>
        </div>
        <div id="mobile-menu" className="mobile-menu" hidden={!menuOpen}>
          {NAV_LINKS.map((link) => (
            <a key={link.href} href={link.href}>
              {link.label}
              {link.soon ? <span className="soon-pill">Soon</span> : null}
            </a>
          ))}
          <a href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
            GitHub ↗
          </a>
          <a className="btn-glow full" href={apkUrl ?? '#/releases'}>
            <span>Download for Android</span>
          </a>
        </div>
      </header>
      <main id="main" ref={mainRef} tabIndex={-1}>
        {content}
      </main>
      <SiteFooter />
    </div>
  );
}
