'use client';

import { useMemo, useState } from 'react';
import { formatBytes } from '../marketing/releases-data';

export type BrowserAsset = {
  name: string;
  size: number;
  digest?: string;
  url: string;
};

export type BrowserRelease = {
  tag: string;
  name: string;
  date: string;
  prerelease: boolean;
  htmlUrl: string;
  bodyHtml: string;
  assets: BrowserAsset[];
};

function formatDate(input: string): string {
  const date = new Date(input);
  if (Number.isNaN(date.valueOf())) return 'Unknown date';
  return new Intl.DateTimeFormat('en', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    timeZone: 'UTC',
  }).format(date);
}

function assetKind(name: string): string {
  const lower = name.toLowerCase();
  if (lower.endsWith('.apk')) {
    if (lower.includes('arm64'))
      return 'ARM64 APK · modern phones · llama.cpp on-device';
    if (lower.includes('armeabi'))
      return 'ARMv7 APK · older 32-bit phones · server-only, no local model runtime';
    if (lower.includes('x86_64'))
      return 'x86_64 APK · emulators and x86 devices · llama.cpp on-device';
    return 'Universal Android APK';
  }
  if (lower.includes('sha256')) return 'SHA-256 checksums';
  return 'Release asset';
}

function AssetRow({ asset }: { asset: BrowserAsset }) {
  return (
    <div className="asset-row">
      <div>
        <span className="asset-name" title={asset.name}>
          {asset.name}
        </span>
        <span className="muted-note">
          {assetKind(asset.name)} · {formatBytes(asset.size)}
        </span>
        {asset.digest ? (
          <code className="asset-digest">{asset.digest}</code>
        ) : null}
      </div>
      <a
        className="btn-outline small"
        href={asset.url}
        rel="noopener noreferrer"
      >
        Download
      </a>
    </div>
  );
}

function ReleaseCard({ release }: { release: BrowserRelease }) {
  return (
    <article className="release-card">
      <header>
        <div>
          <span className={`badge${release.prerelease ? '' : ' stable'}`}>
            {release.prerelease ? 'Pre-release' : 'Stable'}
          </span>
          <h2>{release.tag}</h2>
          <p className="muted-note">
            {release.name} · {formatDate(release.date)}
          </p>
        </div>
        <a
          className="btn-outline"
          href={release.htmlUrl}
          target="_blank"
          rel="noopener noreferrer"
        >
          On GitHub ↗
        </a>
      </header>
      {/* bodyHtml is escaped and rendered by renderMarkdown on the server. */}
      <div
        className="release-notes"
        dangerouslySetInnerHTML={{ __html: release.bodyHtml }}
      />
      {release.assets.length ? (
        <div className="asset-list">
          {release.assets.map((asset) => (
            <AssetRow key={asset.name} asset={asset} />
          ))}
        </div>
      ) : (
        <p className="muted-note">No downloads are attached to this release.</p>
      )}
    </article>
  );
}

export function ReleaseBrowser({
  releases,
  variant = 'full',
}: {
  releases: BrowserRelease[];
  variant?: 'full' | 'timeline';
}) {
  const [search, setSearch] = useState('');
  const value = search.trim().toLowerCase();
  const filtered = useMemo(() => {
    if (!value) return releases;
    return releases.filter((release) =>
      `${release.tag} ${release.name} ${release.bodyHtml}`
        .toLowerCase()
        .includes(value)
    );
  }, [releases, value]);

  return (
    <>
      <div className="search-row">
        <label className="search-label" htmlFor="release-search">
          <span className="visually-hidden">
            {variant === 'timeline' ? 'Search the changelog' : 'Search releases'}
          </span>
          <input
            id="release-search"
            type="search"
            placeholder={
              variant === 'timeline'
                ? 'Search the history…'
                : 'Search a version…'
            }
            value={search}
            onChange={(event) => setSearch(event.target.value)}
            maxLength={60}
          />
        </label>
        <span className="muted-note">
          {filtered.length} of {releases.length}{' '}
          {releases.length === 1 ? 'release' : 'releases'}
        </span>
      </div>

      {filtered.length === 0 ? (
        <p className="load-state">No releases match “{search}”.</p>
      ) : variant === 'timeline' ? (
        <ol className="timeline">
          {filtered.map((release) => (
            <li key={release.tag}>
              <div className="timeline-meta">
                <a href={release.htmlUrl} target="_blank" rel="noopener noreferrer">
                  <strong>{release.tag}</strong>
                </a>
                <span>{formatDate(release.date)}</span>
              </div>
              <div
                className="release-notes"
                dangerouslySetInnerHTML={{ __html: release.bodyHtml }}
              />
            </li>
          ))}
        </ol>
      ) : (
        <div className="release-list">
          {filtered.map((release) => (
            <ReleaseCard key={release.tag} release={release} />
          ))}
        </div>
      )}
    </>
  );
}
