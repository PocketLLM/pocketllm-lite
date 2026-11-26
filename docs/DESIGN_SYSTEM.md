# PocketLLM Lite design system

One import gives you everything that makes the app look the same:

```dart
import 'package:pocketllm_lite/design_system/design_system.dart';
```

A **living gallery** with every token, component, icon and a list that opens every page is in the app: **Settings, About, Design system** (route `/settings/design-system`). Change a token or component and the gallery shows the result at once.

## Change it in one place

| To change... | Edit | What follows |
| --- | --- | --- |
| An icon (Material or animated) | `lib/design_system/icons/app_icons.dart` | Every place that draws that icon |
| Whether icons animate at all | Settings, Customization, Animated icons (or `AppIconStyleSetting`) | Every `AppIcon` |
| Corner radii | `lib/design_system/tokens/app_radii.dart` | Components and the global theme |
| Spacing scale, touch target, icon sizes | `tokens/app_spacing.dart`, `tokens/app_sizes.dart` | Components that use the tokens |
| Motion durations and curves | `lib/core/theme/app_motion.dart` | Anything using `AppMotion` |
| Colours | `ColorScheme.fromSeed` in `lib/core/theme/app_theme.dart` (seed `#6750A4`) | Everything. No hard-coded colours anywhere |
| A notice, card, row or chip | The matching file in `components/` | Every screen using it |
| Chat bubble colours | Default follows the theme (`primaryContainer`, `surfaceContainerHigh`); users can override in Customization | Chat |

## Folder layout

```
lib/design_system/
  design_system.dart        one import for everything below
  tokens/                   AppRadii, AppSpacing, AppSizes (AppMotion is in core/theme)
  icons/                    AppIconSpec, AppIcon, AppIcons (the list of every icon)
  components/               banner, card, group + list tile, chip, icon button,
                            progress card, loading/error views, sheets and dialogs,
                            entrance animation, page frame
  pages/app_pages.dart      index of every screen (a test keeps it in sync with the router)
  gallery/                  the living style guide screen
lib/core/widgets/           original shared widgets (M3AppBar, M3Avatar, M3EmptyState,
                            M3SectionHeader) and the PulsoIcon engine
lib/features/<feature>/     the screens themselves
```

## Components

| Component | File | Use for |
| --- | --- | --- |
| AppIcon, AppIcons, AppIconSpec | `icons/` | The one way to draw an icon. `AppIcons` lists every icon; each has a Material icon and optionally an animated PulsoIcon key. |
| AppBanner | `components/app_banner.dart` | Info, success, warning and error notices. |
| AppCard | `components/app_card.dart` | Filled, outlined or tonal card. |
| AppGroup + AppListTile | `components/app_group.dart, app_list_tile.dart` | Settings-style grouped rows with a tonal icon circle. |
| AppInfoChip | `components/app_chip.dart` | Small read-only label with an icon. |
| AppIconButton | `components/app_icon_button.dart` | 48 dp icon button, always labelled, icon plays on press. |
| AppProgressCard | `components/app_states.dart` | Download or import progress with cancel. |
| AppLoadingView, AppErrorView | `components/app_states.dart` | Loading and error screens. |
| showAppSheet, showAppConfirm | `components/app_overlays.dart` | Standard bottom sheet and confirm dialog. |
| AppEntrance | `components/app_entrance.dart` | Staggered fade-and-lift entrance; instant under reduced motion. |
| AppPage | `components/app_page.dart` | Standard screen frame: app bar with back button, safe area. |
| M3AppBar, M3Avatar, M3EmptyState, M3SectionHeader | `core/widgets/` | Original shared widgets, re-exported by the design system. |
| PulsoIcon, PulsoIconController | `core/widgets/pulso/` | Animated icon engine (data from PulsoIcon, ISC licence). |

## Rules

