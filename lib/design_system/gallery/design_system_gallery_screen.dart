import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../components/agent_orb.dart';
import '../components/app_banner.dart';
import '../components/app_card.dart';
import '../components/app_chip.dart';
import '../components/app_entrance.dart';
import '../components/app_group.dart';
import '../components/app_icon_button.dart';
import '../components/app_list_tile.dart';
import '../components/app_nav_tile.dart';
import '../components/app_overlays.dart';
import '../components/app_page.dart';
import '../components/app_pill_button.dart';
import '../components/app_promo_card.dart';
import '../components/app_section_label.dart';
import '../components/aurora_background.dart';
import '../components/orbit_hero.dart';
import '../components/app_states.dart';
import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../icons/app_icons.dart';
import '../pages/app_pages.dart';
import '../tokens/app_radii.dart';
import '../tokens/app_spacing.dart';
import '../../core/widgets/liquid_glass_toggle/liquid_glass_toggle.dart';
import '../../core/widgets/m3_empty_state.dart';
import '../../core/widgets/m3_section_header.dart';
import '../../core/widgets/pulso/pulso_icon.dart';

/// Living style guide: every token, shared component and icon, plus a list
/// that opens any screen. Change a token or component and this page shows the
/// result at once, which is how the look of the whole app is reviewed.
class DesignSystemGalleryScreen extends StatelessWidget {
  const DesignSystemGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: AppPage(
        title: 'Design system',
        subtitle: 'Tokens, components, icons and every page',
        body: Column(
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Pages'),
                Tab(text: 'Components'),
                Tab(text: 'Icons'),
                Tab(text: 'Tokens'),
              ],
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _PagesTab(),
                  _ComponentsTab(),
                  _IconsTab(),
                  _TokensTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PagesTab extends StatelessWidget {
  const _PagesTab();

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<AppPageInfo>>{};
    for (final page in appPages) {
      groups.putIfAbsent(page.group, () => []).add(page);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        for (final entry in groups.entries) ...[
          M3SectionHeader(title: '${entry.key} (${entry.value.length})'),
          AppGroup(
            children: [
              for (final page in entry.value)
                AppListTile(
                  title: page.title,
                  subtitle: '${page.route}\n${page.summary}',
                  enabled: !page.needsArguments,
                  onTap: page.needsArguments
                      ? null
                      : () => context.push(page.route),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ComponentsTab extends StatelessWidget {
  const _ComponentsTab();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const M3SectionHeader(title: 'AppBanner', padding: EdgeInsets.zero),
        AppSpacing.gapSm,
        const AppBanner(message: 'Information the person may want to know.'),
        AppSpacing.gapSm,
        const AppBanner(
          kind: AppBannerKind.success,
          title: 'Model is ready',
          message: 'It is installed and set as your default.',
        ),
        AppSpacing.gapSm,
        const AppBanner(
          kind: AppBannerKind.warning,
          message: 'Your phone is getting warm.',
        ),
        AppSpacing.gapSm,
        AppBanner(
          kind: AppBannerKind.error,
          message: 'The download did not finish.',
          action: TextButton(onPressed: () {}, child: const Text('Retry')),
        ),
        const M3SectionHeader(
            title: 'AppCard', padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        const AppCard(child: Text('Filled card')),
        AppSpacing.gapSm,
        const AppCard(outlined: true, child: Text('Outlined card')),
        AppSpacing.gapSm,
        AppCard(
          color: colors.primaryContainer,
          child: Text(
            'Tonal card',
            style: TextStyle(color: colors.onPrimaryContainer),
          ),
        ),
        const M3SectionHeader(
            title: 'AppListTile in AppGroup',
            padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        AppGroup(
          margin: EdgeInsets.zero,
          children: [
            AppListTile(
              title: 'Model Store',
              subtitle: 'Download and manage models',
              icon: AppIcons.storage,
              onTap: () {},
            ),
            AppListTile(
              title: 'Privacy',
              icon: AppIcons.lock,
              onTap: () {},
            ),
            AppListTile(
              title: 'Delete all chats',
              icon: AppIcons.deleteOutlineRounded,
              destructive: true,
              onTap: () {},
            ),
          ],
        ),
        const M3SectionHeader(
            title: 'AppInfoChip', padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        const Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppInfoChip(
              label: 'On this phone',
              icon: AppIcons.phoneAndroid,
              tone: AppChipTone.accent,
            ),
            AppInfoChip(label: 'Qwen3 0.6B', icon: AppIcons.memory),
          ],
        ),
        const M3SectionHeader(
            title: 'AppIconButton', padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        Row(
          children: [
            AppIconButton(
              icon: AppIcons.send,
              tooltip: 'Send',
              onPressed: () {},
            ),
            AppIconButton(
              icon: AppIcons.send,
              tooltip: 'Send (filled)',
              filled: true,
              onPressed: () {},
            ),
            const AppIconButton(
              icon: AppIcons.send,
              tooltip: 'Send (disabled)',
              onPressed: null,
            ),
          ],
        ),
        const M3SectionHeader(
            title: 'AppProgressCard', padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        AppProgressCard(
          title: 'Downloading Qwen3 0.6B',
          status: 'Downloading · 42% · 160 of 378 MB',
          progress: 0.42,
          onCancel: () {},
        ),
        const M3SectionHeader(
            title: 'AppEntrance', padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        const AppEntrance(
          index: 1,
          child: AppCard(
              child: Text('Fades and lifts in; instant under reduced motion.')),
        ),
        const M3SectionHeader(
            title: 'Dialogs and sheets', padding: EdgeInsets.only(top: 24)),
        AppSpacing.gapSm,
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            FilledButton.tonal(
              onPressed: () => showAppConfirm(
                context: context,
                title: 'Delete this chat?',
                message: 'This cannot be undone.',
                confirmLabel: 'Delete',
                destructive: true,
                icon: AppIcons.deleteOutlineRounded,
              ),
              child: const Text('Confirm dialog'),
            ),
            FilledButton.tonal(
              onPressed: () => showAppSheet<void>(
                context: context,
                builder: (_) => const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.lg),
                  child: Text('Standard bottom sheet'),
                ),
              ),
              child: const Text('Bottom sheet'),
            ),
          ],
        ),
        const M3SectionHeader(
            title: 'Empty, loading and error views',
            padding: EdgeInsets.only(top: 24)),
        SizedBox(
          height: 260,
          child: M3EmptyState(
            icon: Icons.inbox_outlined,
            title: 'Nothing here yet',
            description: 'M3EmptyState shows this when a list is empty.',
          ),
        ),
        const M3SectionHeader(
          title: 'AgentOrb (every state and look)',
          padding: EdgeInsets.zero,
        ),
        const _AgentOrbGrid(),
        const SizedBox(height: 24),
        const M3SectionHeader(title: 'OrbitHero', padding: EdgeInsets.zero),
        const Center(
          child: OrbitHero(
            size: 240,
            inner: [AppIcons.lock, AppIcons.mic, AppIcons.image],
            outer: [
              AppIcons.libraryBooks,
              AppIcons.tools,
              AppIcons.shieldRounded,
              AppIcons.forumOutlined,
            ],
          ),
        ),
        const M3SectionHeader(
          title: 'AuroraBackground',
          padding: EdgeInsets.zero,
        ),
        const SizedBox(
          height: 140,
          child: ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(AppRadii.xl)),
            child: AuroraBackground(
              child: Center(child: Text('Soft colour behind content')),
            ),
          ),
        ),
        const M3SectionHeader(title: 'AppPromoCard', padding: EdgeInsets.zero),
        AppSpacing.gapSm,
        AppPromoCard(
          margin: EdgeInsets.zero,
          title: 'Get a model',
          message: 'Download a checked model and chat offline.',
          actionLabel: 'Browse',
          onAction: () {},
        ),
        const M3SectionHeader(
          title: 'AppSectionLabel, AppGroup, AppNavTile',
          padding: EdgeInsets.zero,
        ),
        const AppSectionLabel('General'),
        AppGroup(
          margin: EdgeInsets.zero,
          color: colors.surfaceContainerLowest,
          children: [
            AppNavTile(
              title: 'Appearance',
              subtitle: 'Light or dark and colours',
              icon: AppIcons.paletteOutlined,
              onTap: () {},
            ),
            AppNavTile(
              title: 'Privacy',
              icon: AppIcons.shieldRounded,
              onTap: () {},
            ),
          ],
        ),
        const M3SectionHeader(title: 'AppPillButton', padding: EdgeInsets.zero),
        AppSpacing.gapSm,
        AppPillButton(label: 'Get started', onPressed: () {}),
        AppSpacing.gapSm,
        AppPillButton.light(label: 'Maybe later', onPressed: () {}),
        const SizedBox(height: 140, child: AppLoadingView(label: 'Loading')),
        SizedBox(
          height: 220,
          child: AppErrorView(
              message: 'The list could not be loaded.', onRetry: () {}),
        ),
      ],
    );
  }
}

class _IconsTab extends StatefulWidget {
  const _IconsTab();

  @override
  State<_IconsTab> createState() => _IconsTabState();
}

class _IconsTabState extends State<_IconsTab> {
  @override
  Widget build(BuildContext context) {
    final entries = _allIcons();
    final colors = Theme.of(context).colorScheme;
    return ValueListenableBuilder<AppIconStyle>(
      valueListenable: AppIconStyleSetting.notifier,
      builder: (context, style, _) => Column(
        children: [
          LiquidGlassToggleListTile(
            title: const Text('Animated icons'),
            subtitle: Text(
              '${entries.where((e) => e.$2.pulso != null).length} of '
              '${entries.length} icons have a motion. Tap one to play it.',
            ),
            value: style == AppIconStyle.animated,
            onChanged: (value) => AppIconStyleSetting.value =
                value ? AppIconStyle.animated : AppIconStyle.classic,
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 104,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                childAspectRatio: 0.85,
              ),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final (name, spec) = entries[index];
                return _IconCell(name: name, spec: spec, colors: colors);
              },
            ),
          ),
        ],
      ),
    );
  }

