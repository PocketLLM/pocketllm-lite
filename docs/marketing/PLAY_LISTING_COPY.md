# Google Play listing pack

Prepared 2026-11-30 for PocketLLM Lite v1.0.58. **Not submitted. Not ready to
submit.** This file contains the copy, the data map and the checklist; the
blockers are real and are listed first on purpose.

Companion documents:

- `docs/PLAY_STORE_READINESS.md` — the existing readiness review, written at
  v1.0.41. The permission and policy gaps found below extend it.
- `docs/RELEASE_SIGNING.md` — the signing incident and what a production key
  requires.
- `docs/KNOWN_LIMITATIONS.md` — the source of the limits repeated here.
- `docs/marketing/FREE_LISTINGS.md` — free directories and the R1 gate.

## 1. Blockers

| # | Blocker | Evidence | What must happen |
| --- | --- | --- | --- |
| P0-1 | No production signing key | `docs/RELEASE_SIGNING.md`; all current APKs use the Android debug certificate | Create an upload keystore offline, enrol in Play App Signing, build a signed AAB, publish the certificate fingerprint, document the migration from debug builds. |
| P0-2 | `READ_SMS` and `SEND_SMS` are declared | `android/app/src/main/AndroidManifest.xml`; SMS tools in `tool_calling_service.dart` and `app_connector_sheet.dart` | Remove SMS tools and permissions from the Play flavor. Google Play restricts the SMS permission group to default SMS handlers and a narrow set of exceptions; an AI assistant is not a default handler. Do not file until this is removed. |
| P0-3 | `REQUEST_INSTALL_PACKAGES` and the in-app APK updater | Manifest; `ota_update` dependency | Remove both from the Play flavor. Play delivers updates; an app that installs APKs outside Play is not acceptable for this listing. |
| P0-4 | Data Safety answers are not settled | The app can send prompts and documents to a user-configured remote endpoint; it can also read contacts, calendar and SMS through opt-in tools | Fix the Play flavor's tool/endpoint matrix first, then file. See section 4. A naive "no data collected" answer is not defensible while a remote endpoint can receive a prompt. |
| P0-5 | Play AI-generated content policy review | The app generates text locally; `Report response` exists but the report stays on the device unless the user shares it | Confirm the current policy requirements in Play Console. Decide whether a local report plus the system share sheet is a sufficient reporting path, or add a developer contact route. Keep the "AI can make mistakes" disclosure. |
| P0-6 | Closed-testing requirement | Google requires new personal developer accounts to run a closed test with a minimum number of testers for a minimum period before production | Verify the current number and duration in Play Console at submission time. Do not promise a production date before the account type is known. |
| P0-7 | Target API level | The app uses Flutter's default `targetSdk` | Confirm the built AAB meets Play's current target API requirement. |

The app also has no Play Console listing, no store graphics and no Play-build
screenshots. Those are work items, not policy blockers.

## 2. Store listing copy

### App name (30 characters max)

`PocketLLM Lite`

### Short description (80 characters max)

`Run GGUF AI models offline on Android. No account, no ads, no analytics.`

72 characters. Do not add "best", "fastest" or "private" without a qualifier;
the short description is already at the limit of what the evidence supports.

### Full description (4,000 characters max)

