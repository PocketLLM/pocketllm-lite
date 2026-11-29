import 'dart:convert';

import 'package:avatar_maker/avatar_maker.dart' hide AppLocalizations;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/constants/legal_constants.dart';
import '../../core/localization/language_picker.dart';
import '../../core/providers.dart';
import '../../core/utils/url_validator.dart';
import '../../l10n/app_localizations.dart';
import '../chat/presentation/widgets/trace_style_sheet.dart';
import '../profile/presentation/providers/profile_provider.dart';
import 'presentation/screens/settings_category_screens.dart';

/// Shows the Design system page in Settings. Off for now.
const bool _showDesignSystemPage = false;

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _version = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _version = '${info.version} (${info.buildNumber})');
    }
  }

  void _goBack() {
    if (GoRouter.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/chat');
    }
  }

  void _open(String route) {
    HapticFeedback.lightImpact();
    context.push(route);
  }

  void _openScreen(Widget screen) {
    HapticFeedback.lightImpact();
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = ref.watch(profileProvider);
    final l10n = AppLocalizations.of(context);

    final displayName =
        profile.name.trim().isNotEmpty ? profile.name.trim() : 'PocketLLM User';
    final bioLine = profile.bio.trim().isNotEmpty
        ? profile.bio.trim()
        : 'Local-first AI · Private on-device';

    return PopScope(
      onPopInvokedWithResult: (didPop, result) async => _goBack(),
      child: Scaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 48),
            children: [
              // ── Clean Frameless Top Bar (Reference Image 2) ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Material(
                        color: colors.surfaceContainerLow,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _goBack,
                          child: Tooltip(
                            message: 'Back',
                            child: Icon(
                              LucideIcons.arrowLeft,
                              size: 18,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.settings,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),

              // ── Frameless Horizontal Profile Row (Avatar Left + Name/Version Right) ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _open('/settings/profile'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        _ProfileAvatarBadge(
                          avatarImageBase64: profile.avatarImageBase64,
                          avatarSvg: profile.avatarSvg,
                          avatarColor: Color(profile.avatarColor),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                bioLine,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Version $_version',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant.withValues(
                                    alpha: 0.72,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Group 1: Profile & Experience ──
              _SettingsGroupCard(
                children: [
                  _SettingsArrowTile(
                    icon: LucideIcons.settings2,
                    title: 'Manage profile',
                    onTap: () => _open('/settings/profile'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.slidersHorizontal,
                    title: 'Customize my experience',
                    onTap: () =>
                        _openScreen(const AppearanceThemesSettingsScreen()),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.brain,
                    title: 'Thinking & tools display',
                    onTap: () => showTraceStyleSheet(context),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.languages,
                    title: AppLocalizations.of(context).language,
                    onTap: () => showLanguageSheet(context, ref),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.stickyNote,
                    title: 'Notes',
                    onTap: () => _open('/settings/notes'),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Group 2: Models, Knowledge & Voice ──
              _SettingsGroupCard(
                children: [
                  _SettingsArrowTile(
                    icon: LucideIcons.store,
                    title: 'Model Store',
                    onTap: () => _open('/settings/model-catalog'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.cpu,
                    title: 'Providers & Ollama',
                    onTap: () =>
                        _openScreen(const ModelsInferenceSettingsScreen()),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.bookOpen,
                    title: 'Knowledge Base',
                    onTap: () => _open('/document-manager'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.sparkles,
                    title: 'Prompts & Templates',
                    onTap: () =>
                        _openScreen(const PromptsTemplatesSettingsScreen()),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.flaskConical,
                    title: 'Prompt Lab',
                    onTap: () => _open('/settings/prompt-lab'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.audioLines,
                    title: 'Audio & Speech',
                    onTap: () => _open('/settings/audio-transcription'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.mic,
                    title: 'All Recordings',
                    badge: 'Soon',
                    onTap: () => _open('/settings/voice-cloning'),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Group 3: Privacy, Data & System ──
              _SettingsGroupCard(
                children: [
                  _SettingsArrowTile(
                    icon: LucideIcons.shieldCheck,
                    title: 'Privacy & Network Centre',
                    onTap: () => _open('/settings/privacy-network'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.database,
                    title: 'Chats & Local Data',
                    onTap: () => _openScreen(const ChatsDataSettingsScreen()),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.wrench,
                    title: 'Tools & Permissions',
                    onTap: () => _open('/settings/tool-permissions'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.gauge,
                    title: 'System, Benchmark & Updates',
                    onTap: () => _openScreen(const SystemToolsSettingsScreen()),
                  ),
                  // Hidden for now; the page and its route still exist.
                  if (_showDesignSystemPage)
                    _SettingsArrowTile(
                      icon: LucideIcons.component,
                      title: 'Design system',
                      onTap: () => _open('/settings/design-system'),
                    ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Group 4: Support & Legal (Reference Image 2 bottom group) ──
              _SettingsGroupCard(
                children: [
                  _SettingsArrowTile(
                    icon: LucideIcons.lightbulb,
                    title: 'FAQ & Setup Guide',
                    onTap: () => _open('/settings/docs'),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.play,
                    title: 'Replay Onboarding',
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.go('/onboarding');
                    },
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.fileCheck,
                    title: 'Privacy Policy',
                    onTap: () => _showMarkdownDialog(
                      context,
                      'Privacy Policy',
                      LegalConstants.privacyPolicy,
                    ),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.info,
                    title: 'About PocketLLM Lite',
                    onTap: () => _showMarkdownDialog(
                      context,
                      'About Pocket LLM Lite',
                      LegalConstants.aboutApp,
                    ),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.scale,
                    title: 'Open-source licenses',
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'PocketLLM Lite',
                      applicationVersion: _version,
                    ),
                  ),
                  _SettingsArrowTile(
                    icon: LucideIcons.bug,
                    title: 'Report a bug',
                    onTap: () => _open('/settings/error-log'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMarkdownDialog(BuildContext context, String title, String content) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Markdown(
                data: content,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                onTapLink: (text, href, title) async {
                  if (href != null) {
                    final uri = Uri.tryParse(href);
                    if (uri == null || !UrlValidator.isSecureUrl(uri)) return;
                    try {
                      await ref
                          .read(externalNavigationServiceProvider)
                          .openHttpUrl(
                            uri,
                            trigger: 'legal_document_link',
                          );
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error.toString())),
                      );
                    }
                  }
                },
                styleSheet: MarkdownStyleSheet.fromTheme(
                  Theme.of(context),
                ).copyWith(p: Theme.of(context).textTheme.bodyMedium),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatarBadge extends StatelessWidget {
  const _ProfileAvatarBadge({
    required this.avatarImageBase64,
    required this.avatarSvg,
    required this.avatarColor,
  });

  final String? avatarImageBase64;
  final String? avatarSvg;
  final Color avatarColor;

  @override
  Widget build(BuildContext context) {
    if (avatarImageBase64 != null) {
      return CircleAvatar(
        radius: 34,
        backgroundColor: avatarColor,
        backgroundImage: MemoryImage(base64Decode(avatarImageBase64!)),
      );
    }
    if (avatarSvg != null && avatarSvg!.isNotEmpty) {
      return Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          color: avatarColor.withValues(alpha: 0.20),
          shape: BoxShape.circle,
        ),
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.only(top: 6),
        child: SvgPicture.string(
          avatarSvg!,
          key: ValueKey(avatarSvg.hashCode),
          fit: BoxFit.contain,
        ),
      );
    }
    return AvatarMakerAvatar(
      radius: 34,
      usePreview: false,
      backgroundColor: avatarColor.withValues(alpha: 0.20),
    );
  }
}

/// Soft rounded container group matching Reference Image 2.
class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cardBg = theme.brightness == Brightness.dark
        ? colors.surfaceContainerLow
        : colors.surfaceContainerLow.withValues(alpha: 0.72);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: 52,
                endIndent: 16,
                color: colors.surface.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.55 : 0.85,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Clean single-line Settings row with a circular right-arrow pill, matching
/// Reference Image 2 (`Manage profile`, `Customize my experience`, etc.).
class _SettingsArrowTile extends StatelessWidget {
  const _SettingsArrowTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: colors.onSurface),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: 15.5,
                ),
              ),
            ),
            if (badge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSecondaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                LucideIcons.arrowRight,
                size: 15,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
