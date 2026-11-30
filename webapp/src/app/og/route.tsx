import { ImageResponse } from 'next/og';
import { SITE_NAME, SITE_URL } from '@/features/site/config';

export const runtime = 'nodejs';

/**
 * A page-specific social card. The title and kicker come from the page
 * metadata, so a link preview says what the page says instead of repeating one
 * generic marketing image across the whole site.
 */
export async function GET(request: Request) {
  const { searchParams } = new URL(request.url);
  const rawTitle = searchParams.get('title') ?? SITE_NAME;
  const rawKicker = searchParams.get('kicker') ?? SITE_NAME;
  const title = rawTitle.slice(0, 180);
  const kicker = rawKicker.slice(0, 48);
  const titleSize = title.length > 100 ? 44 : title.length > 64 ? 54 : 66;

  return new ImageResponse(
    (
      <div
        style={{
          width: '100%',
          height: '100%',
          display: 'flex',
          flexDirection: 'column',
          justifyContent: 'space-between',
          background: '#fafafa',
          color: '#111113',
          padding: '58px 68px 52px',
          fontFamily: 'sans-serif',
        }}
      >
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div
              style={{
                width: 42,
                height: 42,
                borderRadius: 14,
                background: '#111113',
                color: '#ffffff',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: 22,
                fontWeight: 700,
              }}
            >
              P
            </div>
            <div style={{ display: 'flex', fontSize: 26, fontWeight: 600 }}>
              PocketLLM Lite
            </div>
          </div>
          <div
            style={{
              display: 'flex',
              fontSize: 17,
              letterSpacing: 2,
              textTransform: 'uppercase',
              color: '#6b6b73',
            }}
          >
            {kicker}
          </div>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
          <div
            style={{
              display: 'flex',
              width: 78,
              height: 7,
              borderRadius: 4,
              background:
                'linear-gradient(90deg, #ff5f9e, #ffb44f, #7bd88f, #5fb7ff, #a37bff)',
            }}
          />
          <div
            style={{
              display: 'flex',
              fontSize: titleSize,
              fontWeight: 600,
              lineHeight: 1.08,
              letterSpacing: -2,
              maxWidth: 1040,
            }}
          >
            {title}
          </div>
        </div>

        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            fontSize: 19,
            color: '#6b6b73',
          }}
        >
          <div style={{ display: 'flex' }}>Offline AI chat for Android</div>
          <div style={{ display: 'flex' }}>
            {SITE_URL.replace(/^https?:\/\//, '')}
          </div>
        </div>
      </div>
    ),
    {
      width: 1200,
      height: 630,
      headers: {
        'Cache-Control':
          'public, max-age=3600, s-maxage=86400, stale-while-revalidate=604800',
      },
    }
  );
}
