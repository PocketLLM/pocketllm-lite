import snapshot from '../marketing/releases.snapshot.json';
import {
  latestApkRelease,
  tidyRelease,
  universalAPK,
  type ReleaseAsset,
  type ReleaseInfo,
} from '../marketing/releases-data';

/**
 * Server-side release reads. The build-time snapshot means pages are rendered
 * with real download links and checksums in the HTML, with no browser call to
 * GitHub's rate-limited API.
 */
export function getReleases(): ReleaseInfo[] {
  const releases = (snapshot as { releases?: ReleaseInfo[] }).releases;
  if (!Array.isArray(releases)) return [];
  return releases
    .filter((release) => !release.draft)
    .map(tidyRelease)
    .sort(
      (a, b) =>
        new Date(b.published_at).valueOf() - new Date(a.published_at).valueOf()
    );
}

export function getLatestApkRelease(): ReleaseInfo | null {
  return latestApkRelease(getReleases()) ?? null;
}

export function getLatestAPK(): ReleaseAsset | null {
  const release = getLatestApkRelease();
  return release ? universalAPK(release) : null;
}

export function getLatestAPKUrl(): string | undefined {
  return getLatestAPK()?.browser_download_url;
}

export function getLatestVersion(): string | undefined {
  return getLatestApkRelease()?.tag_name;
}

export function getSnapshotFetchedAt(): string | undefined {
  return (snapshot as { fetchedAt?: string }).fetchedAt;
}
