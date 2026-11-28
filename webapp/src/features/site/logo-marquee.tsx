import type { CSSProperties } from 'react';
import { BRAND_LOGOS, type BrandLogo } from './logos';

function Mark({ logo }: { logo: BrandLogo }) {
  return (
    <span className="marquee-item" style={{ '--brand': `#${logo.hex}` } as CSSProperties}>
      <svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" focusable="false">
        <path d={logo.path} fill="currentColor" />
      </svg>
      <span>{logo.name}</span>
    </span>
  );
}

/**
 * A slow, looping row of the free and open model families the app runs. The
 * list is rendered twice so the loop is seamless; the copy is hidden from
 * assistive tech, and a real list carries the names. Pauses on hover and
 * focus, fades at both edges, and under reduced motion becomes a static,
 * wrapped row.
 */
export function LogoMarquee() {
  return (
    <div className="logo-marquee" role="group" aria-label="Free and open models PocketLLM Lite runs">
      <p className="marquee-label">Run free, open-weight models from</p>
      <div className="marquee-viewport">
        <div className="marquee-track">
          <ul className="marquee-set">
            {BRAND_LOGOS.map((logo) => (
              <li key={logo.name}>
                <Mark logo={logo} />
              </li>
            ))}
          </ul>
          <ul className="marquee-set" aria-hidden="true">
            {BRAND_LOGOS.map((logo) => (
              <li key={logo.name}>
                <Mark logo={logo} />
              </li>
            ))}
          </ul>
        </div>
      </div>
    </div>
  );
}
