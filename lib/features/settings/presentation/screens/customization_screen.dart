import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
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
  final Color backgroundColor;
  final String note;

  const ThemePreset({
    required this.name,
    required this.userColor,
    required this.aiColor,
    required this.backgroundColor,
    required this.note,
  });
}

class _ColorOption {
  final Color color;
  final String name;
  const _ColorOption(this.color, this.name);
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
      name: 'Monochrome',
      userColor: 0xFF1F2937,
      aiColor: 0xFFE5E7EB,
      backgroundColor: Color(0xFFFFFFFF),
      note: 'Minimal & crisp',
    ),
    ThemePreset(
      name: 'Classic Sky',
      userColor: 0xFF0284C7,
      aiColor: 0xFFE0F2FE,
      backgroundColor: Color(0xFFF8FAFC),
      note: 'Clean & airy',
    ),
    ThemePreset(
      name: 'Forest Whisper',
      userColor: 0xFF059669,
      aiColor: 0xFFD1FAE5,
      backgroundColor: Color(0xFFF0FDF4),
      note: 'Calm & natural',
    ),
    ThemePreset(
      name: 'Ocean Teal',
      userColor: 0xFF0D9488,
      aiColor: 0xFFCCFBF1,
      backgroundColor: Color(0xFFF0FDFA),
      note: 'Fresh & modern',
    ),
    ThemePreset(
      name: 'Warm Amber',
      userColor: 0xFFD97706,
      aiColor: 0xFFFEF3C7,
      backgroundColor: Color(0xFFFFFBEB),
      note: 'Warm & cozy',
    ),
    ThemePreset(
      name: 'Coral Rose',
      userColor: 0xFFE11D48,
      aiColor: 0xFFFFE4E6,
      backgroundColor: Color(0xFFFFF1F2),
      note: 'Playful & bold',
    ),
    ThemePreset(
      name: 'Midnight Slate',
      userColor: 0xFF334155,
      aiColor: 0xFF1E293B,
      backgroundColor: Color(0xFF0F172A),
      note: 'Sleek dark',
    ),
  ];

  static const List<_ColorOption> recommendedSwatches = [
    _ColorOption(Color(0xFF1F2937), 'Charcoal'),
    _ColorOption(Color(0xFF475569), 'Slate'),
    _ColorOption(Color(0xFF0EA5E9), 'Sky Blue'),
    _ColorOption(Color(0xFF06B6D4), 'Cyan'),
    _ColorOption(Color(0xFF0D9488), 'Teal'),
    _ColorOption(Color(0xFF10B981), 'Emerald'),
    _ColorOption(Color(0xFFF59E0B), 'Amber'),
    _ColorOption(Color(0xFFF97316), 'Coral'),
    _ColorOption(Color(0xFFF43F5E), 'Rose'),
    _ColorOption(Color(0xFFEC4899), 'Pink'),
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
            // Neutral ambient wash so Liquid Glass panels refract softly without
            // introducing purple accent bleed.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.55),
                    radius: 1.15,
                    colors: [
                      colors.surfaceContainerHighest.withValues(
                        alpha: isDark ? 0.34 : 0.65,
                      ),
                      colors.surfaceContainerHigh.withValues(
                        alpha: isDark ? 0.18 : 0.38,
                      ),
                      colors.surface.withValues(alpha: 0),
                    ],
                  ),
                ),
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
                // 1. Dribbble-inspired Animated Theme Mode Card
                _DribbbleThemePickerCard(
                  selectedMode: themeMode,
                  onChanged: (mode) {
                    HapticFeedback.selectionClick();
                    ref.read(themeProvider.notifier).setThemeMode(mode);
                  },
                ),
                const SizedBox(height: 20),

                // 2. Live Chat Preview
                _buildLivePreview(context, appearance),
                const SizedBox(height: 24),

                // 3. Theme Presets
                _SectionTitle(title: 'Chat Presets', colors: colors),
                const SizedBox(height: 12),
                _buildPresetsList(appearance, notifier),
                const SizedBox(height: 24),

                // 4. Typography & Layout
                _SectionTitle(title: 'Typography & Layout', colors: colors),
                const SizedBox(height: 12),
                _GlassSectionCard(
                  padding: const EdgeInsets.all(16),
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
                      Divider(
                        height: 24,
                        color: colors.outlineVariant.withValues(alpha: 0.45),
                      ),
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
                      Divider(
                        height: 24,
                        color: colors.outlineVariant.withValues(alpha: 0.45),
                      ),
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
                const SizedBox(height: 24),

                // 5. Message Colors
                _SectionTitle(title: 'Message Colors', colors: colors),
                const SizedBox(height: 12),
                _GlassSectionCard(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ColorRowHeader(
                        label: 'User Bubble',
                        isCustom: appearance.userMsgColor != kThemeBubbleColor,
                        onReset: () {
                          HapticFeedback.selectionClick();
                          notifier.updateUserMsgColor(kThemeBubbleColor);
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildColorPickerSection(
                        context,
                        resolveBubbleColor(
                          appearance.userMsgColor,
                          colors.onSurface,
                        ),
                        (c) => notifier.updateUserMsgColor(c.toARGB32()),
                      ),
                      const SizedBox(height: 18),
                      _ColorRowHeader(
                        label: 'AI Bubble',
                        isCustom: appearance.aiMsgColor != kThemeBubbleColor,
                        onReset: () {
                          HapticFeedback.selectionClick();
                          notifier.updateAiMsgColor(kThemeBubbleColor);
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildColorPickerSection(
                        context,
                        resolveBubbleColor(
                          appearance.aiMsgColor,
                          colors.surfaceContainerHigh,
                        ),
                        (c) => notifier.updateAiMsgColor(c.toARGB32()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 6. Behavior & Background
                _SectionTitle(title: 'Behavior & Background', colors: colors),
                const SizedBox(height: 12),
                _GlassSectionCard(
                  child: Column(
                    children: [
                      LiquidGlassToggleListTile(
                        title: const Text('Haptic Feedback'),
                        subtitle: const Text(
                          'Subtle haptic sensations on touch interaction',
                        ),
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
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: colors.outlineVariant.withValues(alpha: 0.45),
                      ),
                      LiquidGlassToggleListTile(
                        title: const Text('Show Avatars'),
                        subtitle: const Text(
                          'Display sender icons next to messages',
                        ),
                        style: toggleStyle,
                        value: appearance.showAvatars,
                        onChanged: (val) {
                          HapticFeedback.lightImpact();
                          notifier.updateShowAvatars(val);
                        },
                      ),
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: colors.outlineVariant.withValues(alpha: 0.45),
                      ),
                      ValueListenableBuilder<AppIconStyle>(
                        valueListenable: AppIconStyleSetting.notifier,
                        builder: (context, style, _) =>
                            LiquidGlassToggleListTile(
                          title: const Text('Animated icons'),
                          subtitle: const Text(
                            'Icons move when you tap them. Turn off for plain icons '
                            'that use a little less power.',
                          ),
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
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: colors.outlineVariant.withValues(alpha: 0.45),
                      ),
                      ListTile(
                        title: const Text('Chat Background'),
                        subtitle: const Text(
                          'Tap to set a custom background color',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (appearance.customBgColor != null)
                              IconButton(
                                tooltip: 'Reset chat background',
                                icon: AppIcon(
                                  AppIcons.close,
                                  size: 16,
                                  color: colors.onSurfaceVariant,
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  notifier.updateCustomBgColor(null);
                                },
                              ),
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: appearance.customBgColor != null
                                    ? Color(appearance.customBgColor!)
                                    : colors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: colors.outline),
                              ),
                              child: appearance.customBgColor == null
                                  ? AppIcon(
                                      AppIcons.close,
                                      size: 13,
                                      color: colors.onSurfaceVariant,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                        onTap: () {
                          _showFullColorPicker(
                            context,
                            appearance.customBgColor != null
                                ? Color(appearance.customBgColor!)
                                : colors.surface,
                            (c) => notifier.updateCustomBgColor(c.toARGB32()),
                          );
                        },
                      ),
                    ],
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
            ),
          ),
        ),
        GlassPanel(
          radius: 999,
          density: GlassDensity.thin,
          shadow: false,
          child: SizedBox(
            height: 38,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const AppIcon(AppIcons.remove, size: 17),
                  onPressed: isMin
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onChanged(value - step);
                        },
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  visualDensity: VisualDensity.compact,
                  color: colors.onSurface,
                ),
                Container(
                  width: 1,
                  height: 18,
                  color: colors.outlineVariant.withValues(alpha: 0.6),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '${value.toStringAsFixed(0)} $suffix',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 18,
                  color: colors.outlineVariant.withValues(alpha: 0.6),
                ),
                IconButton(
                  icon: const AppIcon(AppIcons.add, size: 17),
                  onPressed: isMax
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          onChanged(value + step);
                        },
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  visualDensity: VisualDensity.compact,
                  color: colors.onSurface,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLivePreview(BuildContext context, AppearanceState appearance) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final customBg = appearance.customBgColor != null
        ? Color(appearance.customBgColor!)
        : null;

    // Neutral monochrome fallback scheme inside preview when no custom user
    // bubble color is selected, avoiding purple primaryContainer bleed.
    final previewTheme = theme.copyWith(
      colorScheme: colors.copyWith(
        primary: colors.onSurface,
        primaryContainer: colors.surfaceContainerHigh,
        onPrimaryContainer: colors.onSurface,
      ),
    );

    return GlassPanel(
      radius: 24,
      density: GlassDensity.thin,
      shadow: true,
      child: Container(
        height: 236,
        color: customBg,
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.arrowBack,
                        size: 18,
                        color: colors.onSurface,
                      ),
                      const SizedBox(width: 10),
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: colors.surfaceContainerHigh,
                        child: Text(
                          'AI',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Assistant',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.35),
                ),
                Expanded(
                  child: Theme(
                    data: previewTheme,
                    child: ListView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      itemCount: _previewMessages.length,
                      itemBuilder: (context, index) {
                        return ChatBubble(message: _previewMessages[index]);
                      },
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: GlassPanel(
                radius: 999,
                density: GlassDensity.regular,
                shadow: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        AppIcons.visibility,
                        size: 13,
                        color: colors.onSurface,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Live Preview',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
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
      child: Row(
        children: presets.map((preset) {
          final isSelected = appearance.userMsgColor == preset.userColor &&
              appearance.aiMsgColor == preset.aiColor;

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Semantics(
              selected: isSelected,
              button: true,
              label: '${preset.name} theme',
              child: AnimatedScale(
                scale: isSelected ? 1.0 : 0.98,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: GlassPanel(
                  radius: 18,
                  density:
                      isSelected ? GlassDensity.regular : GlassDensity.thin,
                  shadow: isSelected,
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
                      borderRadius: BorderRadius.circular(18),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: 126,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected
                                ? colors.onSurface
                                : colors.outlineVariant.withValues(alpha: 0.3),
                            width: isSelected ? 1.6 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 30,
                              height: 16,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 0,
                                    child: CircleAvatar(
                                      backgroundColor: Color(preset.userColor),
                                      radius: 8,
                                    ),
                                  ),
                                  Positioned(
                                    left: 12,
                                    child: CircleAvatar(
                                      backgroundColor: Color(preset.aiColor),
                                      radius: 8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              preset.name,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              preset.note,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10.5,
                                color: colors.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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

  Widget _buildColorPickerSection(
    BuildContext context,
    Color currentColor,
    Function(Color) onColorChanged,
  ) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Semantics(
            label: 'Pick custom color',
            button: true,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const SweepGradient(
                    colors: [
                      Color(0xFFEF4444),
                      Color(0xFFF59E0B),
                      Color(0xFF10B981),
                      Color(0xFF0EA5E9),
                      Color(0xFFEC4899),
                      Color(0xFFEF4444),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: InkWell(
                  onTap: () => _showFullColorPicker(
                    context,
                    currentColor,
                    onColorChanged,
                  ),
                  customBorder: const CircleBorder(),
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: AppIcon(
                      AppIcons.colorizeOutlined,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          ...recommendedSwatches.map((option) {
            final isSelected =
                currentColor.toARGB32() == option.color.toARGB32();

            return Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Semantics(
                label: '${option.name} color',
                selected: isSelected,
                button: true,
                child: Material(
                  color: option.color,
                  shape: const CircleBorder(),
                  elevation: isSelected ? 3 : 0,
                  shadowColor: option.color.withValues(alpha: 0.35),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onColorChanged(option.color);
                    },
                    customBorder: const CircleBorder(),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      width: isSelected ? 42 : 34,
                      height: isSelected ? 42 : 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: colors.surface, width: 2.5)
                            : Border.all(
                                color: colors.outlineVariant
                                    .withValues(alpha: 0.35),
                                width: 1,
                              ),
                      ),
                      child: isSelected
                          ? const AppIcon(
                              AppIcons.check,
                              size: 20,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showFullColorPicker(
    BuildContext context,
    Color currentColor,
    Function(Color) onColorChanged,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        Color pickerColor = currentColor;
        return AlertDialog(
          title: const Text('Pick a color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: pickerColor,
              onColorChanged: (c) => pickerColor = c,
              enableAlpha: false,
              displayThumbColor: true,
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Done'),
              onPressed: () {
                onColorChanged(pickerColor);
                Navigator.pop(context);
              },
            ),
          ],
        );
      },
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
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
              letterSpacing: -0.2,
            ),
      ),
    );
  }
}

class _GlassSectionCard extends StatelessWidget {
  const _GlassSectionCard({required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 22,
      density: GlassDensity.regular,
      shadow: false,
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}

class _ColorRowHeader extends StatelessWidget {
  const _ColorRowHeader({
    required this.label,
    required this.isCustom,
    required this.onReset,
  });

  final String label;
  final bool isCustom;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
          if (isCustom)
            InkWell(
              onTap: onReset,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  'Reset',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dribbble-inspired animated visual theme picker (Light, Dark, System) inside
/// a Liquid Glass container with smooth state cross-fades and springy selection.
class _DribbbleThemePickerCard extends StatelessWidget {
  const _DribbbleThemePickerCard({
    required this.selectedMode,
    required this.onChanged,
  });

  final ThemeMode selectedMode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return GlassPanel(
      radius: 24,
      density: GlassDensity.regular,
      shadow: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Theme',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Switch to your preferred theme.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ThemePreviewOption(
                    label: 'Light',
                    mode: ThemeMode.light,
                    isSelected: selectedMode == ThemeMode.light,
                    onTap: () => onChanged(ThemeMode.light),
                    preview: const _MiniWindowPreview(isDark: false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ThemePreviewOption(
                    label: 'Dark',
                    mode: ThemeMode.dark,
                    isSelected: selectedMode == ThemeMode.dark,
                    onTap: () => onChanged(ThemeMode.dark),
                    preview: const _MiniWindowPreview(isDark: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ThemePreviewOption(
                    label: 'System',
                    mode: ThemeMode.system,
                    isSelected: selectedMode == ThemeMode.system,
                    onTap: () => onChanged(ThemeMode.system),
                    preview: const _SystemSplitPreview(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label theme',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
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
