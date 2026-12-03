import Link from 'next/link';
import {
  CONTENT_UPDATED,
  GITHUB_REPO,
  KNOWN_LIMITATIONS_URL,
  LICENSE_URL,
  SECURITY_URL,
  SITE_URL,
  SUPPORT_EMAIL,
} from '../config';
import { PageHero, Prose, Sources } from '../page-parts';
import { JsonLd, webPageSchema } from '../structured-data';

const DEVELOPER_GITHUB = 'https://github.com/Mr-Dark-debug';

/**
 * Legal pages are maintained as structured JSX rather than escaped HTML so they
 * inherit the site design tokens, remain reviewable in version control, and
 * accurately match the shipped Android manifest and codebase.
 */

export function PrivacyPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple Privacy Policy',
          description:
            'Comprehensive privacy policy for Blorple: zero developer telemetry, on-device storage inventory, Android permission disclosures, optional third-party endpoints, and user controls.',
          path: '/privacy',
          type: 'WebPage',
        })}
      />
      <PageHero
        kicker="Legal"
        muted="Your data stays"
        title=" on your phone."
        lede="No developer telemetry and no accounts. Every optional network connection is listed here. Last updated December 3, 2026."
        trail={[{ name: 'Privacy policy', path: '/privacy' }]}
      />
      <section className="section-tight">
        <div className="shell narrow">
          <Prose>
            <p>
              Blorple has no user accounts, no advertising SDK, no
              behavioural analytics, and no remote crash-reporting SDK. Chats,
              documents, vector indexes, memories, notes, personas, and
              settings stay inside your Android application sandbox. The App
              contacts external hosts only when you explicitly invoke an
              optional network feature or configure a remote model provider,
              and Strict Offline Mode blocks non-loopback app-managed traffic
              before it leaves. The one exception is the diagnostic data that
              Google ML Kit sends, described in section 5.
            </p>

            <h2>At-a-glance data inventory</h2>
            <p>
              This table summarises what data exists when you use Blorple,
              where it lives, whether the developer receives it, and how you
              remove it.
            </p>
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">Data category</th>
                    <th scope="col">Where stored</th>
                    <th scope="col">Sent to developer</th>
                    <th scope="col">Optional third-party transfer</th>
                    <th scope="col">How you delete it</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">Chats, prompts &amp; AI replies</th>
                    <td>Local Android app sandbox</td>
                    <td className="no">Never</td>
                    <td>
                      Only if you select a remote Ollama or OpenAI-compatible
                      endpoint
                    </td>
                    <td>Delete thread, clear history, or uninstall App</td>
                  </tr>
                  <tr>
                    <th scope="row">Imported docs (PDF, TXT, MD, CSV) &amp; RAG indexes</th>
                    <td>Local Android app sandbox</td>
                    <td className="no">Never</td>
                    <td>
                      Retrieved passages are sent only if your active chat uses a
                      remote endpoint
                    </td>
                    <td>Remove document in Knowledge Base or uninstall App</td>
                  </tr>
                  <tr>
                    <th scope="row">Memories, notes, personas &amp; skills</th>
                    <td>Local Android app sandbox</td>
                    <td className="no">Never</td>
                    <td>
                      Active persona prompt or memory context is sent only to a
                      remote endpoint you select
                    </td>
                    <td>Edit or delete in Inspector / Settings, or uninstall</td>
                  </tr>
                  <tr>
                    <th scope="row">Voice recordings &amp; transcripts</th>
                    <td>Processed locally via Whisper bundle; transcripts in chat</td>
                    <td className="no">Never</td>
                    <td>
                      None for on-device Whisper; OS speech engine used for
                      optional TTS
                    </td>
                    <td>Delete chat or clear App storage</td>
                  </tr>
                  <tr>
                    <th scope="row">API keys &amp; local server bearer token</th>
                    <td>Android platform secure storage</td>
                    <td className="no">Never</td>
                    <td>Sent only as auth header to the host you configured</td>
                    <td>Clear key in Settings or uninstall App</td>
                  </tr>
                  <tr>
                    <th scope="row">Device metrics (RAM, ABI, battery, thermal)</th>
                    <td>Read locally in memory; benchmark saved locally</td>
                    <td className="no">Never</td>
                    <td>None unless you manually copy or share a report</td>
                    <td>Uninstall App or delete local logs</td>
                  </tr>
                  <tr>
                    <th scope="row">Diagnostic &amp; network audit logs</th>
                    <td>Local app sandbox / session memory</td>
                    <td className="no">Never</td>
                    <td>None unless you manually export and share</td>
                    <td>Clear logs in Settings or uninstall App</td>
                  </tr>
                </tbody>
              </table>
            </div>

            <h2>1. Identity, scope &amp; independent maintainer notice</h2>
            <p>
              This Privacy Policy applies to the Blorple mobile
              application (&ldquo;the App&rdquo;), builds compiled from its
              public source repository, and the project website at{' '}
              <code>{SITE_URL}</code> (&ldquo;the Site&rdquo;). Blorple
              is an independent, MIT-licensed open-source software project
              maintained by Prashant C (&ldquo;the Developer&rdquo;,
              &ldquo;we&rdquo;, or &ldquo;us&rdquo;), not a commercial
              enterprise or hosted AI cloud service.
            </p>
            <p>
              Because the Developer operates no user accounts, no cloud chat
              databases, and no hosted inference APIs, the Developer does not
              act as a custodian, processor, or controller of your prompts,
              documents, or conversations. By downloading, installing, or using
              the App or Site, you acknowledge the data practices described in
              this policy.
            </p>

            <h2>2. Zero developer collection &amp; CI enforcement</h2>
            <p>
              Blorple collects no usage data for its developer:
            </p>
            <ul>
              <li>
                <strong>No advertising or tracking SDKs:</strong> the App does
                not embed ad networks, Google Advertising ID collection, device
                fingerprinting, or cross-app attribution SDKs.
              </li>
              <li>
                <strong>No behavioural analytics or remote crash reporters:</strong>{' '}
                the App does not include Firebase Analytics, Mixpanel, Sentry,
                Crashlytics, or similar analytics libraries. Google ML Kit is the exception described in section 5.
              </li>
              <li>
                <strong>Automated regression enforcement:</strong> automated
                tests in the repository (<code>test/regressions</code>) scan the
                package manifest and source imports and fail the build if ad,
                telemetry, or unapproved network paths are introduced.
              </li>
              <li>
                <strong>Platform-level metrics:</strong> if you obtain a build
                from an app store or operating system distribution channel in
                the future, that store vendor (such as Google Play) may collect
                its own aggregate install or crash statistics under its own
                privacy policy independently of Blorple.
              </li>
            </ul>

            <h2>3. Complete on-device data inventory</h2>
            <p>
              All application state created or imported by you is stored locally
              on your device:
            </p>
            <ul>
              <li>
                <strong>Conversation &amp; workspace data:</strong> chat
                histories, branches, starred messages, system prompts, templates,
                custom personas, Markdown skills, local notes, tags, and
                extracted local memories live in the Android app&apos;s private
                sandbox storage.
              </li>
              <li>
                <strong>Documents &amp; retrieval indexes:</strong> PDF, TXT,
                Markdown, and CSV files imported via Android&apos;s system
                document picker are parsed locally into text chunks and keyword
                or vector indexes inside the app sandbox.
              </li>
              <li>
                <strong>Image attachments &amp; OCR:</strong> images you attach
                are processed locally using the bundled ML Kit Latin text
                recogniser or passed to the model you selected (local vision
                model or user-configured remote vision endpoint).
              </li>
              <li>
                <strong>Credentials &amp; tokens:</strong> API keys for remote
                providers, web search and page-reader providers you add (such as
                Tavily, Brave, Exa or SearXNG), MCP servers, Hugging Face gated
                repositories,
                and the optional embedded OpenAI-compatible server are stored in
                Android&apos;s platform secure storage.
              </li>
              <li>
                <strong>Local hardware &amp; audit logs:</strong> device RAM,
                CPU cores, ABI, free storage, battery temperature, thermal
                status, inference benchmarks, error logs, and the network
                policy audit log are kept on-device for your inspection.
              </li>
            </ul>

            <h2>4. Android permissions &amp; prominent disclosures</h2>
            <p>
              Blorple does not request broad filesystem permissions
              (<code>MANAGE_EXTERNAL_STORAGE</code>,{' '}
              <code>READ_EXTERNAL_STORAGE</code>, and{' '}
              <code>WRITE_EXTERNAL_STORAGE</code> are explicitly removed in the
              Android manifest). Files are accessed only when you choose them
              through the system file picker. Below is every permission declared
              in the current GitHub engineering manifest and its exact purpose:
            </p>
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">Android permission</th>
                    <th scope="col">Purpose in the App</th>
                    <th scope="col">Scope &amp; user control</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">
                      <code>INTERNET</code> &amp;{' '}
                      <code>ACCESS_NETWORK_STATE</code>
                    </th>
                    <td>
                      Model catalog downloads, optional web search, skill
                      imports, update checks (on by default, can be turned off), and user-configured
                      Ollama/OpenAI endpoints.
                    </td>
                    <td>
                      Blocked for non-loopback traffic whenever Strict Offline
                      Mode is enabled.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>RECORD_AUDIO</code>
                    </th>
                    <td>
                      Voice dictation and hands-free Voice Mode using an
                      installed on-device Whisper bundle.
                    </td>
                    <td>
                      Runtime permission; microphone is accessed only while you
                      actively trigger dictation or Voice Mode.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>CAMERA</code>
                    </th>
                    <td>
                      Optional photo capture when attaching an image for OCR or
                      vision-capable models.
                    </td>
                    <td>
                      Runtime permission; camera is accessed only when you tap
                      to take a photo.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>POST_NOTIFICATIONS</code>
                    </th>
                    <td>
                      Shows model download progress, active generation
                      keep-alive status, and user-created reminder alerts.
                    </td>
                    <td>Runtime permission on Android 13+.</td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>FOREGROUND_SERVICE</code> &amp;{' '}
                      <code>FOREGROUND_SERVICE_DATA_SYNC</code>
                    </th>
                    <td>
                      Keeps user-initiated model downloads or long local
                      generations alive when switching apps.
                    </td>
                    <td>
                      Runs only while an active download or reply is in
                      progress.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>RECEIVE_BOOT_COMPLETED</code> &amp;{' '}
                      <code>SET_ALARM</code>
                    </th>
                    <td>
                      Re-schedules user-created reminders after reboot and
                      prepares confirmed clock alarms or timers.
                    </td>
                    <td>Triggered only for reminders/alarms you approve.</td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>READ_CONTACTS</code>
                    </th>
                    <td>
                      Optional Android Contacts connector tool for looking up a
                      contact when you ask the assistant.
                    </td>
                    <td>
                      Runtime permission + per-tool policy (Auto-run, Ask first,
                      or Disabled).
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>READ_CALENDAR</code> &amp;{' '}
                      <code>WRITE_CALENDAR</code>
                    </th>
                    <td>
                      Optional Android Calendar connector tool for reading or
                      creating events via confirmation cards.
                    </td>
                    <td>
                      Runtime permission + per-tool policy and interactive
                      confirmation card.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>READ_SMS</code> &amp; <code>SEND_SMS</code>
                    </th>
                    <td>
                      Optional SMS connector tools in the GitHub engineering
                      build for reading or preparing confirmed SMS drafts.
                    </td>
                    <td>
                      Runtime permission + confirmation card; planned for
                      exclusion in any future Google Play flavor.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">
                      <code>REQUEST_INSTALL_PACKAGES</code>
                    </th>
                    <td>
                      GitHub release self-updater inside GitHub APK
                      builds (the check is on by default; installing needs your tap).
                    </td>
                    <td>
                      Used only when you explicitly tap to check and install a
                      GitHub APK update; excluded from any store flavor.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>

            <h2>5. Optional network features &amp; third-party destinations</h2>
            <p>
              Blorple is local-first, not network-free. On-device{' '}
              <code>llama.cpp</code> inference never transmits prompts or
              completions. When you explicitly enable or trigger an optional
              network feature, requests go directly from your device to the
              third-party host listed below, not through any server controlled by
              the Developer:
            </p>
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">Optional feature</th>
                    <th scope="col">Destination</th>
                    <th scope="col">Data transmitted</th>
                  </tr>
                </thead>
                <tbody>
                  <tr>
                    <th scope="row">Model discovery &amp; downloads</th>
                    <td>Hugging Face Hub / Cactus catalog</td>
                    <td>
                      Search query, model repository ID, optional gated-repo
                      token, and standard HTTP request metadata (IP address).
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">Remote inference servers</th>
                    <td>
                      User-configured Ollama, LM Studio, vLLM, or OpenAI{' '}
                      <code>/v1</code> URL
                    </td>
                    <td>
                      Model name, prompts, conversation context, retrieved RAG
                      passages, tool results, and optional API key.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">Web search &amp; page reading</th>
                    <td>
                      The provider named in the confirmation: DuckDuckGo,
                      Wikipedia or arXiv with no key; Jina Reader for pages;
                      or a provider you set up (Tavily, Brave, Exa, Firecrawl,
                      Jina, TinyFish, Serper, SerpApi, Perplexity, You.com,
                      Parallel, Bright Data, Browserbase, your own SearXNG or
                      Crawl4AI server, or an MCP server). If one fails, the
                      next one in your order is tried.
                    </td>
                    <td>
                      The search query or page address you approve, plus your
                      API key for that provider when it needs one.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">Skills &amp; update checks</th>
                    <td>GitHub (update check on by default; skills opt-in)</td>
                    <td>
                      Skill URL you provide or release manifest check against{' '}
                      <code>blorpleapp/blorple</code>.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">System text-to-speech</th>
                    <td>Device OS speech engine vendor</td>
                    <td>
                      Spoken reply text as governed by your Android device&apos;s
                      selected TTS engine settings.
                    </td>
                  </tr>
                  <tr>
                    <th scope="row">External app handoffs</th>
                    <td>Browser, email client, SMS app, or package installer</td>
                    <td>
                      Draft text or URL you explicitly confirm and hand over via
                      Android intents.
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
            <p>
              <strong>Google ML Kit.</strong> Translation, text recognition, language identification and background removal use Google&apos;s ML Kit SDKs. ML Kit sends Google diagnostic and usage data over HTTPS: device manufacturer, model and OS version, app package and version, a per-installation identifier, performance figures, input and output sizes, event types and error codes. Your text and images are processed on the device. From version 1.0.65 the app asks before it first uses ML Kit, and you can turn it off under Privacy &amp; Network. Strict Offline mode does not control this SDK traffic. Details:{' '}
              <a href="https://developers.google.com/ml-kit/android-data-disclosure">
                Google&apos;s ML Kit data disclosure
              </a>
              .
            </p>
            <p>
              Once data leaves the App to a third-party service, remote server,
              or external Android app at your direction, that third party&apos;s
              own privacy policy and terms govern how it is processed. The
              Developer cannot inspect, control, audit, or delete data held by
              third-party endpoints you connect to.
            </p>

            <h2>6. Website privacy ({SITE_URL.replace(/^https?:\/\//, '')})</h2>
            <p>
              The Site is designed to follow the same minimal-data standard as
              the App:
            </p>
            <ul>
              <li>
                <strong>Site analytics:</strong> the Site uses Vercel Web
                Analytics and Speed Insights to count page views and measure
                loading speed. It loads no advertising scripts.
              </li>
              <li>
                <strong>No tracking cookies:</strong> the marketing and
                documentation pages set no advertising or cross-site tracking
                cookies.
              </li>
              <li>
                <strong>Hosting infrastructure logs:</strong> the Site is hosted
                on Vercel. Like any web host, Vercel may process standard HTTP
                connection metadata (such as IP address, user agent, and
                requested path) in transient edge/server logs for DDoS
                mitigation and delivery reliability under Vercel&apos;s own
                privacy policy.
              </li>
              <li>
                <strong>Optional Hugging Face search API route:</strong> if a
                browser workspace query invokes <code>/api/hf</code>, the
                server-side route forwards only the search query to Hugging
                Face without storing user profiles.
              </li>
              <li id="beta">
                <strong>Beta sign-up:</strong> if you join the beta at{' '}
                <a href="/beta">/beta</a>, the email you enter and the time
                you entered it are stored in a Cloudflare D1 database. It is
                used only to add you to the Google Play tester list and send
                you the invite, never shared or sold. Email{' '}
                <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a> to
                have it removed.
              </li>
            </ul>

            <h2>7. Optional local OpenAI-compatible API server</h2>
            <p>
              Blorple includes an optional embedded HTTP server exposing{' '}
              <code>/v1/models</code>, <code>/v1/chat/completions</code> (SSE),
              and <code>/v1/embeddings</code>. It binds to loopback (
              <code>127.0.0.1</code>) by default and requires a bearer API key.
              Requests are processed locally on your device and never touch
              Developer servers. If you switch the server to LAN mode, the App
              warns you that the server does not yet provide TLS, trusted-host
              checks, or configurable CORS allowlists; any client on your
              network that reaches that port and holds the key can query it.
            </p>

            <h2>8. Data security, encrypted backups &amp; honest limits</h2>
            <p>
              Local files rely on Android&apos;s application sandbox isolation,
              and API keys use platform secure storage. Encrypted{' '}
              <code>.pllm</code> exports use AES-256-GCM with a PBKDF2
              password-derived key, and restore validates the archive before
              replacing live data.
            </p>
            <p>
              <strong>Important limitations:</strong> Blorple has not
              undergone a third-party security audit. Local database storage is
              not separately encrypted at rest beyond Android&apos;s full-disk
              or file-based encryption and app sandbox. If your device is
              unlocked, rooted, or compromised by malware, or if you forget your{' '}
              <code>.pllm</code> backup password, the Developer cannot recover
              or protect your data.
            </p>

            <h2>9. Strict Offline boundary</h2>
            <p>
              Every app-managed network request passes through a single policy
              gateway recorded in a live session audit log. Turning on{' '}
              <strong>Strict Offline Mode</strong> blocks non-loopback
              application-owned HTTP/Dio requests and policy-aware HTTP(S) link
              handoffs before Blorple makes them. Loopback (
              <code>127.0.0.1</code> / <code>localhost</code>) stays open by
              design so a local server on the same phone continues to work.
              Strict Offline is an application-level control, not an OS
              firewall, and does not control external Android apps after you
              intentionally hand an action (such as an email draft) to them.
            </p>

            <h2>10. Data retention, deletion &amp; statutory privacy rights</h2>
            <p>
              Because the Developer collects, stores, and accesses zero personal
              data on any server, there is no remote profile to access,
              rectify, or erase. Whether you are covered by the EU/UK GDPR,
              California CCPA/CPRA, India&apos;s Digital Personal Data
              Protection Act (DPDP), or another jurisdiction, you exercise
              control directly on your own device at any time:
            </p>
            <ul>
              <li>
                <strong>Access &amp; portability:</strong> inspect memories,
                chats, documents, and audit logs directly in the App, or export
                an encrypted <code>.pllm</code> backup.
              </li>
              <li>
                <strong>Correction &amp; erasure:</strong> edit or delete any
                chat, document, memory, note, or API key inside the App, wipe
                everything via Android &ldquo;Clear storage&rdquo;, or uninstall
                the App.
              </li>
              <li>
                <strong>No sale or sharing:</strong> the Developer never sells,
                rents, or monetises user data.
              </li>
            </ul>

            <h2>11. Children&apos;s privacy</h2>
            <p>
              Blorple is a general productivity and developer tool and is
              not directed to children under 13 (or the equivalent minimum age
              of digital consent in your jurisdiction, such as 16 under GDPR or
              18 under India&apos;s DPDP Act without parental consent). The
              Developer does not knowingly collect personal data from children.
              If you believe a child has submitted personal data via email or
              GitHub, contact us and we will promptly delete the correspondence.
            </p>

            <h2>12. Changes &amp; contact</h2>
            <p>
              We may update this Privacy Policy to reflect new app capabilities,
              permissions, or legal requirements. Material updates are posted on
              this page with an updated effective date.
            </p>
            <ul>
              <li>
                <strong>Maintainer:</strong> Prashant C (Independent open-source
                maintainer)
              </li>
              <li>
                <strong>Email:</strong>{' '}
                <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>
              </li>
              <li>
                <strong>Maintainer GitHub:</strong>{' '}
                <a
                  href={DEVELOPER_GITHUB}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  github.com/Mr-Dark-debug
                </a>
              </li>
              <li>
                <strong>Source repository:</strong>{' '}
                <a
                  href={GITHUB_REPO}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  github.com/blorpleapp/blorple
                </a>
              </li>
              <li>
                <strong>Vulnerability disclosure:</strong>{' '}
                <a
                  href={SECURITY_URL}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  SECURITY.md
                </a>
              </li>
            </ul>
            <p>
              Last reviewed {CONTENT_UPDATED}. Read our{' '}
              <Link href="/terms">Terms of Service</Link>,{' '}
              <Link href="/security">Security Model</Link>, and{' '}
              <Link href="/faq">FAQ</Link>.
            </p>
          </Prose>

          <Sources
            items={[
              {
                label: 'Repository network policy manifest (network_policy.json)',
                href: `${GITHUB_REPO}/blob/main/assets/network_policy.json`,
              },
              {
                label: 'Android manifest permissions (AndroidManifest.xml)',
                href: `${GITHUB_REPO}/blob/main/android/app/src/main/AndroidManifest.xml`,
              },
              {
                label: 'Known limitations and unverified paths',
                href: KNOWN_LIMITATIONS_URL,
              },
              { label: 'Security policy (SECURITY.md)', href: SECURITY_URL },
              { label: 'MIT License (LICENSE)', href: LICENSE_URL },
            ]}
          />
        </div>
      </section>
    </>
  );
}

export function TermsPage() {
  return (
    <>
      <JsonLd
        data={webPageSchema({
          name: 'Blorple Terms of Service',
          description:
            'Comprehensive Terms of Service for Blorple: MIT open-source licence boundaries, AI non-reliance disclaimers, tool and LAN server risk, AS-IS warranties, limitation of liability, and indemnification.',
          path: '/terms',
          type: 'WebPage',
        })}
      />
      <PageHero
        kicker="Legal"
        muted="Clear terms,"
        title=" full user responsibility."
        lede="Blorple is free, MIT-licensed software provided as is, without warranty. Last updated November 30, 2026."
        trail={[{ name: 'Terms of service', path: '/terms' }]}
      />
      <section className="section-tight">
        <div className="shell narrow">
          <Prose>
            <p>
              Blorple is free, volunteer-maintained open-source
              software released under the MIT Licence by an independent
              developer (Prashant C). It is NOT a commercial SaaS product,
              medical or legal advisor, or audited security appliance. You
              download, configure, and run models, tools, third-party
              endpoints, and the optional local HTTP server entirely at your
              own risk.
            </p>

            <h2>1. Scope &amp; binding acceptance</h2>
            <p>
              These Terms of Service (&ldquo;Terms&rdquo;) govern your download,
              compilation, installation, and use of the Blorple Android
              application, any related builds, the optional embedded local API
              server, documentation, and the website at{' '}
              <code>{SITE_URL}</code> (collectively, &ldquo;the App&rdquo;).
            </p>
            <p>
              By downloading, installing, compiling, or using the App, you
              represent that you have the legal capacity to enter into a
              binding agreement under applicable law and that you accept these
              Terms and our <Link href="/privacy">Privacy Policy</Link>. If you
              do not agree to every provision of these Terms, do not download,
              install, or use the App.
            </p>

            <h2>2. Open-source MIT licence, forks &amp; trademarks</h2>
            <p>
              The original Blorple source code in the official repository
              is licensed under the{' '}
              <a href={LICENSE_URL} target="_blank" rel="noopener noreferrer">
                MIT Licence
              </a>
              . Subject to preserving all copyright notices and the MIT
              warranty disclaimer, you may use, copy, modify, merge, publish,
              distribute, sublicense, and sell copies of the source code as
              permitted by the MIT Licence.
            </p>
            <ul>
              <li>
                <strong>No trademark licence:</strong> the MIT Licence applies
                only to software copyright and grants no right or licence to use
                the &ldquo;Blorple&rdquo; or &ldquo;Blorple&rdquo;
                names, logos, or branding to endorse or misrepresent modified
                builds.
              </li>
              <li>
                <strong>Unofficial forks &amp; third-party builds:</strong> the
                Developer is responsible only for source code in the official
                repository and explicitly tagged releases published there. Any
                fork, repackaged APK, store upload, or modified build created by
                a third party is solely that distributor&apos;s responsibility.
              </li>
              <li>
                <strong>Separate third-party licences:</strong> bundled or
                downloaded dependencies (such as <code>llama.cpp</code>,{' '}
                <code>llamadart</code>, Syncfusion PDF community components,
                Google ML Kit OCR, Whisper bundles, fonts, and AI model weights
                like Gemma or Llama) remain governed by their own licences and
                terms of use.
              </li>
            </ul>

            <h2>3. Zero hosted services &amp; zero data custodianship</h2>
            <p>
              Blorple provides no user accounts, no cloud sync, no hosted
              backups, and no Developer-operated inference servers. The
              Developer never has access to your prompts, chats, documents, API
              keys, or <code>.pllm</code> backup files, and therefore cannot
              recover lost conversations, repair corrupted local databases, or
              reset forgotten backup passwords. You are solely responsible for
              maintaining independent backups of anything important.
            </p>

            <h2>4. AI-generated output &amp; strict non-reliance</h2>
            <p>
              Language models, whether run on-device via <code>llama.cpp</code>{' '}
              or remotely via Ollama or OpenAI-compatible APIs, are probabilistic
              text generators. By using the App, you expressly acknowledge and
              agree that:
            </p>
            <ul>
              <li>
                <strong>Errors &amp; hallucinations:</strong> AI outputs may be
                factually wrong, fabricated, incomplete, outdated, biased,
                offensive, or unsafe. Even when Document RAG shows source
                passage chips, those chips indicate passages retrieved as context, not proof that the model quoted or reasoned over them
                accurately.
              </li>
              <li>
                <strong>No professional advice:</strong> outputs generated by
                the App do NOT constitute and must never be relied upon as
                medical, clinical, mental-health, legal, tax, financial,
                investment, engineering, safety, or emergency advice.
              </li>
              <li>
                <strong>Independent verification required:</strong> you bear
                100% of the responsibility for reviewing, verifying, and acting
                upon any output, summary, code snippet, translation, or
                calculation before relying on it or sharing it with others.
              </li>
            </ul>

            <h2>5. Local tools, Android app connectors &amp; external intents</h2>
            <p>
              Blorple includes built-in local tools (calculator, notes,
              reminders, clipboard, document search) and optional Android
              connectors (contacts lookup, calendar events, clock alarms/timers,
              and SMS or email drafts via confirmation cards or intents).
            </p>
            <ul>
              <li>
                <strong>User control &amp; review:</strong> you configure tool
                policies (<em>Auto-run</em>, <em>Ask first</em>, or{' '}
                <em>Disabled</em>) and are solely responsible for reviewing tool
                inputs, recipients, dates, and text before confirming an action.
              </li>
              <li>
                <strong>No guarantee of execution:</strong> scheduled reminders,
                alarms, and background downloads depend on Android OS behaviour
                and manufacturer (OEM) battery restrictions. The Developer is
                not liable for missed reminders, delayed notifications,
                unintended calendar changes, misdirected drafts, or actions
                taken by external Android apps once an intent is handed off.
              </li>
            </ul>

            <h2>6. Optional embedded local API server &amp; network exposure</h2>
            <p>
              If you enable the embedded OpenAI-compatible HTTP server, it binds
              to loopback (<code>127.0.0.1</code>) by default and requires a
              bearer key. If you intentionally switch the server to LAN mode or
              forward ports across a network, you acknowledge that the server
              does not currently provide TLS encryption, trusted-host checks, or
              configurable CORS allowlists. You assume sole responsibility for
              network segmentation, firewall rules, protecting your API key, and
              any unauthorised access or usage occurring over your network.
            </p>

            <h2>7. Third-party models, skills, remote endpoints &amp; search</h2>
            <p>
              Model weights (including starter catalog links to Hugging Face,
              custom <code>.gguf</code> imports, and legacy Cactus bundles),
              Markdown skills, remote Ollama/OpenAI servers, web search and
              page-reader providers, MCP servers,
              and device text-to-speech engines are third-party content or
              services not owned, hosted, audited, or endorsed by the Developer.
              You are solely responsible for:
            </p>
            <ul>
              <li>
                Complying with upstream model licences and acceptable-use rules
                (such as Gemma Terms of Use or Llama Community Licence
                restrictions).
              </li>
              <li>
                Evaluating the safety, legality, accuracy, and security of any
                downloaded model file, third-party skill, or remote endpoint.
              </li>
              <li>
                Any charges, rate limits, data transmissions, or policy
                violations incurred with third-party API providers you connect.
              </li>
            </ul>

            <h2>8. Release builds, signing &amp; device hardware risk</h2>
            <p>
              Unless explicitly stated on an official distribution channel,
              GitHub release APKs from v1.0.60 are signed with a Blorple
              production key; earlier releases up to v1.0.58 were debug-signed.
              The App is not distributed through Google Play. Installing from
              GitHub requires enabling unknown-app installation on your device.
              On Android 7 and 8 it may also require exporting a backup and
              uninstalling a prior version signed with a different
              certificate.
            </p>
            <p>
              On-device LLM inference is computationally intensive. Running
              models on mobile hardware can cause elevated CPU usage, device
              heating, battery drain, high RAM consumption, or OS process
              termination. Although the App includes memory-pressure and thermal
              guards, you operate on-device inference entirely at your own
              hardware, thermal, and battery risk.
            </p>

            <h2>9. Acceptable use &amp; sole user responsibility</h2>
            <p>
              You agree to use the App only for lawful purposes and in full
              compliance with all applicable local, national, and international
              laws. You agree NOT to use the App to:
            </p>
            <ul>
              <li>
                Generate, process, store, or distribute illegal material,
                including child sexual abuse material (CSAM), non-consensual
                intimate content, or unlawful hate/terrorist content.
              </li>
              <li>
                Develop malware, conduct cyberattacks, automate fraud, harass or
                defame others, or infringe third-party intellectual property,
                privacy, or publicity rights.
              </li>
              <li>
                Record, transcribe, or process private conversations or
                third-party personal data without all legally required notices
                and consents.
              </li>
              <li>
                Misrepresent modified versions of the App as official releases
                or remove required MIT copyright and licence notices.
              </li>
            </ul>
            <p>
              Because the App operates locally under your exclusive control, you
              retain sole legal responsibility for every prompt you enter, every
              file you import, every tool action you confirm, and every output
              you generate or share.
            </p>

            <h2>10. High-risk activities exclusion</h2>
            <p>
              THE APP IS NOT DESIGNED, TESTED, CERTIFIED, OR LICENSED FOR USE IN
              HAZARDOUS OR HIGH-RISK ENVIRONMENTS REQUIRING FAIL-SAFE
              PERFORMANCE, INCLUDING MEDICAL DIAGNOSIS OR LIFE-SUPPORT SYSTEMS,
              AVIATION OR AUTONOMOUS VEHICLE NAVIGATION, NUCLEAR FACILITIES,
              WEAPONS SYSTEMS, OR EMERGENCY DISPATCH. THE DEVELOPER EXPRESSLY
              DISCLAIMS ANY FITNESS FOR HIGH-RISK ACTIVITIES.
            </p>

            <h2>11. Disclaimer of warranties (&ldquo;AS IS&rdquo;)</h2>
            <p>
              TO THE MAXIMUM EXTENT PERMITTED BY APPLICABLE LAW, THE APP, SOURCE
              CODE, DOCUMENTATION, BENCHMARKS, AND WEBSITE ARE PROVIDED STRICTLY
              &ldquo;AS IS&rdquo; AND &ldquo;AS AVAILABLE&rdquo;, WITH ALL
              FAULTS AND WITHOUT WARRANTY OF ANY KIND. THE DEVELOPER AND
              CONTRIBUTORS EXPRESSLY DISCLAIM ALL EXPRESS, IMPLIED, STATUTORY,
              OR OTHER WARRANTIES, INCLUDING WITHOUT LIMITATION:
            </p>
            <ul>
              <li>
                IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
                PURPOSE, TITLE, QUIET ENJOYMENT, AND NON-INFRINGEMENT.
              </li>
              <li>
                ANY WARRANTY REGARDING ACCURACY, RELIABILITY, COMPLETENESS,
                TIMELINESS, OR SAFETY OF AI OUTPUTS, RAG CITATIONS, OCR,
                TRANSCRIPTIONS, OR BENCHMARK NUMBERS.
              </li>
              <li>
                ANY WARRANTY THAT THE APP WILL BE UNINTERRUPTED, ERROR-FREE,
                COMPATIBLE WITH YOUR DEVICE OR MODEL, SECURE AGAINST UNAUTHORISED
                ACCESS, OR FREE OF DEFECTS OR DATA CORRUPTION.
              </li>
            </ul>

            <h2>12. Limitation of liability</h2>
            <p>
              TO THE FULLEST EXTENT PERMITTED BY APPLICABLE LAW, IN NO EVENT
              SHALL PRASHANT C OR ANY BLORPLE CONTRIBUTOR BE LIABLE FOR
              ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, CONSEQUENTIAL,
              EXEMPLARY, OR PUNITIVE DAMAGES WHATSOEVER, WHETHER BASED ON
              CONTRACT, TORT (INCLUDING NEGLIGENCE), STRICT LIABILITY, PRODUCT
              LIABILITY, STATUTE, OR ANY OTHER LEGAL THEORY, EVEN IF ADVISED OF
              THE POSSIBILITY OF SUCH DAMAGES, ARISING OUT OF OR RELATING TO:
            </p>
            <ul>
              <li>
                LOSS, CORRUPTION, OR UNAUTHORISED DISCLOSURE OF CHATS,
                DOCUMENTS, BACKUPS, OR CREDENTIALS.
              </li>
              <li>
                DEVICE DAMAGE, OVERHEATING, BATTERY DEGRADATION, MEMORY
                EXHAUSTION, OR APP CRASHES.
              </li>
              <li>
                RELIANCE ON AI-GENERATED OUTPUTS, TOOL ACTIONS, REMINDERS,
                ALARMS, OR THIRD-PARTY MODELS/ENDPOINTS.
              </li>
              <li>
                UNAUTHORISED ACCESS TO AN EMBEDDED LOCAL API SERVER (INCLUDING
                LAN EXPOSURE) OR EXTERNAL APPS.
              </li>
              <li>
                LOSS OF PROFITS, REVENUE, GOODWILL, DATA, OR BUSINESS
                INTERRUPTION.
              </li>
            </ul>
            <p>
              WITHOUT LIMITING THE FOREGOING, THE DEVELOPER&apos;S TOTAL
              AGGREGATE LIABILITY FOR ALL CLAIMS ARISING FROM OR RELATING TO THE
              APP OR THESE TERMS SHALL NOT EXCEED THE AMOUNT YOU ACTUALLY PAID
              THE DEVELOPER FOR THE APP (WHICH IS ZERO: USD $0 / INR ₹0). SOME
              JURISDICTIONS DO NOT ALLOW CERTAIN LIMITATIONS; WHERE PROHIBITED,
              LIABILITY IS LIMITED TO THE NARROWEST EXTENT PERMITTED BY LAW.
            </p>

            <h2>13. Indemnification &amp; hold harmless</h2>
            <p>
              To the maximum extent permitted by applicable law, you agree to
              indemnify, defend, and hold harmless Prashant C and Blorple
              contributors from and against any and all third-party claims,
              demands, actions, damages, losses, liabilities, regulatory
              penalties, and reasonable legal fees arising out of or resulting
              from: (a) your use or misuse of the App; (b) prompts, documents,
              recordings, or content you input, generate, or share; (c) tool or
              connector actions you authorise; (d) your configuration or
              exposure of the local API server or third-party endpoints; (e)
              your distribution of modified builds; or (f) your breach of these
              Terms, third-party model/API licences, or applicable law.
            </p>

            <h2>14. No support, SLA or continuity obligation</h2>
            <p>
              Blorple is a volunteer open-source project with no service
              level agreement (SLA) and no obligation to provide technical
              support, security patches, bug fixes, or future updates. The
              Developer reserves the right to modify, suspend, deprecate,
              archive, or discontinue the App, starter catalog links, or Site at
              any time without notice or liability.
            </p>

            <h2>15. Regulatory &amp; export compliance</h2>
            <p>
              You are solely responsible for complying with all applicable laws
              in your jurisdiction, including export-control laws, AI
              transparency or usage regulations, intellectual property rules,
              and data-protection laws (such as GDPR, CCPA/CPRA, or India&apos;s
              DPDP Act) if you process personal data belonging to other
              individuals using the App on your device.
            </p>

            <h2>16. Governing law, severability, survival &amp; entire agreement</h2>
            <p>
              These Terms are governed by and construed in accordance with the
              laws of India, without regard to conflict-of-law principles. Any
              dispute arising out of or relating to these Terms that cannot be
              resolved amicably shall be subject to the exclusive jurisdiction of
              the competent courts in India, except where mandatory consumer
              protection laws in your jurisdiction require otherwise.
            </p>
            <p>
              If any provision of these Terms is held invalid or unenforceable,
              that provision will be enforced to the maximum extent permissible
              and the remaining provisions will remain in full force. Failure to
              enforce any right is not a waiver. Sections 2 through 16 survive
              any termination or cessation of use of the App. Together with the{' '}
              <Link href="/privacy">Privacy Policy</Link> and the{' '}
              <a href={LICENSE_URL} target="_blank" rel="noopener noreferrer">
                MIT Licence
              </a>
              , these Terms form the entire agreement between you and Prashant C
              regarding the App.
            </p>

            <h2>17. Contact</h2>
            <p>Questions or legal notices regarding these Terms:</p>
            <ul>
              <li>
                <strong>Developer / Maintainer:</strong> Prashant C
              </li>
              <li>
                <strong>Email:</strong>{' '}
                <a href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>
              </li>
              <li>
                <strong>GitHub:</strong>{' '}
                <a
                  href={DEVELOPER_GITHUB}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  github.com/Mr-Dark-debug
                </a>
              </li>
              <li>
                <strong>Repository:</strong>{' '}
                <a
                  href={GITHUB_REPO}
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  github.com/blorpleapp/blorple
                </a>
              </li>
            </ul>
            <p>
              Last reviewed {CONTENT_UPDATED}. Read our{' '}
              <Link href="/privacy">Privacy Policy</Link> and{' '}
              <Link href="/security">Security Model</Link>.
            </p>
          </Prose>
        </div>
      </section>
    </>
  );
}