```text
PocketLLM Lite is a local-first AI workspace for Android. Download a GGUF model and it runs on your phone through llama.cpp, so a chat does not need an account, a cloud service or a connection.

ON-DEVICE CHAT
• Ten starter models, pinned with their byte size, SHA-256 and upstream licence. Downloads are verified byte for byte, and a mismatch is rejected.
• Import a GGUF file you already have.
• See which model is answering and whether it runs on the phone or on a server you configured.
• Personas, skills and a readable view of the model's reasoning steps.

ASK YOUR DOCUMENTS
• Import PDF, TXT, Markdown and CSV files.
• Ask questions and open the page or section a citation points to.
• Keyword retrieval works without an embedding model. Semantic and hybrid retrieval use a compatible embedding bundle.

YOUR RUNTIME, YOUR CHOICE
• Run locally on the phone.
• Or connect Ollama or an OpenAI-compatible endpoint you control. The app warns before connecting to a remote host.

A BOUNDARY YOU CAN INSPECT
• Strict Offline refuses non-loopback application requests and policy-aware HTTP(S) link handoffs.
• The network audit lists what the app attempted and why.
• Loopback stays available by design, so a local server on the same phone can still work.
• Strict Offline is an application-level control, not a device firewall.

MORE THAN CHAT
• Optional on-device Whisper dictation and system text-to-speech.
• Encrypted .pllm backups with a password you choose.
• An optional local OpenAI-compatible API with bearer authentication, so other apps on the device can use the same model.

NO MEASUREMENT SDKS
No ads, no analytics and no crash-reporting SDK. A regression test scans the dependency manifest and source imports for those packages. Chats, documents and memories stay on the device unless you choose a remote endpoint.

HONEST LIMITS
• The only measured phone is a Pixel 10 (Tensor G5, 12 GB, Android 17, CPU only). Five models were benchmarked. Speed on other phones is unknown.
• The arm64-v8a build contains the on-device runtime. The x86_64 build supports llama.cpp; the armeabi-v7a build is server-only.
• Android 7.0 or newer. There is no iOS, web, Wear OS or Android Auto app.
• AI output can be wrong, biased or offensive. Check anything important. Long-press a reply and choose "Report response" to flag a problem.

OPEN SOURCE
MIT licensed. Source, issues and release notes: https://github.com/PocketLLM/pocketllm-lite
```

Check the character count in Play Console before pasting; the block above is
well under 4,000 characters, but the console counts line breaks.

### Category and tags

- Category: Productivity
- Tags (where the console offers them): AI chat, local LLM, offline, privacy,
  documents
- Ads: No
- In-app purchases: No
- App access: All functionality is available without an account. Some optional
  features need a file the user supplies (a GGUF model, an embedding bundle, a
  Whisper bundle) or a server the user configures. Explain this in "App access"
  so the reviewer is not blocked by an empty chat screen.
- News app: No
- COVID-19 contact tracing: No
- Government app: No
- Financial features: No
- Health features: No

### Contact details

- Email: prashantc592114@gmail.com
- Website: https://pocketllm-lite.vercel.app
- Privacy policy: https://pocketllm-lite.vercel.app/privacy
- Terms: https://pocketllm-lite.vercel.app/terms

Use the same contact address as the repository and the site. A dedicated
developer address is better if one exists; do not use an address nobody reads.

## 3. Graphics and screenshots

| Asset | Requirement | Status |
| --- | --- | --- |
| App icon | 512 x 512 PNG, 32-bit (opaque) | Generated at `docs/marketing/play-assets/icon-512.png` (512 x 512, 3-channel RGB, no alpha). |
| Feature graphic | 1024 x 500 PNG or JPEG | Generated at `docs/marketing/play-assets/feature-graphic-1024x500.png` (1024 x 500, 3-channel RGB, no alpha) using real v1.0.58 captures. |
| Phone screenshots | 2–8; 16:9 or 9:16; 320–3,840 px | **Missing for the Play build.** Capture on a real phone: onboarding, model setup, chat with citations, Strict Offline/audit, voice. |
| 7-inch tablet screenshots | Optional; up to 8 | Not prepared. The app runs on tablets but has no tablet-specific layout claim. |
| 10-inch tablet screenshots | Optional; up to 8 | Not prepared. |
| Promo video | Optional; YouTube URL | Not prepared. The demo scripts in `docs/marketing/LAUNCH_ASSETS.md` are a starting point. |

Rules for the captures:

