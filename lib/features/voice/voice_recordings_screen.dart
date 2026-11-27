import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/design_system.dart';

/// "All Recordings" screen designed as the home for upcoming on-device voice
/// cloning, matching the editorial warm-glow empty state with a "Coming Soon"
/// notice.
class VoiceRecordingsScreen extends StatelessWidget {
  const VoiceRecordingsScreen({super.key});

  void _showComingSoonSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    showGlassSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'COMING SOON',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onTertiaryContainer,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'On-device Voice Cloning',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Record short voice samples locally to create custom speaking '
                'voices that never leave your device. This feature is in '
                'development and will be available in a future update.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final warmHeadlineColor =
        isDark ? const Color(0xFFFFB8A8) : const Color(0xFF7D1912);
    final warmGlowPrimary =
        isDark ? const Color(0xFF7A2D18) : const Color(0xFFFFB284);
    final warmGlowSecondary =
        isDark ? const Color(0xFF4A2018) : const Color(0xFFFFDFC4);
    final arrowColor =
        isDark ? const Color(0xFFE09F7D) : const Color(0xFF9E5A3C);

    return Scaffold(
      backgroundColor: colors.surface,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Soft warm amber-peach ambient radial wash behind the hero.
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, 0.04),
                  radius: 0.65,
                  colors: [
                    warmGlowPrimary.withValues(alpha: isDark ? 0.34 : 0.42),
                    warmGlowSecondary.withValues(alpha: isDark ? 0.18 : 0.28),
                    colors.surface.withValues(alpha: 0),
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top bar: Back (if possible), "All Recordings", Coming Soon pill, Settings gear.
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      if (GoRouter.maybeOf(context)?.canPop() == true ||
                          Navigator.of(context).canPop())
                        IconButton(
                          onPressed: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null && router.canPop()) {
                              router.pop();
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                          icon: const AppIcon(AppIcons.arrowBack),
                          tooltip: 'Back',
                        ),
                      const SizedBox(width: 4),
                      Text(
                        'All Recordings',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Coming Soon',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => context.push('/settings'),
                        icon: Icon(
                          Icons.settings_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                        tooltip: 'Settings',
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 3),

                // Editorial headline + hand-drawn loop arrow + pill CTA.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Capture your voice,\nideas and stories.\nRecord to begin!',
                        textAlign: TextAlign.left,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: warmHeadlineColor,
                          fontWeight: FontWeight.w700,
                          height: 1.24,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: 120,
                        height: 108,
                        child: CustomPaint(
                          painter: _CurvedLoopArrowPainter(color: arrowColor),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 56,
                        child: FilledButton(
                          onPressed: () => _showComingSoonSheet(context),
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? colors.primary
                                : const Color(0xFF141414),
                            foregroundColor:
                                isDark ? colors.onPrimary : Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 36),
                            shape: const StadiumBorder(),
                            elevation: 6,
                          ),
                          child: const Text(
                            'Start Recording',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Voice cloning · Coming soon',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(flex: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CurvedLoopArrowPainter extends CustomPainter {
  const _CurvedLoopArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.78, h * 0.16)
      ..cubicTo(
        w * 0.36,
        h * 0.24,
        w * 0.08,
        h * 0.10,
        w * 0.24,
        h * 0.02,
      )
      ..cubicTo(
        w * 0.44,
        -h * 0.04,
        w * 0.50,
        h * 0.48,
        w * 0.50,
        h * 0.90,
      );

    canvas.drawPath(path, paint);

    // Arrowhead pointing straight down at (w * 0.50, h * 0.90).
    final head = Path()
      ..moveTo(w * 0.37, h * 0.72)
      ..lineTo(w * 0.50, h * 0.92)
      ..lineTo(w * 0.63, h * 0.72);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(_CurvedLoopArrowPainter old) => old.color != color;
}
