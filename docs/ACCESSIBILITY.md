# Accessibility

What is checked automatically, what is not, and how to add to it.

## Checked by tests (`test/accessibility/`)

Flutter's own guidelines run on shared components and key widgets, in light and dark themes, at normal and 150% text size, on a 360 x 640 screen:

- **Tap target size** (Android guideline, 48 x 48 dp).
- **Labelled tap targets**: every tappable thing has a name a screen reader can say.
- **Text contrast** (WCAG 4.5:1 for normal text).

Covered today: status banners, the empty state, source chips and their sheet's trigger, the model picker, and the tool-permission dialog. Other tests also run widgets at large text scale on a small screen to catch overflow (tool confirmation, model prerequisite dialog, chat top bar, first-model setup page, notes screen).

To cover a new widget, add it to `_surfaces` in `test/accessibility/accessibility_guidelines_test.dart`.

## Built in

- The thermal notice and other banners are announced as live regions (`AppBanner(liveRegion: true)`).
- Animated icons respect Android's "remove animations" setting and the in-app "Animated icons" switch.
- Source chips have a spoken label ("Source 1: report.pdf, p. 3. Opens the passage.").
- Colours come from the Material 3 theme, so the high-contrast and dynamic-colour themes follow the system.

## Not checked

- **No TalkBack session has been run on a device.** The tests prove labels and sizes exist, not that the reading order and wording make sense when spoken. A person using TalkBack should walk through chat, model download, settings and voice mode before this is claimed as accessible.
- Whole screens (settings, onboarding, model library) are not yet run through the guidelines because they need the app's storage and providers; only shared components and standalone widgets are.
- Switch Access, Voice Access and external keyboard navigation are untested.
- Right-to-left layouts are untested (no right-to-left language is shipped).