  List<(String, AppIconSpec)> _allIcons() => AppIcons.catalog;
}

class _IconCell extends StatefulWidget {
  const _IconCell(
      {required this.name, required this.spec, required this.colors});

  final String name;
  final AppIconSpec spec;
  final ColorScheme colors;

  @override
  State<_IconCell> createState() => _IconCellState();
}

class _IconCellState extends State<_IconCell> {
  final _controller = PulsoIconController();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadii.mdAll,
      onTap: _controller.play,
      child: Container(
        decoration: BoxDecoration(
          color: widget.colors.surfaceContainerHigh,
          borderRadius: AppRadii.mdAll,
        ),
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(
              widget.spec,
              size: 28,
              color: widget.colors.onSurface,
              pulsoController: _controller,
            ),
            AppSpacing.gapSm,
            Text(
              widget.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TokensTab extends StatelessWidget {
  const _TokensTab();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final roles = <(String, Color, Color)>[
      ('primary', colors.primary, colors.onPrimary),
      ('primaryContainer', colors.primaryContainer, colors.onPrimaryContainer),
      (
        'secondaryContainer',
        colors.secondaryContainer,
        colors.onSecondaryContainer
      ),
      (
        'tertiaryContainer',
        colors.tertiaryContainer,
        colors.onTertiaryContainer
      ),
      ('errorContainer', colors.errorContainer, colors.onErrorContainer),
      ('surface', colors.surface, colors.onSurface),
      ('surfaceContainerHigh', colors.surfaceContainerHigh, colors.onSurface),
      (
        'surfaceContainerHighest',
        colors.surfaceContainerHighest,
        colors.onSurface
      ),
      ('inverseSurface', colors.inverseSurface, colors.onInverseSurface),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Colour roles', style: text.titleMedium),
        AppSpacing.gapSm,
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (name, bg, fg) in roles)
              Container(
                width: 150,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadii.mdAll,
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Text(name, style: text.labelMedium?.copyWith(color: fg)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Typography', style: text.titleMedium),
        AppSpacing.gapSm,
        for (final (name, style) in [
          ('headlineMedium', text.headlineMedium),
          ('titleLarge', text.titleLarge),
          ('titleMedium', text.titleMedium),
          ('bodyLarge', text.bodyLarge),
          ('bodyMedium', text.bodyMedium),
          ('labelMedium', text.labelMedium),
          ('bodySmall', text.bodySmall),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text('$name  The quick brown fox', style: style),
          ),
        const SizedBox(height: AppSpacing.xl),
        Text('Radii', style: text.titleMedium),
        AppSpacing.gapSm,
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final (name, value) in [
              ('sm', AppRadii.sm),
              ('md', AppRadii.md),
              ('lg', AppRadii.lg),
              ('xl', AppRadii.xl),
              ('xxl', AppRadii.xxl),
            ])
              Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(value),
                    ),
                  ),
                  Text('$name ${value.toInt()}', style: text.labelSmall),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Spacing', style: text.titleMedium),
        AppSpacing.gapSm,
        for (final (name, value) in [
          ('xs', AppSpacing.xs),
          ('sm', AppSpacing.sm),
          ('md', AppSpacing.md),
          ('lg', AppSpacing.lg),
          ('xl', AppSpacing.xl),
          ('xxl', AppSpacing.xxl),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                SizedBox(
                    width: 56,
                    child:
                        Text('$name ${value.toInt()}', style: text.labelSmall)),
                Container(width: value * 4, height: 12, color: colors.primary),
              ],
            ),
          ),
      ],
    );
  }
}

/// Every agent orb state and look, like the reference demo.
class _AgentOrbGrid extends StatelessWidget {
  const _AgentOrbGrid();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final looks = [
      for (final entry in agentOrbVariants.entries)
        for (final variant in entry.value) (entry.key, variant),
    ];
    return Wrap(
      spacing: 18,
      runSpacing: 20,
      alignment: WrapAlignment.center,
      children: [
        for (final (state, variant) in looks)
          SizedBox(
            width: 84,
            child: Column(
              children: [
                AgentOrb(state: state, variant: variant, size: 48),
                const SizedBox(height: 8),
                Text(
                  variant == AgentOrbVariant.standard
                      ? state.name
                      : '${state.name} · ${variant.name}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
