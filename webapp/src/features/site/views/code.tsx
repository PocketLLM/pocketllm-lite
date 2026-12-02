import { CopyCommandBox } from '../copy-command-box';
import { LoopVideo } from '../loop-video';
import {
  CtaBand,
  KeyValueTable,
  PageHero,
  RelatedGrid,
  SectionHead,
} from '../page-parts';

const SETUP_CMD =
  'curl -fsSL https://www.blorple.app/setup.sh -o ~/blorple-setup.sh && bash ~/blorple-setup.sh';

const RUN_STEPS = [
  {
    title: 'Describe the task',
    body: '“Create squares.sh that prints the first 8 square numbers, then run it.”',
  },
  {
    title: 'Check the file',
    body: 'Read what the model wants to write, then confirm, edit or cancel.',
  },
  {
    title: 'Check the command',
    body: 'Nothing runs in the shell until you tap Allow.',
  },
  {
    title: 'Read the result',
    body: 'The answer lands in the chat and the raw output stays in the terminal.',
  },
];

export function CodePage() {
  return (
    <>
      <PageHero
        kicker="Blorple Code"
        muted="A coding agent"
        title=" on your phone."
        lede="Blorple writes files and runs commands in Termux, and asks you first."
      />

      <section className="section-tight">
        <div className="shell feature-row-inner">
          <div className="feature-copy">
            <h2 className="display-sm">Watch one real task.</h2>
            <ol className="run-steps">
              {RUN_STEPS.map((step) => (
                <li key={step.title}>
                  <strong>{step.title}</strong>
                  <span>{step.body}</span>
                </li>
              ))}
            </ol>
            <p className="muted-note">
              Recorded on a Pixel 10 with Gemma 4 E2B running on the phone.
              Waiting time is cut out.
            </p>
          </div>
          <div className="feature-media">
            <div className="phone">
              <LoopVideo
                name="code-run"
                label="Blorple Code writing squares.sh, asking for approval, running it and reporting the result"
                controls
              />
            </div>
          </div>
        </div>
      </section>

      <section className="section" id="setup">
        <div className="shell narrow">
          <SectionHead
            eyebrow="Setup"
            title="One command in Termux."
            body="Paste it, press Enter, then confirm the pairing in Blorple."
          />
          <CopyCommandBox command={SETUP_CMD} title="Termux" />
          <ul className="setup-notes">
            <li>
              Install Termux from F-Droid or its GitHub releases, not from the
              Play Store.
            </li>
            <li>
              The script saves itself to a file first and checks the
              bridge&apos;s SHA-256 sum before running it.
            </li>
            <li>
              On Android 12 and later, set Termux battery use to{' '}
              <strong>Unrestricted</strong> so the bridge stays awake.
            </li>
          </ul>
        </div>
      </section>

      <section className="section">
        <div className="shell narrow">
          <SectionHead eyebrow="Control" title="You pick how much it asks." />
          <KeyValueTable
            headers={['Mode', 'What happens']}
            rows={[
              {
                label: 'Manual (default)',
                value: 'Asks before every file write and every command.',
              },
              {
                label: 'Accept edits',
                value: 'Writes files on its own. Still asks before commands.',
              },
              {
                label: 'Plan',
                value: 'Read-only. Writes and changing commands are blocked.',
              },
              {
                label: 'Build',
                value: 'Runs ordinary workspace commands without asking.',
              },
              {
                label: 'Bypass all',
                value:
                  'Skips routine prompts after a warning. Destructive commands and sensitive Termux APIs still ask.',
              },
            ]}
          />
        </div>
      </section>

      <section className="section">
        <div className="shell narrow">
          <SectionHead eyebrow="Under the hood" title="The shell stays local." />
          <KeyValueTable
            headers={['Part', 'Detail']}
            rows={[
              {
                label: 'Connection',
                value:
                  'The bridge listens on 127.0.0.1 only. Nothing is exposed to your network.',
              },
              {
                label: 'Access',
                value:
                  'A random 256-bit token, kept in Android secure storage. Foreign Host and Origin headers are rejected.',
              },
              {
                label: 'Bridge',
                value:
                  'One small Go program, about 6 MB, downloaded into Termux. The app ships no binaries of its own.',
              },
              {
                label: 'Sessions',
                value:
                  'Each Code session gets its own terminal and folder. Terminals you open yourself stay separate.',
              },
              {
                label: 'Models',
                value:
                  'Use a model on the phone, or Ollama and OpenAI-compatible servers.',
              },
            ]}
          />
        </div>
      </section>

      <section className="section">
        <div className="shell">
          <RelatedGrid
            items={[
              {
                href: '/blog/ai-coding-agent-on-android-termux',
                label: 'Guide',
                title: 'Set it up step by step',
                body: 'From installing Termux to your first approved command.',
              },
              {
                href: '/security',
                label: 'Security',
                title: 'Strict Offline and loopback',
                body: 'What can and cannot leave the phone.',
              },
              {
                href: '/download',
                label: 'Download',
                title: 'Get Blorple',
                body: 'Signed APKs with published SHA-256 sums.',
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Code from your pocket."
        body="Install Blorple, run one command in Termux and give it a small task."
      />
    </>
  );
}
