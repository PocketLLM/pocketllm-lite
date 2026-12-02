import { CopyCommandBox } from '../copy-command-box';
import {
  CtaBand,
  KeyValueTable,
  PageHero,
  RelatedGrid,
  SectionHead,
} from '../page-parts';
import {
  ScrollVideoShowcase,
  type ScrollChapter,
} from '../scroll-video-showcase';

const SETUP_CMD =
  'curl -fsSL https://www.blorple.app/setup.sh -o ~/blorple-setup.sh && bash ~/blorple-setup.sh';

const CODE_CHAPTERS: ScrollChapter[] = [
  {
    id: 'sidebar',
    step: '01 · Sidebar',
    title: 'Dedicated Code mode & live Background Tasks',
    body: 'Code lives in its own workspace in the Liquid Glass sidebar—separate from normal chats—alongside a live Background Tasks monitor showing running shell jobs across every connected device.',
    timeSec: 1.5,
  },
  {
    id: 'devices',
    step: '02 · Multi-Device',
    title: 'Connect Termux, Android Linux (AVF), or a custom bridge',
    body: 'Pair multiple shell runtimes over raw IPv4 loopback (127.0.0.1) with zero binary bundling inside the APK. Switch devices or resume isolated Code sessions with one tap.',
    timeSec: 4.5,
  },
  {
    id: 'session',
    step: '03 · Session & Picker',
    title: 'Pick your device right above the composer',
    body: 'Start a session with your on-device GGUF, LiteRT-LM, Ollama, or remote model in the existing top bar, and switch active devices or add a new runtime directly from the bottom sheet.',
    timeSec: 7.5,
  },
  {
    id: 'permissions',
    step: '04 · Five Modes',
    title: 'Manual, Accept edits, Plan, Build, and red Bypass all',
    body: 'Control autonomy right from the composer bar or the plus menu. Bypass all turns red and requires an explicit warning confirmation—and still holds catastrophic device-wiping commands.',
    timeSec: 10.5,
  },
  {
    id: 'agent-loop',
    step: '05 · Agent Tool Loop',
    title: 'Approve, edit, or deny commands inline—then preview artifacts',
    body: 'Focused tools (shell_exec, workspace_write, workspace_read, surface_artifact) stream raw output to your terminal while guarding small local model context windows and attaching generated CSVs or images.',
    timeSec: 13.5,
  },
  {
    id: 'multi-terminal',
    step: '06 · Multi-Terminal',
    title: 'Independent user shells beside every agent terminal',
    body: 'Agents run in isolated workspaces and PTY sessions. Tap + New terminal anytime for your own interactive VT100/ANSI shell, stop runaway jobs from Background Tasks, or share output back to chat.',
    timeSec: 16.5,
  },
];

export function CodePage() {
  return (
    <>
      <PageHero
        kicker="Blorple Code"
        title="Local AI coding with Termux & Android Linux."
        lede="Connect Termux or Android’s built-in Linux Terminal (AVF) over a lightweight 127.0.0.1 bridge. Run multi-terminal workflows, inspect live background tasks, and keep every command under your permission mode—100% Play-compliant with zero bundled binaries."
      />

      <section className="section">
        <div className="shell">
          <SectionHead
            eyebrow="Interactive walkthrough"
            title="Scroll through Code Mode."
            body="Scroll down to scrub through the complete Blorple Code workflow—from sidebar navigation and device pairing to five-mode permissions, inline shell approval, and multi-terminal sessions."
          />
          <ScrollVideoShowcase
            src="/pocketllm-website/video/code-mode-showcase.mp4"
            poster="/pocketllm-website/video/code-mode-showcase-poster.webp"
            chapters={CODE_CHAPTERS}
          />
        </div>
      </section>

      <section className="section">
        <div className="shell narrow">
          <SectionHead
            eyebrow="One-line setup"
            title="Pair Termux or Android Linux in 30 seconds."
            body="Downloads the setup script to a local file first (never piped directly into a shell), verifies the bridge SHA-256 checksum, generates a 256-bit Bearer token, binds strictly to 127.0.0.1, and hands focus back to Blorple via blorple://pair."
          />
          <CopyCommandBox command={SETUP_CMD} />
          <p className="muted-note" style={{ marginTop: 14 }}>
            Termux tip: install Termux from F-Droid or GitHub Releases (not the
            deprecated Play Store build), and set Termux’s Android Battery mode
            to <strong>Unrestricted</strong> on Android 12+ so Doze does not
            sleep the local bridge.
          </p>
        </div>
      </section>

      <section className="section">
        <div className="shell narrow">
          <SectionHead
            eyebrow="Architecture & guardrails"
            title="Built for local models and real device safety."
          />
          <KeyValueTable
            headers={['Layer', 'How it works']}
            rows={[
              {
                label: 'Transport',
                value:
                  'Raw IPv4 loopback 127.0.0.1 only (HTTP/JSON + WebSocket PTY). Never 0.0.0.0, never localhost DNS.',
              },
              {
                label: 'Authentication',
                value:
                  '256-bit random Bearer token stored in Android Keystore / EncryptedSharedPreferences, plus Host & Origin checks.',
              },
              {
                label: 'Bridge footprint',
                value:
                  'Single static Go binary (~6 MB), ~8–15 MB idle RAM, zero Node/Python runtime overhead.',
              },
              {
                label: 'Multi-shell isolation',
                value:
                  'Each Code session gets its own agent terminal and canonicalized workspace directory; user + New terminals stay completely separate.',
              },
              {
                label: 'Permission modes',
                value:
                  'Manual (default), Accept edits, Plan (read-only), Build, and red Bypass all (catastrophic wipes still held).',
              },
              {
                label: 'Play Store compliance',
                value:
                  'Zero bundled binaries, zero APK downloads, narrow com.termux manifest query only.',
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
                href: '/features',
                label: 'Features',
                title: 'Full Blorple workspace',
                body: 'GGUF, LiteRT-LM, hybrid PDF RAG, voice, translator, and MCP servers.',
              },
              {
                href: '/security',
                label: 'Security',
                title: 'Privacy & Strict Offline',
                body: 'Loopback bridges stay strictly on-device even with Strict Offline turned on.',
              },
              {
                href: '/download',
                label: 'Download',
                title: 'Get Blorple for Android',
                body: 'Production-signed, SHA-256 verified APKs for arm64-v8a, x86_64 and armeabi-v7a.',
              },
            ]}
          />
        </div>
      </section>

      <CtaBand
        title="Code privately on the phone in your pocket."
        body="Install Blorple, run the one-line Termux or AVF setup script, and let local models build, test and iterate with you."
      />
    </>
  );
}