- Use a production-signed Play build, not a debug APK with a debug banner.
- Use a real device, not an emulator, for the final set.
- Crop out notifications, phone numbers, other apps and the home screen.
- Show the current v1.0.58+ UI. Do not use older screenshots that show the
  previous design.
- Do not put an unqualified "100% offline" claim on a graphic. The app has
  optional network features.

## 4. Data Safety worksheet

This is a map, not a filing. The correct answers depend on what the Play flavor
actually ships. Fill the map after P0-2 and P0-3 are resolved.

| Data type | Where it goes | Developer collects? | Shared with a third party? | Notes |
| --- | --- | --- | --- | --- |
| Chat messages and prompts | Local database; optional user-configured endpoint | No | Depends on endpoint | If the user configures Ollama/OpenAI, the prompt leaves the device. The endpoint is chosen by the user. |
| Documents and their text | Local database; optional user-configured endpoint | No | Depends on endpoint | Imported through the system picker. No broad storage permission. |
| Audio recordings | Local transcription with a Whisper bundle | No | No, if transcription is local | Verify that no remote path receives audio before answering. |
| Contacts | Read only when the contact tool is invoked | No | Depends on endpoint | The content can be placed in a prompt. If the active model is remote, it leaves the device. |
| Calendar events | Read/write only when the calendar tool is invoked | No | Depends on endpoint | Same caveat. |
| SMS messages | Read/send only when the SMS tool is invoked | No | Depends on endpoint | **Remove this tool from the Play flavor (P0-2).** |
| Device and app diagnostics | Local logs only | No | No | No crash-reporting SDK. Play Vitals are Google's platform data, not an app SDK. |
| Approximate location | Not requested | No | No | No location permission. |
| Files and media | System picker only | No | Depends on endpoint | No `MANAGE_EXTERNAL_STORAGE`. |
| Purchase history | No purchases | No | No | No IAP. |
| Device or advertising IDs | Not requested | No | No | No advertising SDK. |

Suggested answers, in the order the console asks:

1. **Does your app collect or share any of the required user data types?**
   Answer **No** only if the Play build cannot send user content to a remote
   endpoint. If it can, answer **Yes** and declare messages, files and the
   tool-derived data as shared with "Other" third parties for app functionality,
   optional and user-initiated. Do not guess; the reviewer will compare the
   answer with the manifest and the privacy policy.
2. **Is all of the user data encrypted in transit?** HTTPS destinations are
   encrypted; loopback HTTP is on the device. Answer for the remote paths, not
   for loopback.
3. **Can users request data deletion?** There is no account. Clearing a chat,
   deleting a document or uninstalling the app removes the local copy. State
   that in the privacy policy, which it already does.
4. **Do you have an independent security review?** No. Do not claim one.

The privacy policy at `/privacy` lists the network destinations. Keep it in sync
with the Play flavor; a Data Safety answer that contradicts the policy is a
review problem.

## 5. Permission declarations

