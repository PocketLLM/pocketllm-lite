# What's new in PocketLLM Lite 1.0.44 – 1.0.48

Every screenshot and video below was captured on a Pixel 10 running the 1.0.48
debug build, with Qwen3 1.7B (Q4_K_M) running on the phone through llama.cpp.
Nothing is a mock-up.

| Version | Theme |
| --- | --- |
| 1.0.44 | Botanical splash screen |
| 1.0.45 | First UI/UX overhaul: voice screen, avatar maker, recordings, model store grid |
| 1.0.46 | Open chat layout, settings and store refinements, brand logos |
| 1.0.47 | Meta-style thinking, first glass model picker |
| 1.0.48 | Agent orbs, detailed activity view, glass everywhere, plus sheet, Dictation Dune, answers after thinking |

---

## 1. Opening the app

### Botanical splash (1.0.44)

<img src="screenshots/android/v1-0-48-splash.png" width="280" alt="Splash screen with a dot-matrix flower and the POCKETLLM wordmark">

A dot-matrix flower grows on a soft aurora while storage opens, under a bold
`POCKETLLM` wordmark. It has a light cobalt theme and a midnight dark theme.

### A calmer new chat (1.0.46 → 1.0.48)

<img src="screenshots/android/v1-0-48-new-chat-bloom.png" width="280" alt="Empty chat with a serif greeting, three suggestions and a blurred flower behind">

The empty chat greets you in a warm serif ("Hi, what's on your mind?") with
three suggestions. The splash flower sits behind it, blurred into a soft bloom
so it never competes with the text.

---

## 2. Talking to the model

### Answers arrive after thinking (fixed in 1.0.48)

Reasoning models such as Qwen3 often used all 512 reply tokens on thinking and
never wrote an answer. Replies can now use 1,536 tokens and the on-device
context is 4,096 tokens. If a reply still ends mid-thought, a short note under
it explains why instead of showing nothing.

### Watching the model think (1.0.47, orbs in 1.0.48)

<img src="screenshots/android/v1-0-48-live-thinking.png" width="280" alt="Live thinking with an orb, a headline and streaming text beside a rail">
<img src="screenshots/android/v1-0-48-answer-after-thinking.png" width="280" alt="Finished answer with a Show thinking row above it">
<img src="screenshots/android/v1-0-48-steps-sheet.png" width="280" alt="Steps sheet listing each reasoning step with a headline">

