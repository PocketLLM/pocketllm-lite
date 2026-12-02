import Link from "next/link";
import {
  DIRECTORY_LISTINGS,
  WRITEUP_LISTINGS,
  type Listing,
} from "./directories";
import {
  FOOTER_LEGAL,
  FOOTER_PRODUCT,
  FOOTER_RESOURCES,
  FOOTER_USE_CASES,
  GITHUB_REPO,
} from "./config";

/**
 * The footer: link columns over a grainy pastel landscape. The hills are an
 * inline SVG (gradients, blur and turbulence grain), so nothing is loaded and
 * the art scales cleanly to any width.
 */
export function SiteFooter() {
  const year = new Date().getFullYear();
  return (
    <footer className="site-footer">
      <FooterLandscape />
      <div className="footer-inner shell">
        <div className="footer-top">
          <div className="footer-brand">
            <Link className="brand" href="/" aria-label="Blorple home">
              <img src="/blorple-logo.png" alt="" width={28} height={28} />
              <span>Blorple</span>
            </Link>
            <p>
              Offline AI chat for Android. Open models run on your phone, and
              your chats, documents and memories stay under your control. Open
              source, MIT licensed.
            </p>
            <div className="footer-social">
              <a
                href={GITHUB_REPO}
                target="_blank"
                rel="noopener noreferrer"
                aria-label="Blorple on GitHub"
                title="GitHub"
              >
                <svg
                  viewBox="0 0 24 24"
                  width="18"
                  height="18"
                  aria-hidden="true"
                >
                  <path
                    fill="currentColor"
                    d="M12 .5a11.5 11.5 0 0 0-3.64 22.41c.58.1.79-.25.79-.56v-2c-3.2.7-3.88-1.37-3.88-1.37-.53-1.33-1.29-1.69-1.29-1.69-1.05-.72.08-.7.08-.7 1.16.08 1.77 1.19 1.77 1.19 1.03 1.77 2.71 1.26 3.37.96.1-.75.4-1.26.73-1.55-2.55-.29-5.24-1.28-5.24-5.69 0-1.26.45-2.29 1.19-3.09-.12-.29-.52-1.46.11-3.05 0 0 .97-.31 3.17 1.18a10.9 10.9 0 0 1 5.77 0c2.2-1.49 3.17-1.18 3.17-1.18.63 1.59.23 2.76.11 3.05.74.8 1.19 1.83 1.19 3.09 0 4.42-2.69 5.39-5.26 5.68.41.36.78 1.06.78 2.14v3.17c0 .31.21.67.8.56A11.5 11.5 0 0 0 12 .5Z"
                  />
                </svg>
              </a>
              <Link
                href="/download"
                aria-label="Download Blorple"
                title="Download"
              >
                <svg
                  viewBox="0 0 24 24"
                  width="18"
                  height="18"
                  aria-hidden="true"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d="M12 3v12m0 0-4-4m4 4 4-4M4 21h16" />
                </svg>
              </Link>
              <a
                href={`${GITHUB_REPO}/issues`}
                target="_blank"
                rel="noopener noreferrer"
                aria-label="Report a bug on GitHub"
                title="Report a bug"
              >
                <svg
                  viewBox="0 0 24 24"
                  width="18"
                  height="18"
                  aria-hidden="true"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d="M8 6.5a4 4 0 0 1 8 0" />
                  <rect x="7" y="7" width="10" height="12" rx="5" />
                  <path d="M12 11v8M3 13h4m10 0h4M4 7l3 2m13-2-3 2M4 19l3-2m13 2-3-2" />
                </svg>
              </a>
            </div>
          </div>
          <nav className="footer-cols" aria-label="Footer">
            <div>
              <h2>Product</h2>
              {FOOTER_PRODUCT.map((link) => (
                <Link key={link.href} href={link.href}>
                  {link.label}
                </Link>
              ))}
            </div>
            <div>
              <h2>Resources</h2>
              {FOOTER_RESOURCES.map((link) =>
                link.href.startsWith("http") ? (
                  <a
                    key={link.href}
                    href={link.href}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    {link.label} ↗
                  </a>
                ) : (
                  <Link key={link.href} href={link.href}>
                    {link.label}
                  </Link>
                ),
              )}
            </div>
            <div>
              <h2>Use cases</h2>
              {FOOTER_USE_CASES.map((link) => (
                <Link key={link.href} href={link.href}>
                  {link.label}
                </Link>
              ))}
            </div>
            <div>
              <h2>Project</h2>
              <a href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
                GitHub ↗
              </a>
              <a
                href={`${GITHUB_REPO}/blob/main/CONTRIBUTING.md`}
                target="_blank"
                rel="noopener noreferrer"
              >
                Contributing ↗
              </a>
              <a
                href={`${GITHUB_REPO}/blob/main/SECURITY.md`}
                target="_blank"
                rel="noopener noreferrer"
              >
                Security policy ↗
              </a>
              <a
                href={`${GITHUB_REPO}/blob/main/CODE_OF_CONDUCT.md`}
                target="_blank"
                rel="noopener noreferrer"
              >
                Code of conduct ↗
              </a>
            </div>
            <div>
              <h2>Legal</h2>
              {FOOTER_LEGAL.map((link) =>
                link.href.startsWith("http") ? (
                  <a
                    key={link.href}
                    href={link.href}
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    {link.label} ↗
                  </a>
                ) : (
                  <Link key={link.href} href={link.href}>
                    {link.label}
                  </Link>
                ),
              )}
            </div>
          </nav>
        </div>
        {/* Directory badges: the free listings ask for a followable link
            back. Images are self-hosted so the site makes no third-party
            requests. */}
        <ListingRow
          label="Featured on"
          listings={DIRECTORY_LISTINGS}
          testId="footer-listed-on"
        />
        <ListingRow
          label="Read more"
          listings={WRITEUP_LISTINGS}
          testId="footer-read-more"
        />
        <p className="footer-name-note" data-testid="footer-name-note">
          Why &lsquo;Blorple&rsquo;? In a 1985 text adventure, blorple is a
          spell that reveals an object&rsquo;s hidden connections. This app
          does that for your documents. The name stuck.
        </p>
        <div className="footer-bottom">
          <span>© {year} Blorple contributors. MIT licensed.</span>
          <span>
            Made with <span aria-label="love">♥</span> in the open on{" "}
            <a href={GITHUB_REPO} target="_blank" rel="noopener noreferrer">
              GitHub
            </a>
          </span>
        </div>
      </div>
    </footer>
  );
}

