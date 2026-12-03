'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useEffect, useRef, useState } from 'react';
import {
  DOWNLOAD_PATH,
  GITHUB_REPO,
  NAV_LINKS,
} from './config';

function isActive(pathname: string, href: string): boolean {
  if (href === '/') return pathname === '/';
  return pathname === href || pathname.startsWith(`${href}/`);
}

export function SiteHeader() {
  const pathname = usePathname();
  const [menuOpen, setMenuOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const menuButton = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    setMenuOpen(false);
  }, [pathname]);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 12);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    if (!menuOpen) return;
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') {
        setMenuOpen(false);
        menuButton.current?.focus();
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [menuOpen]);

  return (
    <header
      className={`site-header${scrolled ? ' is-scrolled' : ''}${
        menuOpen ? ' menu-open' : ''
      }`}
    >
      {pathname === '/beta' ? (
        <p className="beta-bar">Blorple is in beta on Google Play</p>
      ) : (
        <Link className="beta-bar" href="/beta">
          Blorple is in beta on Google Play. <b>Join the testers →</b>
        </Link>
      )}
      <div className="nav-bar">
        <Link className="brand" href="/" aria-label="Blorple home">
          <img src="/blorple-logo.png" alt="" width={26} height={26} />
          <span>Blorple</span>
        </Link>
        <nav className="nav-links" aria-label="Main">
          {NAV_LINKS.map((link) => (
            <Link
              key={link.href}
              href={link.href}
              aria-current={isActive(pathname, link.href) ? 'page' : undefined}
            >
              {link.label}
            </Link>
          ))}
        </nav>
        <Link className="nav-cta" href={DOWNLOAD_PATH}>
          Download
        </Link>
        <button
          ref={menuButton}
          type="button"
          className="menu-toggle"
          aria-expanded={menuOpen}
          aria-controls="mobile-menu"
          aria-label={menuOpen ? 'Close menu' : 'Open menu'}
          onClick={() => setMenuOpen((value) => !value)}
        >
          <span />
          <span />
        </button>
      </div>
      <nav
        id="mobile-menu"
        className="mobile-menu"
        aria-label="Mobile"
        hidden={!menuOpen}
      >
        {NAV_LINKS.map((link) => (
          <Link
            key={link.href}
            href={link.href}
            aria-current={isActive(pathname, link.href) ? 'page' : undefined}
          >
            {link.label}
          </Link>
        ))}
        <Link href="/faq">FAQ</Link>
        <Link href="/benchmarks">Benchmarks</Link>
        <Link href="/changelog">Changelog</Link>
        <a href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
          GitHub ↗
        </a>
        <Link className="btn-glow full" href={DOWNLOAD_PATH}>
          <span>Download for Android</span>
        </Link>
      </nav>
    </header>
  );
}
