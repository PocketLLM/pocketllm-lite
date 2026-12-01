import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../design_system/design_system.dart';
import '../../../chat/domain/models/chat_message.dart';
import '../../../chat/presentation/widgets/chat_bubble.dart';
import '../providers/appearance_provider.dart';

class ThemePreset {
  final String name;
  final int userColor;
  final int aiColor;

  const ThemePreset({
    required this.name,
    required this.userColor,
    required this.aiColor,
  });
}

/// Unified Appearance & Themes screen combining the animated theme mode
/// switcher with live chat UI customization inside Liquid Glass surfaces.
class AppearanceThemesSettingsScreen extends ConsumerStatefulWidget {
  const AppearanceThemesSettingsScreen({super.key});

  @override
  ConsumerState<AppearanceThemesSettingsScreen> createState() =>
      _AppearanceThemesSettingsScreenState();
}

/// Route-compatible alias for `/settings/customization`.
class CustomizationScreen extends AppearanceThemesSettingsScreen {
  const CustomizationScreen({super.key});
}

class _AppearanceThemesSettingsScreenState
    extends ConsumerState<AppearanceThemesSettingsScreen> {
  static const List<ThemePreset> presets = [
    ThemePreset(
      name: 'Ocean Mist',
      userColor: 0xFFC7E7E5,
      aiColor: 0xFFEDF4F2,
    ),
    ThemePreset(
      name: 'Sage & Stone',
      userColor: 0xFFD5E5D5,
      aiColor: 0xFFF0F2EA,
    ),
    ThemePreset(
      name: 'Sandstone',
      userColor: 0xFFEBD6C5,
      aiColor: 0xFFF5EEE6,
    ),
    ThemePreset(
      name: 'Arctic Blue',
      userColor: 0xFFD3E5F3,
      aiColor: 0xFFEDF3F7,
    ),
    ThemePreset(
      name: 'Buttercream',
      userColor: 0xFFF1E3B9,
      aiColor: 0xFFF5F1E5,
    ),
    ThemePreset(
      name: 'Eucalyptus',
      userColor: 0xFFCCE5DB,
      aiColor: 0xFFEEF5F2,
    ),
    ThemePreset(
      name: 'Terracotta',
      userColor: 0xFFECCBC2,
      aiColor: 0xFFF7ECE9,
    ),
    ThemePreset(
      name: 'Warm Linen',
      userColor: 0xFFE4DDD3,
      aiColor: 0xFFF4F1EC,
    ),
    ThemePreset(
      name: 'Seafoam',
      userColor: 0xFFCDE6EE,
      aiColor: 0xFFEEF6F8,
    ),
    ThemePreset(
      name: 'Soft Graphite',
      userColor: 0xFFD6D9DF,
      aiColor: 0xFFEFF1F4,
    ),
  ];

  final List<ChatMessage> _previewMessages = [
    ChatMessage(
      role: 'user',
      content: 'Hey! How does the new design look?',
      timestamp: DateTime.now(),
    ),
    ChatMessage(
      role: 'assistant',
      content: 'Clean Liquid Glass with instant live preview.',
      timestamp: DateTime.now(),
    ),
  ];

  void _popScreen() {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      router?.go('/settings');
    }
  }

  LiquidGlassToggleStyle _monochromeToggleStyle(ColorScheme colors) =>
      LiquidGlassToggleStyle.compact.copyWith(
        activeColor: colors.onSurface,
        thumbColor: colors.surface,
        glyphOnColor: colors.surface,
      );

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final themeMode = ref.watch(themeProvider);
    final storage = ref.watch(storageServiceProvider);
    final haptic =
        storage.getSetting(AppConstants.hapticFeedbackKey, defaultValue: false);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final toggleStyle = _monochromeToggleStyle(colors);
    final hasCustomBubbleColors =
        appearance.userMsgColor != kThemeBubbleColor ||
            appearance.aiMsgColor != kThemeBubbleColor;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _popScreen();
      },
      child: Scaffold(
        backgroundColor: colors.surface,
        extendBodyBehindAppBar: true,
        appBar: LiquidGlassDetachedAppBar(
          title: 'Appearance & Themes',
          onBack: _popScreen,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Soft multi-spot neutral tonal backdrop so every Liquid Glass
            // container refracts light naturally without purple accents.
            IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.7, -0.65),
                        radius: 0.95,
                        colors: [
                          colors.surfaceContainerHighest.withValues(
                            alpha: isDark ? 0.42 : 0.72,
                          ),
                          colors.surface.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.85, 0.15),
                        radius: 1.0,
                        colors: [
                          colors.surfaceContainerHigh.withValues(
                            alpha: isDark ? 0.34 : 0.62,
                          ),
                          colors.surface.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                LiquidGlassDetachedAppBar.bodyInset(context) + 12,
                16,
                40,
              ),
              children: [
                // 1. Theme (title + Liquid Glass container with animated cards)
                _SectionTitle(title: 'Theme', colors: colors),
                const SizedBox(height: 12),
                GlassPanel(
                  radius: 26,
                  density: GlassDensity.regular,
                  shadow: true,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _DribbbleThemePicker(
                      selectedMode: themeMode,
                      onChanged: (mode, globalOrigin) {
                        if (mode == themeMode) return;
                        HapticFeedback.selectionClick();
                        void apply() =>
                            ref.read(themeProvider.notifier).setThemeMode(mode);
                        final scope = ThemeTransitionScope.maybeOf(context);
                        if (scope != null) {
                          scope.runTransition(
                            onApply: apply,
                            globalOrigin: globalOrigin,
                            variant: ThemeTransitionVariant.circle,
                            duration: const Duration(milliseconds: 450),
                          );
                        } else {
                          apply();
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 2. Live Preview (User & AI bubbles inside a Liquid Glass container)
                _buildLivePreview(context),
                const SizedBox(height: 26),

                // 3. Bubble Colors (10 Liquid Glass preset pills)
                Row(
                  children: [
                    Expanded(
                      child: _SectionTitle(
                        title: 'Bubble Colors',
                        colors: colors,
                      ),
                    ),
                    if (hasCustomBubbleColors)
                      GlassPanel(
                        radius: 999,
                        density: GlassDensity.thin,
                        shadow: false,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            notifier.applyPreset(
                              userColor: kThemeBubbleColor,
                              aiColor: kThemeBubbleColor,
                              radius: appearance.bubbleRadius,
                              fontSize: appearance.fontSize,
                            );
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            child: Text(
                              'Reset',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildPresetsList(appearance, notifier),
                const SizedBox(height: 26),

                // 4. Typography & Layout (Liquid Glass container + glass steppers)
                _SectionTitle(title: 'Typography & Layout', colors: colors),
                const SizedBox(height: 12),
                GlassPanel(
                  radius: 26,
                  density: GlassDensity.regular,
                  shadow: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Column(
                      children: [
                        _buildNumberStepper(
                          context,
                          label: 'Font Size',
                          value: appearance.fontSize,
                          min: 12,
                          max: 24,
                          suffix: 'sp',
                          onChanged: notifier.updateFontSize,
                        ),
                        const SizedBox(height: 14),
                        _buildNumberStepper(
                          context,
                          label: 'Bubble Radius',
                          value: appearance.bubbleRadius,
                          min: 4,
                          max: 40,
                          step: 4,
                          suffix: 'dp',
                          onChanged: notifier.updateBubbleRadius,
                        ),
                        const SizedBox(height: 14),
                        _buildNumberStepper(
                          context,
                          label: 'Padding',
                          value: appearance.chatPadding,
                          min: 8,
                          max: 24,
                          step: 2,
                          suffix: 'dp',
                          onChanged: notifier.updateChatPadding,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),

                // 5. Behavior (Liquid Glass container, zero divider lines)
                _SectionTitle(title: 'Behavior', colors: colors),
                const SizedBox(height: 12),
                GlassPanel(
                  radius: 26,
                  density: GlassDensity.regular,
                  shadow: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        LiquidGlassToggleListTile(
                          title: const Text('Haptic Feedback'),
                          style: toggleStyle,
                          value: haptic,
                          onChanged: (val) async {
                            if (val) HapticFeedback.lightImpact();
                            await storage.saveSetting(
                              AppConstants.hapticFeedbackKey,
                              val,
                            );
                            if (mounted) setState(() {});
                          },
                        ),
                        LiquidGlassToggleListTile(
                          title: const Text('Show Avatars'),
                          style: toggleStyle,
                          value: appearance.showAvatars,
                          onChanged: (val) {
                            HapticFeedback.lightImpact();
                            notifier.updateShowAvatars(val);
                          },
                        ),
                        ValueListenableBuilder<AppIconStyle>(
                          valueListenable: AppIconStyleSetting.notifier,
                          builder: (context, style, _) =>
                              LiquidGlassToggleListTile(
                            title: const Text('Animated icons'),
                            style: toggleStyle,
                            value: style == AppIconStyle.animated,
                            onChanged: (value) {
                              HapticFeedback.lightImpact();
                              AppIconStyleSetting.value = value
                                  ? AppIconStyle.animated
                                  : AppIconStyle.classic;
                              ref.read(storageServiceProvider).saveSetting(
                                    AppConstants.animatedIconsKey,
                                    value,
                                  );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberStepper(
    BuildContext context, {
    required String label,
    required double value,
    required double min,
    required double max,
    double step = 1.0,
    required String suffix,
    required Function(double) onChanged,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isMin = value <= min;
    final isMax = value >= max;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.onSurface,
            ),
          ),
        ),
        GlassPanel(
          radius: 999,
          density: GlassDensity.thin,
          shadow: true,
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _GlassStepperButton(
                  icon: AppIcons.remove,
                  enabled: !isMin,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onChanged(value - step);
                  },
                ),
                SizedBox(
                  width: 58,
                  child: Text(
                    '${value.toStringAsFixed(0)} $suffix',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: colors.onSurface,
                    ),
                  ),
                ),
                _GlassStepperButton(
                  icon: AppIcons.add,
                  enabled: !isMax,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onChanged(value + step);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLivePreview(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final previewTheme = theme.copyWith(
      colorScheme: colors.copyWith(
        primary: colors.onSurface,
        primaryContainer: colors.surfaceContainerHigh,
        onPrimaryContainer: colors.onSurface,
      ),
    );

    return GlassPanel(
      radius: 26,
      density: GlassDensity.thin,
      shadow: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Theme(
          data: previewTheme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final message in _previewMessages)
                ChatBubble(message: message),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPresetsList(
    AppearanceState appearance,
    AppearanceNotifier notifier,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: presets.map((preset) {
          final isSelected = appearance.userMsgColor == preset.userColor &&
              appearance.aiMsgColor == preset.aiColor;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Semantics(
              selected: isSelected,
              button: true,
              label: '${preset.name} preset',
              child: AnimatedScale(
                scale: isSelected ? 1.0 : 0.97,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: GlassPanel(
                  radius: 999,
                  density:
                      isSelected ? GlassDensity.thick : GlassDensity.regular,
                  shadow: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        notifier.applyPreset(
                          userColor: preset.userColor,
                          aiColor: preset.aiColor,
                          radius: appearance.bubbleRadius,
                          fontSize: appearance.fontSize,
                        );
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: isSelected
                              ? Border.all(color: colors.onSurface, width: 1.6)
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 28,
                              height: 18,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 0,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: Color(preset.userColor),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: colors.surface,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 10,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: Color(preset.aiColor),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: colors.surface,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              preset.name,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _GlassStepperButton extends StatelessWidget {
  const _GlassStepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final AppIconSpec icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GlassPanel(
      radius: 999,
      density: GlassDensity.regular,
      shadow: false,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: AppIcon(
                icon,
                size: 16,
                color: enabled
                    ? colors.onSurface
                    : colors.onSurfaceVariant.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.colors});

  final String title;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
              letterSpacing: -0.4,
            ),
      ),
    );
  }
}

/// Dribbble-inspired animated visual theme picker (Light, Dark, System) inside
/// the Theme Liquid Glass container.
class _DribbbleThemePicker extends StatelessWidget {
  const _DribbbleThemePicker({
    required this.selectedMode,
    required this.onChanged,
  });

  final ThemeMode selectedMode;
  final void Function(ThemeMode mode, Offset? globalOrigin) onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ThemePreviewOption(
            label: 'Light',
            mode: ThemeMode.light,
            isSelected: selectedMode == ThemeMode.light,
            onTap: (origin) => onChanged(ThemeMode.light, origin),
            preview: const _MiniWindowPreview(isDark: false),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ThemePreviewOption(
            label: 'Dark',
            mode: ThemeMode.dark,
            isSelected: selectedMode == ThemeMode.dark,
            onTap: (origin) => onChanged(ThemeMode.dark, origin),
            preview: const _MiniWindowPreview(isDark: true),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ThemePreviewOption(
            label: 'System',
            mode: ThemeMode.system,
            isSelected: selectedMode == ThemeMode.system,
            onTap: (origin) => onChanged(ThemeMode.system, origin),
            preview: const _SystemSplitPreview(),
          ),
        ),
      ],
    );
  }
}

class _ThemePreviewOption extends StatelessWidget {
  const _ThemePreviewOption({
    required this.label,
    required this.mode,
    required this.isSelected,
    required this.onTap,
    required this.preview,
  });

  final String label;
  final ThemeMode mode;
  final bool isSelected;
  final ValueChanged<Offset?> onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: Builder(
        builder: (optionContext) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final box = optionContext.findRenderObject() as RenderBox?;
            final origin = (box != null && box.hasSize)
                ? box.localToGlobal(box.size.center(Offset.zero))
                : null;
            onTap(origin);
          },
          child: AnimatedScale(
            scale: isSelected ? 1.0 : 0.96,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? colors.onSurface
                              : colors.outlineVariant,
                          width: isSelected ? 1.8 : 1.4,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: isSelected ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 220),
                        style: theme.textTheme.labelMedium!.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? colors.onSurface
                          : colors.outlineVariant.withValues(alpha: 0.45),
                      width: isSelected ? 1.8 : 1.0,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: colors.shadow.withValues(alpha: 0.14),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.2),
                    child: preview,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SystemSplitPreview extends StatelessWidget {
  const _SystemSplitPreview();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: _MiniWindowPreview(isDark: true)),
        Positioned.fill(
          child: ClipRect(
            clipper: _HalfWidthClipper(),
            child: const _MiniWindowPreview(isDark: false),
          ),
        ),
      ],
    );
  }
}

class _HalfWidthClipper extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width / 2, size.height);

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => false;
}

class _MiniWindowPreview extends StatelessWidget {
  const _MiniWindowPreview({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF141416) : const Color(0xFFF7F7F8);
    final surface = isDark ? const Color(0xFF222226) : const Color(0xFFFFFFFF);
    final skeleton = isDark ? const Color(0xFF34343A) : const Color(0xFFE4E4E7);
    final bubble = isDark ? const Color(0xFF3F3F46) : const Color(0xFF27272A);

    return ColoredBox(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _WindowDot(Color(0xFFFF5F56)),
                const SizedBox(width: 3),
                const _WindowDot(Color(0xFFFFBD2E)),
                const SizedBox(width: 3),
                const _WindowDot(Color(0xFF27C93F)),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: skeleton,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 44,
                height: 11,
                decoration: BoxDecoration(
                  color: bubble,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 4,
                      decoration: BoxDecoration(
                        color: skeleton,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 34,
                      height: 4,
                      decoration: BoxDecoration(
                        color: skeleton,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindowDot extends StatelessWidget {
  const _WindowDot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: 4,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
