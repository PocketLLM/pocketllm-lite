import Link from 'next/link';
import { BetaForm } from '../beta-form';
import { PageHero, Prose } from '../page-parts';

export function BetaPage() {
  return (
    <>
      <PageHero
        kicker="Beta"
        muted="Test Blorple"
        title=" on Google Play."
        lede="Get new builds before everyone else and tell us what breaks. Free, and you can leave any time."
        trail={[{ name: 'Beta', path: '/beta' }]}
      >
        <BetaForm />
        <p className="muted-note beta-note">
          Use the Google account you sign in to Play with.{' '}
          <Link href="/privacy#beta">How we use it</Link>
        </p>
      </PageHero>
      <section className="section-tight">
        <div className="shell narrow">
          <Prose>
            <h2>How it works</h2>
            <ol>
              <li>Leave your Google account email above.</li>
              <li>We add it to the tester list and email you the Play invite link.</li>
              <li>Open the link on your phone, tap Become a tester, then install from Play.</li>
              <li>Updates arrive through Play like any other app.</li>
            </ol>
            <h2>What we ask</h2>
            <p>
              Use it like you normally would. When something breaks or feels
              wrong, send feedback from the Play listing or open an issue on
              GitHub with your phone model and the model you ran.
            </p>
            <h2>Prefer the APK?</h2>
            <p>
              Every build is also on the <Link href="/download">download page</Link>,
              no sign-up needed.
            </p>
          </Prose>
        </div>
      </section>
    </>
  );
}
