import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../widgets/device_setup_sheet.dart';

/// In-app documentation explaining Blorple Code Mode, Termux & Android Linux
/// (AVF) loopback bridge architecture, multi-terminal sessions, permissions,
/// and troubleshooting.
class CodeDocsScreen extends ConsumerWidget {
  const CodeDocsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Code Mode Guide',
        onBack: () {
          HapticFeedback.selectionClick();
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/code');
          }
        },
        actions: [
          IconButton(
            tooltip: 'Open web guide',
            onPressed: () {
              HapticFeedback.selectionClick();
              ref.read(externalNavigationServiceProvider).openHttpUrl(
                    Uri.parse('https://www.blorple.app/code'),
                    trigger: 'code_docs_web',
                  );
            },
            icon: const Icon(LucideIcons.externalLink, size: 19),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 10,
          16,
          36,
        ),
        children: [
          _DocCard(
            icon: LucideIcons.codeXml,
            title: 'What is Blorple Code?',
            bullets: const [
              'Blorple Code connects your local or remote AI model to a real Linux shell on your phone (Termux or Android Linux Terminal / AVF) over 127.0.0.1.',
              'Zero binaries are bundled inside the Blorple APK — Blorple stays 100% compliant with Android & Google Play security rules.',
              'Works offline in Airplane Mode and Strict Offline Mode because loopback traffic never leaves your phone.',
            ],
          ),
          const SizedBox(height: 12),
          _DocCard(
            icon: LucideIcons.smartphone,
            title: 'Connect Termux (Android)',
            bullets: const [
              'Install Termux from F-Droid or GitHub Releases (do NOT use the deprecated Google Play Store build).',
              'Open Connect shell in Code Mode, tap Copy, paste the command into Termux, and press Enter.',
              'The script downloads the SHA-256 verified bridge (~6 MB), generates a 256-bit Bearer token, acquires termux-wake-lock, starts on 127.0.0.1:8765, and automatically opens Blorple via blorple://pair.',
              'Android 12+ tip: tap Unrestricted Battery in Connect shell so Android Doze does not sleep Termux.',
            ],
            codeSnippet: blorpleSetupCommand,
          ),
          const SizedBox(height: 12),
          _DocCard(
            icon: LucideIcons.cpu,
            title: 'Connect Android Linux Terminal (AVF)',
            bullets: const [
              'On Android 15+ devices with AVF support, enable Linux development environment in Developer Options.',
              'Run the exact same one-line setup command inside the Debian terminal.',
              'If automatic deep-link handoff is unavailable inside the VM, copy the printed Host (127.0.0.1), Port (8765), and Bearer token into Manual pairing.',
            ],
          ),
          const SizedBox(height: 12),
          _DocCard(
            icon: LucideIcons.terminal,
            title: 'Multi-Terminal & Background Tasks',
            bullets: const [
              'Every Code session runs its agent in its own isolated terminal session and workspace directory (~/blorple_workspace/sessions/...).',
              'Tap the Shell pill above the composer and press + New terminal anytime to open your own independent shell without interrupting the agent.',
              'Long commands run in Background Tasks (available in the sidebar and top bar) where you can inspect live logs, jump to the terminal, or Stop runaway processes.',
            ],
          ),
          const SizedBox(height: 12),
          _DocCard(
            icon: LucideIcons.shieldCheck,
            title: 'Five Permission Modes',
            bullets: const [
              'Manual (default): asks for inline Approve / Edit / Deny before every command and file write.',
              'Accept edits: auto-saves workspace files, still asks before shell commands.',
              'Plan: read-only mode — inspects files and plans without making changes.',
              'Build: auto-runs non-destructive workspace commands and file edits.',
              'Bypass all (red): skips permission prompts automatically, while still holding catastrophic wipe commands (rm -rf /, mkfs, dd) and sensitive Termux device APIs.',
            ],
          ),
        ],
      ),
    );
  }
}

class _DocCard extends StatelessWidget {
  const _DocCard({
    required this.icon,
    required this.title,
    required this.bullets,
    this.codeSnippet,
  });

  final IconData icon;
  final String title;
  final List<String> bullets;
  final String? codeSnippet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return GlassPanel(
      radius: 24,
      density: GlassDensity.thin,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: colors.onSurface),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < bullets.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•  ',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      bullets[i],
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.88),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
              if (i != bullets.length - 1) const SizedBox(height: 7),
            ],
            if (codeSnippet != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        codeSnippet!,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          color: colors.onSurface,
                          height: 1.4,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy command',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Clipboard.setData(ClipboardData(text: codeSnippet!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Setup command copied'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(LucideIcons.copy, size: 16),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
