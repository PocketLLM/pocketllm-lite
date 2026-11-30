# Google Play and F-Droid readiness

Status as of v1.0.41. Written from the app's manifest and code, not from the research blueprint, which got several Play points wrong. Items marked **Blocker** must be resolved by the maintainer before a store release.

> **Update 2026-11-30 (v1.0.58).** The blocker list below was incomplete. The
> manifest also declares `READ_SMS` and `SEND_SMS`, which Play restricts to
> default SMS handlers and a narrow exception list; an AI assistant does not
> qualify. The optional contacts and calendar tools also need a Play decision.
> See `docs/marketing/PLAY_LISTING_COPY.md` for the full permission table, the
> store copy, the Data Safety worksheet and the submission checklist. Nothing
> has been submitted.

## Blockers

| Item | Why | What to do |
| --- | --- | --- |
| Production signing | Releases are signed with the debug certificate (see `docs/SIGNING_INCIDENT.md`). Play requires an upload key. | Create an upload keystore, enrol in Play App Signing, build with `-Prelease.requireSigning=true`. |
| In-app APK updater | Play does not allow an app to replace itself outside Play. `REQUEST_INSTALL_PACKAGES` and the `ota_update` plugin are for GitHub releases. | Build a `play` flavor without `ota_update`, the install permission, the FileProvider entry and the update check. Keep them in the GitHub/F-Droid flavor only. |
| SMS permissions and tools | The manifest declares `READ_SMS` and `SEND_SMS`; the app-connector tools read the inbox and send messages after confirmation. Play restricts the SMS permission group to default SMS handlers and a few documented exceptions. | Remove the SMS tools and both permissions from the `play` flavor. Do not file the current manifest. |
| Google ML Kit (OCR) | Proprietary library. F-Droid will not accept it. Play is fine. | Keep for Play. For F-Droid, replace with an open OCR engine or ship OCR as an optional separate build. |
| Native runtime fetched at build time | `llamadart` downloads llama.cpp archives during the build, so builds are not reproducible. | Vendor the archives with checksums or build llama.cpp from source in CI. Needed for F-Droid. |
| `syncfusion_flutter_pdf` | Community-licensed, not OSI-approved. Check it against your use before publishing. See `docs/DEPENDENCY_LICENSING.md`. | Replace with a permissively licensed PDF text extractor (the backend is already behind `PdfTextBackend`). |

## Permissions and how to justify them

| Permission | Used for | Play form text |
| --- | --- | --- |
| `INTERNET` | Model downloads, optional web search, user-configured servers | Core: downloads models you choose; no analytics. |
| `RECORD_AUDIO` | Dictation, voice conversation, audio transcription | Core: voice input only while a voice feature is open. |
| `CAMERA` | Optional image input | Only when attaching a photo. |
| `POST_NOTIFICATIONS` | Reminder tool, download/generation notification | Shows progress of a running task. |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC` | Keeps a model download or long reply alive when you switch apps (`KeepAliveService`) | Declare foreground service type "data sync": the user starts a download and expects it to finish. |
| `RECEIVE_BOOT_COMPLETED` | Re-schedule reminders after reboot | Reminders set by the user. |
| `REQUEST_INSTALL_PACKAGES` | Self-update from GitHub (remove in the Play flavor) | Not needed on Play. |
| `READ_CALENDAR`, `WRITE_CALENDAR` | Optional calendar connector tool | Runtime permission and disclosure; decide whether the Play flavor ships the connector. |
| `READ_CONTACTS` | Optional contact lookup tool | Runtime permission and disclosure; decide whether the Play flavor ships the connector. |
| `READ_SMS`, `SEND_SMS` | Optional SMS connector tools | **Remove from the Play flavor.** Restricted permission group; the app is not a default SMS handler. |

The app does not request broad storage access (`MANAGE_EXTERNAL_STORAGE` and legacy storage permissions are removed in the manifest). Files come through the system picker.

## Data Safety form (suggested answers)

- Data collected by the developer: **none**. There is no analytics, advertising or crash-reporting SDK (a regression test enforces this).
- Data shared with third parties: **none by the developer**. If the user configures a remote server or turns on web search, request content goes to that host at the user's choice; say so in the privacy policy text, which already does. The console's "shared" definition is about transmission off the device, not only transmission to the developer, so this answer needs a decision once the Play flavor's endpoint matrix is fixed. A blanket "no data collected" is not safe while a remote endpoint can receive a prompt.
- Data encrypted in transit: yes for HTTPS destinations; loopback Ollama is plain HTTP on the device.
- Users can request deletion: all data is local; uninstalling or clearing history removes it.

## Generative AI policy

- **Report outputs in the app:** implemented. Long-press an assistant message, then **Report response**. Reports stay on the device unless shared by the user. Confirm whether Play's current AI-generated content policy accepts a local report plus the system share sheet as the required reporting path, or expects a route to the developer.
- **AI disclosure (EU AI Act Article 50 style):** the chat footer reads "AI can make mistakes", the privacy policy has an AI-generated content section, and the empty chat states which model answers and whether it runs on the phone.
- **Model licenses:** the starter library shows the license reported by the Hugging Face Hub for each model (Apache-2.0, MIT, Gemma Terms of Use, Llama 3.2 Community License). Gemma and Llama terms carry use restrictions; the in-app dialog links to them.

## Large model downloads

Models are downloaded by the user after install, never bundled. Play Asset Delivery is not needed and has size limits that multi-gigabyte models exceed. Downloads are verified against a pinned size and SHA-256.

## Target SDK and device support

The app targets the Flutter default SDK. Confirm `targetSdk` meets the current Play requirement at submission time. The llama.cpp runtime ships `arm64-v8a` libraries; `armeabi-v7a` and x86_64 builds exist for older phones and emulators but are not performance-tested.

## Verified on hardware

See `docs/DEVICE_COMPATIBILITY.md` for measured speed on a Pixel 10. Nothing in this file has been submitted to Play or F-Droid.