- **Before the first word**, only a small animated orb shows.
- **While it reasons**, a headline names the current step ("Making sure each
  bullet is concise"). New headlines slide up over the old one, and the newest
  reasoning streams beside a slim rail with its last letters fading in.
- **When the answer starts**, the reasoning folds into **Show thinking ›**.
  Tapping it opens the **Steps** sheet: one headline and its text per step,
  ending with "Done".

Local models don't write step titles, so the app writes them from the
reasoning: "I should keep it short" becomes "Keeping it short", and "The
Pomodoro Technique is a time management method" becomes "Recalling the
Pomodoro Technique". If a model writes its own `**headings**`, those are used.

🎬 [Video: live thinking, then the answer](videos/v1-0-48-live-thinking.mp4)

### Detailed activity view (1.0.48)

<img src="screenshots/android/v1-0-48-detailed-live.png" width="280" alt="Detailed view with a Thinking header, a rail and a Thought process row counting seconds">
<img src="screenshots/android/v1-0-48-detailed-settled.png" width="280" alt="Settled detailed view reading Thought it through above the answer">

For agent work, every thought and tool call becomes a row on a rail: a curved
branch per row, an icon at its tip, and a header that shimmers while the model
works ("Thinking…", or a summary such as "Searched 2 times · ran 1 calculation").
The thought row counts seconds while it streams. Tool rows open to show what
was asked and what came back in monospace blocks, with links to the web sources.
When the work is done the group folds into one line ("Thought it through").

🎬 [Video: the detailed view live](videos/v1-0-48-detailed-activity.mp4)

### Choosing the style

<img src="screenshots/android/v1-0-48-thinking-display-setting.png" width="280" alt="Thinking and tools sheet with Automatic, Simple and Detailed options">

**Settings › Thinking & tools display**

- **Automatic** (default): the calm view for chat and web search, and the
  detailed view when agent tools are on or a reply uses tools.
- **Simple**: always the calm view.
- **Detailed**: always the activity rail.

### Agent orbs (1.0.48)

<img src="screenshots/android/v1-0-48-agent-orbs.png" width="280" alt="Grid of fifteen animated dotted spheres, one per state and look">

A dotted sphere tells you what the AI is doing. There are eight states and 15
looks: waiting (a comet circling), reasoning (a spark walking across the dots),
searching (a lens gliding over the sphere), working (a ring of light running
down), background loading (a slow spiral), plus retrying and compacting. Each is
tinted with a slowly turning violet-to-magenta gradient from the app theme. All
of them are in **Settings › Design system › Components**.

🎬 [Video: all orbs animating](videos/v1-0-48-agent-orbs.mp4)

---

## 3. The composer

### Everything behind the plus (1.0.48)

<img src="screenshots/android/v1-0-48-plus-sheet-personas.png" width="280" alt="Plus sheet with Photo, File, Templates and Improve tiles, a web search switch and persona avatars">

The plus button now holds photos, files, templates, prompt improvement, the web
search switch and the **persona picker**. Each persona shows its emoji avatar
and temperature, and the active one is outlined in the theme's primary colour.
The composer row is just plus, microphone and prompt improvement.

### Dictation Dune (1.0.48)

<img src="screenshots/android/v1-0-48-dictation-dune.png" width="280" alt="Composer during dictation with grains flying from a glyph mound to the words">

Tap the microphone and the text field becomes a dune: a mound of monospace
glyphs at the bottom that rises with your voice. Each recognised word is carried
up by a stream of grains that land on its letters, then the word sharpens from a
blur into text. A timer shows how long you have been talking.

🎬 [Video: dictating "well well hello"](videos/v1-0-48-dictation-dune.mp4)

---

## 4. Liquid glass everywhere (1.0.48)

<img src="screenshots/android/v1-0-48-model-sheet-glass.png" width="280" alt="Floating glass model sheet with company logos and a black close button">
<img src="screenshots/android/v1-0-48-glass-menu.png" width="280" alt="Glass 3-dot menu with Chat settings, Media in this chat and App settings">

Every bottom sheet and every 3-dot menu now uses one frosted-glass material:
strong blur with lifted colour, a bright rim on the top edge and a soft shadow.
The model picker floats above the chat with company logos, a neutral selection
check and a solid black close button. "Voice conversation" left the 3-dot menu,
because the composer's voice button already opens it.

---

## 5. Settings and profile (1.0.45 – 1.0.48)

<img src="screenshots/android/v1-0-48-settings.png" width="280" alt="Settings with an avatar header and grouped rows with arrow buttons">
<img src="screenshots/android/v1-0-48-customize-profile.png" width="280" alt="Customize Profile with an illustrated avatar and hairstyle choices">

- Settings opens with your avatar, name and version, then soft grouped cards.
- **Customize Profile** builds an illustrated avatar (hair, beard, glasses,
  clothes and more), with a backdrop colour, a shuffle button and photo upload.
  Save stays disabled until something changes, and Settings updates as soon as
  you return.

---

## 6. Models (1.0.45 – 1.0.48)

<img src="screenshots/android/v1-0-48-model-store.png" width="280" alt="Model Store grid of verified models with company logos">
<img src="screenshots/android/v1-0-48-model-product-page.png" width="280" alt="Model page for Qwen3 0.6B with size, quantisation, licence and a download button">

The Model Store shows verified starter models and Hugging Face Hub GGUF models
in one two-column grid with official company logos (Qwen, Google, Meta,
Microsoft, Hugging Face and more). Tapping a card opens a full page with size,
quantisation, runtime, licence and the SHA-256 check that runs before install.
In 1.0.48 SmolLM and SmolVLM show the correct Hugging Face logo instead of Meta's.

---

## 7. Voice (1.0.45)

<img src="screenshots/android/v1-0-48-voice-conversation.png" width="280" alt="Voice conversation with a gradient panel, a glowing orb and call controls">
<img src="screenshots/android/v1-0-48-all-recordings.png" width="280" alt="All Recordings screen marked Coming Soon with a Start Recording button">

- **Voice conversation**: a hands-free listen, think, speak loop on a layered
  gradient panel, with a timer, live captions and call-style controls.
- **All Recordings** (Settings › All Recordings) is a preview of voice cloning,
  marked *Coming soon*.

---

## Known gaps

- The detailed view shows the thought row's seconds only while the reply
  streams. After the app restarts they are not shown.
- Dictation was checked with English speech on a Pixel 10. Other languages and
  devices are untested.
- The larger 4,096-token context uses more memory. It has not been measured on
  phones with less than 8 GB of RAM.