| Permission | Used for | Play action |
| --- | --- | --- |
| `INTERNET` | Model downloads, optional web search, user-configured servers | Core; no special declaration |
| `ACCESS_NETWORK_STATE` | Detect connectivity for downloads | Core |
| `CAMERA` | Optional image attachment for vision models | Prominent disclosure before use; the privacy policy already covers it |
| `RECORD_AUDIO` | Dictation and voice conversation | Prominent disclosure; microphone is used only while a voice feature is open |
| `POST_NOTIFICATIONS` | Download/generation progress and reminders | Runtime permission; no special declaration |
| `RECEIVE_BOOT_COMPLETED` | Re-schedule user reminders after reboot | Explain in the console if asked |
| `SET_ALARM` | Alarm/timer tools | No special declaration |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC` | Keep a download or long reply alive | Declare the data-sync foreground service in Play Console |
| `READ_CALENDAR`, `WRITE_CALENDAR` | Optional calendar tool | Runtime permission and disclosure; decide whether the Play flavor needs it |
| `READ_CONTACTS` | Optional contact lookup tool | Runtime permission and disclosure; decide whether the Play flavor needs it |
| `READ_SMS`, `SEND_SMS` | Optional SMS tools | **Remove from the Play flavor.** Restricted permission group. |
| `REQUEST_INSTALL_PACKAGES` | GitHub self-update | **Remove from the Play flavor.** |
| Storage permissions | Not used | None requested; `MANAGE_EXTERNAL_STORAGE` is absent |

The manifest removes legacy `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` and
`INSTALL_PACKAGES` with `tools:node="remove"`. Keep that intact.

## 6. Content rating and policy questionnaire

Draft answers; confirm each in the console:

- Violence, sexuality, profanity, drugs, gambling: none in the app's own content.
- User-generated content: users can type anything and can share model output.
  The app does not host a public feed, but it does generate text. Answer
  honestly; the content rating may need to reflect unmoderated AI output.
- Ads: no.
- In-app purchases: no.
- Data collection: see section 4.
- Target audience: general productivity users, not children. Do not opt into
  the Families programme.
- AI-generated content: the app discloses that replies are AI-generated, and
  offers `Report response`. Confirm the current reporting requirement.

## 7. Release plan

1. Resolve P0-1 to P0-7.
2. Create the Play Console app with the final package name
   `com.pocketllm.pocketllm_lite`; enrol in Play App Signing.
3. Build a `play` flavor that removes SMS, contacts/calendar if not needed, the
   APK updater, `REQUEST_INSTALL_PACKAGES` and the update check. Keep those in
   the GitHub flavor.
4. Keep `versionCode` monotonic. The current formula is
   `flutter.versionCode + 4000`; v1.0.58 is `4058`. A Play build must be higher
   than any build a tester already installed.
5. Run the pre-launch report on the internal track.
6. Closed test with the required testers and duration; collect the pre-launch
   report and the tester feedback.
7. Fix crashes and policy warnings before production.
8. Production rollout. Start with a staged rollout if the console allows it.
9. Update the site, README and listings with the Play URL only after the listing
   is live.

## 8. Pre-submission checklist

- [ ] Production upload key created offline; Play App Signing enabled.
- [ ] Signed AAB built and verified; certificate fingerprint recorded.
- [ ] Play flavor removes SMS permissions and tools.
- [ ] Play flavor removes `REQUEST_INSTALL_PACKAGES`, `ota_update` and the
      GitHub update check.
- [ ] Decision recorded for contacts and calendar tools.
- [ ] Data Safety answers match the Play flavor and the privacy policy.
- [ ] AI-generated content reporting path reviewed against the current policy.
- [ ] `targetSdk` meets Play's current requirement.
- [ ] App icon 512 x 512.
- [ ] Feature graphic 1024 x 500.
- [ ] 2–8 real-device screenshots of the Play build.
- [ ] Short and full descriptions pasted and character-checked.
- [ ] Privacy policy URL, terms URL and contact email reachable.
- [ ] Content rating questionnaire completed.
- [ ] Closed test completed with the required testers and duration.
- [ ] Pre-launch report clean enough to explain every warning.
- [ ] Site's `/download` page updated to distinguish the Play build from the
      debug-signed GitHub builds.
- [ ] README and `RELEASES` notes updated with the Play URL.

## 9. Do not claim

Do not put any of these in the listing, the screenshots or the promo video:

- "100% offline" without the optional-network qualifier.
- "End-to-end encrypted", "anonymous", "audited" or "military-grade".
- "Production-signed" before the key exists.
- "Works on all Android phones" — the `armeabi-v7a` build has no local runtime.
- Speed or battery numbers for a phone other than the Pixel 10.
- "No data leaves your device" — a user-configured remote endpoint receives
  prompts and document text.
- "Replaces ChatGPT" or any feature the app does not have (image generation,
  web browsing, cloud sync, team collaboration).

The listing's job is to be accurate enough that a reviewer and a user both know
what they are installing.