function ListingRow({
  label,
  listings,
  testId,
}: {
  label: string;
  listings: readonly Listing[];
  testId: string;
}) {
  return (
    <div className="footer-featured" aria-label={label} data-testid={testId}>
      <span className="footer-featured-label">{label}</span>
      {listings.map((item) => (
        <a
          key={item.id}
          className={item.badge ? undefined : "footer-featured-text"}
          href={item.href}
          target="_blank"
          rel="noopener"
        >
          {item.badge ? (
            <img
              src={item.badge.src}
              alt={item.badge.alt}
              width={item.badge.width}
              height={item.badge.height}
              loading="lazy"
            />
          ) : (
            item.label
          )}
        </a>
      ))}
    </div>
  );
}

/** Pastel hills with film grain, after the reference footer. */
function FooterLandscape() {
  return (
    <svg
      className="footer-landscape"
      viewBox="0 0 1440 900"
      preserveAspectRatio="xMidYMax slice"
      aria-hidden="true"
      focusable="false"
    >
      <defs>
        <linearGradient id="fl-sky" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#f4f5f9" />
          <stop offset="0.38" stopColor="#f6eef3" />
          <stop offset="0.6" stopColor="#f6d9df" />
          <stop offset="1" stopColor="#f3c3c4" />
        </linearGradient>
        <linearGradient id="fl-back" x1="0" y1="0" x2="1" y2="0.4">
          <stop offset="0" stopColor="#d58bd0" />
          <stop offset="0.35" stopColor="#7f74d8" />
          <stop offset="0.7" stopColor="#7d8be0" />
          <stop offset="1" stopColor="#b7a6e8" />
        </linearGradient>
        <linearGradient id="fl-mid" x1="0" y1="0" x2="1" y2="0.2">
          <stop offset="0" stopColor="#f0569a" />
          <stop offset="0.3" stopColor="#c78fb0" />
          <stop offset="0.5" stopColor="#b9c07a" />
          <stop offset="0.72" stopColor="#7e7fd6" />
          <stop offset="1" stopColor="#5f6fd0" />
        </linearGradient>
        <linearGradient id="fl-front" x1="0" y1="0" x2="1" y2="0.3">
          <stop offset="0" stopColor="#ef3f5a" />
          <stop offset="0.35" stopColor="#f36a3c" />
          <stop offset="0.6" stopColor="#e8566a" />
          <stop offset="1" stopColor="#f2895f" />
        </linearGradient>
        <linearGradient id="fl-near" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stopColor="#c9262f" />
          <stop offset="0.5" stopColor="#e5532e" />
          <stop offset="1" stopColor="#f07b52" />
        </linearGradient>
        <filter id="fl-soft" x="-10%" y="-10%" width="120%" height="120%">
          <feGaussianBlur stdDeviation="14" />
        </filter>
        <filter id="fl-grain" x="0" y="0" width="100%" height="100%">
          <feTurbulence
            type="fractalNoise"
            baseFrequency="0.85"
            numOctaves="2"
            stitchTiles="stitch"
            seed="7"
          />
          <feColorMatrix type="saturate" values="0" />
          <feComponentTransfer>
            <feFuncA type="table" tableValues="0 0.9" />
          </feComponentTransfer>
        </filter>
      </defs>
      <rect width="1440" height="900" fill="url(#fl-sky)" />
      <g filter="url(#fl-soft)">
        <path
          d="M-40 640 C 180 540 330 470 520 470 C 700 470 760 560 900 560 C 1060 560 1180 470 1480 500 L 1480 900 L -40 900 Z"
          fill="url(#fl-back)"
        />
        <path
          d="M-40 700 C 160 640 300 610 470 640 C 640 670 760 610 940 600 C 1130 590 1260 650 1480 620 L 1480 900 L -40 900 Z"
          fill="url(#fl-mid)"
          opacity="0.95"
        />
        <path
          d="M-40 760 C 200 720 380 700 560 740 C 760 780 930 730 1120 740 C 1280 748 1380 780 1480 770 L 1480 900 L -40 900 Z"
          fill="url(#fl-front)"
        />
        <path
          d="M-40 840 C 240 800 520 820 760 850 C 1000 880 1240 830 1480 850 L 1480 900 L -40 900 Z"
          fill="url(#fl-near)"
        />
      </g>
      <rect
        width="1440"
        height="900"
        filter="url(#fl-grain)"
        opacity="0.75"
        style={{ mixBlendMode: "overlay" }}
      />
      <rect width="1440" height="900" filter="url(#fl-grain)" opacity="0.3" />
    </svg>
  );
}
