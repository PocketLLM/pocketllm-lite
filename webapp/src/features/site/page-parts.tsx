import Link from 'next/link';
import type { ReactNode } from 'react';
import { GITHUB_REPO, DOWNLOAD_PATH } from './config';
import { JsonLd, breadcrumbs } from './structured-data';

/* ------------------------------------------------------------------ */
/* Heroes and breadcrumbs                                              */
/* ------------------------------------------------------------------ */

export function PageHero({
  kicker,
  muted,
  title,
  lede,
  trail,
  children,
}: {
  kicker: string;
  muted?: string;
  title: string;
  lede: string;
  /** Breadcrumb trail below the home page, e.g. [{ name: 'Compare', path: '/compare' }]. */
  trail?: { name: string; path: string }[];
  children?: ReactNode;
}) {
  const fullTrail = [{ name: 'Home', path: '/' }, ...(trail ?? [])];
  return (
    <section className="page-hero">
      <div className="shell narrow center">
        {trail?.length ? (
          <>
            <BreadcrumbNav trail={fullTrail} />
            <JsonLd data={breadcrumbs(fullTrail)} />
          </>
        ) : null}
        <p className="eyebrow">{kicker}</p>
        <h1 className="display">
          {muted ? <span className="display-muted">{muted}</span> : null}
          {title}
        </h1>
        <p className="lede">{lede}</p>
        {children}
      </div>
    </section>
  );
}

export function BreadcrumbNav({
  trail,
}: {
  trail: { name: string; path: string }[];
}) {
  return (
    <nav className="breadcrumbs" aria-label="Breadcrumb">
      <ol>
        {trail.map((item, index) => {
          const last = index === trail.length - 1;
          return (
            <li key={item.path}>
              {last ? (
                <span aria-current="page">{item.name}</span>
              ) : (
                <Link href={item.path}>{item.name}</Link>
              )}
              {!last ? <span aria-hidden="true">/</span> : null}
            </li>
          );
        })}
      </ol>
    </nav>
  );
}

/* ------------------------------------------------------------------ */
/* Shared page furniture                                               */
/* ------------------------------------------------------------------ */

export function SectionHead({
  eyebrow,
  title,
  body,
  action,
}: {
  eyebrow?: string;
  title: ReactNode;
  body?: string;
  action?: { label: string; href: string };
}) {
  return (
    <div className="split-head">
      <div>
        {eyebrow ? <p className="eyebrow">{eyebrow}</p> : null}
        <h2 className="display-sm">{title}</h2>
        {body ? <p className="section-body">{body}</p> : null}
      </div>
      {action ? (
        <Link className="text-link" href={action.href}>
          {action.label} →
        </Link>
      ) : null}
    </div>
  );
}

export function Phone({
  src,
  alt,
  eager,
}: {
  src: string;
  alt: string;
  eager?: boolean;
}) {
  return (
    <div className="phone">
      <img
        src={`/pocketllm-website/screens/${src}.webp`}
        alt={alt}
        width={540}
        height={1142}
        loading={eager ? 'eager' : 'lazy'}
        decoding="async"
      />
    </div>
  );
}

export function DownloadButton({
  label = 'Download for Android',
  href = DOWNLOAD_PATH,
}: {
  label?: string;
  href?: string;
}) {
  return (
    <Link className="btn-glow" href={href}>
      <span>{label}</span>
    </Link>
  );
}

/** Under every download button: the install page explains ABIs and signing. */
export function DownloadNote({ version }: { version?: string }) {
  return (
    <p className="download-note">
      {version ? <span className="dot" aria-hidden="true" /> : null}
      {version ? <span>Latest {version}</span> : null}
      {version ? <span aria-hidden="true">·</span> : null}
      <span>Android 7.0+</span>
      <span aria-hidden="true">·</span>
      <Link href="/download">Install guide &amp; all builds</Link>
    </p>
  );
}

export function CtaBand({
  title = 'Free and open source.',
  body = 'Install the APK, pick a small model, and start a chat that never needs the internet.',
  version,
}: {
  title?: string;
  body?: string;
  version?: string;
}) {
  return (
    <section className="section cta-band" aria-labelledby="cta-title">
      <div className="shell narrow center">
        <h2 className="display-sm" id="cta-title">
          <span className="display-muted">Ready when you are.</span> {title}
        </h2>
        <p className="lede">{body}</p>
        <div className="hero-actions center-row">
          <DownloadButton />
          <a
            className="btn-ghost"
            href={GITHUB_REPO}
            target="_blank"
            rel="noopener noreferrer"
          >
            Star on GitHub ↗
          </a>
        </div>
        <DownloadNote version={version} />
      </div>
    </section>
  );
}

/* ------------------------------------------------------------------ */
/* Long-form content                                                   */
/* ------------------------------------------------------------------ */

export function Prose({
  children,
  className = '',
}: {
  children: ReactNode;
  className?: string;
}) {
  return <div className={`prose ${className}`.trim()}>{children}</div>;
}

export function Callout({
  title,
  children,
  tone = 'neutral',
}: {
  title: string;
  children: ReactNode;
  tone?: 'neutral' | 'warn' | 'good';
}) {
  return (
    <aside className={`callout ${tone}`}>
      <strong>{title}</strong>
      <div>{children}</div>
    </aside>
  );
}

export function FaqList({
  items,
}: {
  items: { question: string; answer: ReactNode }[];
}) {
  return (
    <div className="faq-list">
      {items.map((item, index) => (
        <details className="faq-item" key={item.question} open={index < 2}>
          <summary>
            <span>{item.question}</span>
            <span className="faq-icon" aria-hidden="true" />
          </summary>
          <div className="faq-answer">{item.answer}</div>
        </details>
      ))}
    </div>
  );
}

export function RelatedGrid({
  items,
}: {
  items: { title: string; body: string; href: string; label?: string }[];
}) {
  return (
    <div className="explore-grid">
      {items.map((item) => {
        const external = item.href.startsWith('http');
        const content = (
          <>
            <span className="cell-no">{item.label ?? 'Read'}</span>
            <h3>{item.title}</h3>
            <p>{item.body}</p>
            <span className="explore-arrow" aria-hidden="true">
              →
            </span>
          </>
        );
        return external ? (
          <a
            className="explore-card"
            key={item.href}
            href={item.href}
            target="_blank"
            rel="noopener noreferrer"
          >
            {content}
          </a>
        ) : (
          <Link className="explore-card" key={item.href} href={item.href}>
            {content}
          </Link>
        );
      })}
    </div>
  );
}

/** Sources are shown, not hidden: readers can check every competitor claim. */
export function Sources({
  items,
}: {
  items: { label: string; href: string }[];
}) {
  return (
    <section className="sources" aria-labelledby="sources-title">
      <h2 id="sources-title">Sources</h2>
      <ul>
        {items.map((item) => (
          <li key={item.href}>
            <a href={item.href} target="_blank" rel="noopener noreferrer">
              {item.label} ↗
            </a>
          </li>
        ))}
      </ul>
    </section>
  );
}

export function KeyValueTable({
  rows,
  headers,
}: {
  headers: [string, string];
  rows: { label: string; value: ReactNode }[];
}) {
  return (
    <div className="table-wrap">
      <table className="data-table">
        <thead>
          <tr>
            <th scope="col">{headers[0]}</th>
            <th scope="col">{headers[1]}</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={row.label}>
              <th scope="row">{row.label}</th>
              <td>{row.value}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