- Colours come from `Theme.of(context).colorScheme`. No `Colors.*` and no `Color(0xFF...)` in feature code.
- Draw icons with `AppIcon(AppIcons.something)`, not `Icon(Icons.something)`. Add a new icon to `app_icons.dart` first.
- Use `AppIconButton` for icon buttons (48 dp, labelled). Every tappable thing needs a text label or tooltip.
- Start a new screen from `AppPage`. Use `AppGroup` with `AppListTile` for settings-style lists, `AppBanner` for notices, `AppCard` for cards.
- Respect reduced motion: `AppEntrance` and `PulsoIcon` already do.
- Input fields use radius 28, minimum height 48.

## Every page

Kept in `lib/design_system/pages/app_pages.dart`. `test/design_system/design_system_test.dart` fails if a route is added to the router and not listed here.

| Page | Route | Group | What it does |
| --- | --- | --- | --- |
| Splash | `/splash` | Start | Logo while storage opens, then routes to onboarding or chat. |
| Onboarding | `/onboarding` | Start | Four steps ending in first-model setup. |
| Chat | `/chat` | Chat | Messages, composer, model chip, overflow menu. |
| Voice conversation | `/voice` | Chat | Hands-free listen, think, speak loop. |
| Share to PocketLLM | `/share` | Chat | Review shared text or files, then summarize, ask or save. |
| Model browser | `/model-browser` | Models | Hugging Face GGUF search. |
| Model detail | `/model-detail` | Models | One model: files, license, download. |
| Model Store | `/settings/model-catalog` | Models | Starter library, Cactus catalog, installed models. |
| Local models | `/settings/local-models` | Models | Installed files, import, load and unload. |
| Model help | `/settings/model-help` | Models | Which runtime to use for which model. |
| Model comparison | `/settings/model-comparison` | Models | Same prompt to two models side by side. |
| Benchmark | `/settings/benchmark` | Models | Measure speed on this phone; copy a compatibility report. |
| Document manager | `/document-manager` | Knowledge | Knowledge base documents, import, retrieval mode. |
| Memory inspector | `/settings/memory-inspector` | Knowledge | See and delete what the app remembers. |
| Audio transcription | `/settings/audio-transcription` | Knowledge | Record or upload audio, transcribe on-device. |
| Settings | `/settings` | Settings | Top-level settings list. |
| Customization | `/settings/customization` | Settings | Bubble colours, text size, icons, background. |
| Privacy and network | `/settings/privacy-network` | Settings | Strict Offline Mode, audit log, providers, server. |
| Profile | `/settings/profile` | Settings | Name, bio and avatar. |
| Personas | `/settings/personas` | Settings | Manage personas. |
| Prompts | `/settings/prompts` | Settings | Saved prompts. |
| Templates | `/settings/templates` | Settings | Message templates. |
| Prompt lab | `/settings/prompt-lab` | Settings | Try and improve prompts. |
| Skills | `/settings/skills` | Settings | Skill packs: browse, import, export. |
| Notes | `/settings/notes` | Settings | Notes created by tools. |
| Tags | `/settings/tags` | Settings | Chat tags. |
| Starred messages | `/settings/starred-messages` | Settings | Messages you starred. |
| Media gallery | `/settings/media-gallery` | Settings | Images from chats. |
| Statistics | `/settings/statistics` | Settings | Usage numbers kept on the device. |
| Activity log | `/settings/activity-log` | Settings | Local record of exports and changes. |
| Error log | `/settings/error-log` | Settings | Local error records. |
| Documentation | `/settings/docs` | Settings | In-app setup guide. |
| Design system | `/settings/design-system` | Settings | This gallery: tokens, components, icons, every page. |

## What is not centralised yet

Many older screens still build their own rows and cards with raw `ListTile` and `Container`. They already pick up icons, colours and radii from the theme, but moving them onto `AppGroup`, `AppListTile` and `AppCard` is the next step once the new visual direction is chosen.
