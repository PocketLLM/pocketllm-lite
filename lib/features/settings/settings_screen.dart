import '../../design_system/design_system.dart';
import '../../core/localization/language_picker.dart';
import '../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/legal_constants.dart';
import '../../core/utils/url_validator.dart';

import '../../core/providers.dart';
import 'presentation/screens/settings_category_screens.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      onPopInvokedWithResult: (didPop, result) async {
        if (GoRouter.of(context).canPop()) {
          context.pop();
        } else {
          context.go('/chat');
        }
      },
      child: Scaffold(
        appBar: M3AppBar(
          title: AppLocalizations.of(context).settings,
          onBack: () {
            if (GoRouter.of(context).canPop()) {
              context.pop();
            } else {
              context.go('/chat');
            }
          },
        ),
        backgroundColor: theme.colorScheme.surfaceContainerLow,
        body: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 60),
          children: [
            _buildHeader(theme),
            const SizedBox(height: 20),
            AppPromoCard(
              title: 'Get a model',
              message:
                  'Download a checked model and chat without a connection.',
              actionLabel: 'Browse',
              onAction: () => context.push('/settings/model-catalog'),
            ),
            _buildCategoryNavList(theme),
            _buildAboutSection(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final colors = theme.colorScheme;
    return Column(
      children: [
        AppShapeContainer(
          AppShape.cookie,
          width: 84,
          height: 84,
          color: colors.primaryContainer,
          child: Image.asset('assets/logo.png', width: 48, height: 48),
        ),
        const SizedBox(height: 12),
        Text('PocketLLM Lite', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Version $_version',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  AppGroup _group(List<Widget> children) => AppGroup(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        children: children,
      );

  void _open(String route) {
    HapticFeedback.lightImpact();
    context.push(route);
  }

  void _openScreen(Widget screen) {
    HapticFeedback.lightImpact();
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  Widget _buildCategoryNavList(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionLabel('General'),
        _group([
          const LanguageSettingsTile(),
          AppNavTile(
            title: 'Appearance & Themes',
            subtitle: 'Light or dark, colours and haptic feedback',
            icon: AppIcons.paletteOutlined,
            onTap: () => _openScreen(const AppearanceThemesSettingsScreen()),
          ),
          AppNavTile(
            title: 'Notes',
            subtitle: 'Notes the assistant saved for you',
            icon: AppIcons.stickyNote2Outlined,
            onTap: () => _open('/settings/notes'),
          ),
        ]),
        const AppSectionLabel('Models and knowledge'),
        _group([
          AppNavTile(
            title: 'Model Store',
            subtitle: 'Discover, download and import on-device models',
            icon: AppIcons.storefront,
            onTap: () => _open('/settings/model-catalog'),
          ),
          AppNavTile(
            title: 'Providers & Ollama',
            subtitle: 'Connections, host models and inference settings',
            icon: AppIcons.memoryRounded,
            onTap: () => _openScreen(const ModelsInferenceSettingsScreen()),
          ),
          AppNavTile(
            title: 'Knowledge Base',
            subtitle: 'Documents, indexing and source passages',
            icon: AppIcons.libraryBooks,
            onTap: () => _open('/document-manager'),
          ),
          AppNavTile(
            title: 'Prompts & Templates',
            subtitle: 'Personas, skills, system prompts and templates',
            icon: AppIcons.faceRetouchingNatural,
            onTap: () => _openScreen(const PromptsTemplatesSettingsScreen()),
          ),
          AppNavTile(
            title: 'Prompt Lab',
            subtitle: 'Variables, sampling overrides and benchmarks',
            icon: AppIcons.scienceOutlined,
            onTap: () => _open('/settings/prompt-lab'),
          ),
          AppNavTile(
            title: 'Audio & Speech',
            subtitle: 'Offline transcription with a Whisper model',
            icon: AppIcons.graphicEqRounded,
            onTap: () => _open('/settings/audio-transcription'),
          ),
        ]),
        const AppSectionLabel('Privacy and data'),
        _group([
          AppNavTile(
            title: 'Privacy & Network Centre',
            subtitle: 'Strict Offline Mode, audit log and privacy controls',
            icon: AppIcons.shieldRounded,
            onTap: () => _open('/settings/privacy-network'),
          ),
          AppNavTile(
            title: 'Chats & Local Data',
            subtitle: 'Auto-save, backups, starred messages and tags',
            icon: AppIcons.forumOutlined,
            onTap: () => _openScreen(const ChatsDataSettingsScreen()),
          ),
          AppNavTile(
            title: 'Tool permissions',
            subtitle: 'What a model may ask to do',
            icon: AppIcons.tools,
            onTap: () => _open('/settings/tool-permissions'),
          ),
        ]),
        const AppSectionLabel('System'),
        _group([
          AppNavTile(
            title: 'System, Benchmark & Updates',
            subtitle: 'Speed benchmarks, logs and update checks',
            icon: AppIcons.tuneRounded,
            onTap: () => _openScreen(const SystemToolsSettingsScreen()),
          ),
          AppNavTile(
            title: 'Design system',
            subtitle: 'Components, icons and every page',
            icon: AppIcons.paletteOutlined,
            onTap: () => _open('/settings/design-system'),
          ),
        ]),
      ],
    );
  }

  Widget _buildAboutSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionLabel('About'),
        _group([
          AppNavTile(
            title: 'Privacy Policy',
            icon: AppIcons.privacyTipOutlined,
            onTap: () => _showMarkdownDialog(
              context,
              'Privacy Policy',
              LegalConstants.privacyPolicy,
            ),
          ),
          AppNavTile(
            title: 'About the App',
            icon: AppIcons.infoOutline,
            onTap: () => _showMarkdownDialog(
              context,
              'About Pocket LLM Lite',
              LegalConstants.aboutApp,
            ),
          ),
          AppNavTile(
            title: 'License',
            icon: AppIcons.descriptionOutlined,
            onTap: () => _showMarkdownDialog(
              context,
              'License',
              LegalConstants.license,
            ),
          ),
          AppNavTile(
            title: 'Open-source licenses',
            icon: AppIcons.gavelOutlined,
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'PocketLLM Lite',
              applicationVersion: _version,
            ),
          ),
          AppNavTile(
            title: 'Documentation & Setup',
            icon: AppIcons.bookOutlined,
            onTap: () {
              HapticFeedback.lightImpact();
              context.go('/settings/docs');
            },
          ),
          AppNavTile(
            title: 'Version',
            subtitle: _version,
            icon: AppIcons.verifiedOutlined,
          ),
        ]),
      ],
    );
  }

  void _showMarkdownDialog(BuildContext context, String title, String content) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const AppIcon(AppIcons.close),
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
