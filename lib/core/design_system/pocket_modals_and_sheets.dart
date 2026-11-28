import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pocket_controls.dart';
import 'pocket_design_tokens.dart';

enum PocketStatusTone { completed, pending, error, warning }

// =============================================================================
// 1. SOFT ATMOSPHERIC TOP-WASH STATUS MODAL (64507.jpg)
// =============================================================================

class PocketStatusModal {
  PocketStatusModal._();

  static Future<T?> show<T>({
    required BuildContext context,
    required PocketStatusTone tone,
    required String title,
    required String description,
    String? sourceBadge,
    String? targetBadge,
    String? primaryLabel,
    VoidCallback? onPrimary,
    String? secondaryLabel,
    VoidCallback? onSecondary,
    bool barrierDismissible = true,
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: title,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, anim, _) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, __) {
        final tokens = PocketDesignTokens.of(ctx);
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);

        final Color washColor;
        final Color iconColor;
        final IconData iconData;
        switch (tone) {
          case PocketStatusTone.completed:
            washColor = tokens.success;
            iconColor = tokens.success;
            iconData = Icons.check_rounded;
            break;
          case PocketStatusTone.pending:
            washColor = const Color(0xFF818CF8);
            iconColor = const Color(0xFF818CF8);
            iconData = Icons.schedule_rounded;
            break;
          case PocketStatusTone.error:
            washColor = tokens.danger;
            iconColor = tokens.danger;
            iconData = Icons.close_rounded;
            break;
          case PocketStatusTone.warning:
            washColor = tokens.warning;
            iconColor = tokens.warning;
            iconData = Icons.priority_high_rounded;
            break;
        }

        return _BlurredDialogBackdrop(
          animation: curve,
          barrierDismissible: barrierDismissible,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Material(
                  color: Colors.transparent,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.modalBg,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: tokens.modalBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 50,
                            offset: Offset(0, 22),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // Soft atmospheric top wash (no harsh borders or neon)
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 120,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0, -1.1),
                                    radius: 1.25,
                                    colors: [
                                      washColor.withValues(alpha: 0.24),
                                      washColor.withValues(alpha: 0.05),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: tokens.iconCircleBg,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: tokens.hairline),
                                  ),
                                  child: tone == PocketStatusTone.pending
                                      ? Padding(
                                          padding: const EdgeInsets.all(13),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: iconColor,
                                          ),
                                        )
                                      : Icon(iconData,
                                          size: 22, color: iconColor),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.25,
                                    color: tokens.textStrong,
                                  ),
                                ),
                                if (sourceBadge != null &&
                                    targetBadge != null) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 7,
                                    children: [
                                      _EntityChip(label: sourceBadge),
                                      Text(
                                        'to',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: tokens.textMuted,
                                        ),
                                      ),
                                      _EntityChip(label: targetBadge),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Text(
                                  description,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.2,
                                    height: 1.48,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                if (primaryLabel != null ||
                                    secondaryLabel != null) ...[
                                  const SizedBox(height: 22),
                                  Row(
                                    children: [
                                      if (secondaryLabel != null)
                                        Expanded(
                                          child: PocketActionButton(
                                            label: secondaryLabel,
                                            variant:
                                                PocketButtonVariant.secondary,
                                            onPressed: () {
                                              Navigator.of(ctx).pop();
                                              onSecondary?.call();
                                            },
                                          ),
                                        ),
                                      if (secondaryLabel != null &&
                                          primaryLabel != null)
                                        const SizedBox(width: 10),
                                      if (primaryLabel != null)
                                        Expanded(
                                          child: PocketActionButton(
                                            label: primaryLabel,
                                            variant:
                                                PocketButtonVariant.primary,
                                            onPressed: () {
                                              Navigator.of(ctx).pop();
                                              onPrimary?.call();
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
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
      },
    );
  }
}

class _EntityChip extends StatelessWidget {
  const _EntityChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.hairline),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.0,
          fontWeight: FontWeight.w600,
          color: tokens.textStrong,
        ),
      ),
    );
  }
}

// =============================================================================
// 2. CONNECTOR HERO MODAL (64511.jpg â€” Fanned Tilted Local App Icon Tiles)
// =============================================================================

class PocketConnectorHeroModal {
  PocketConnectorHeroModal._();

  static Future<void> show({
    required BuildContext context,
    required String title,
    required String description,
    required List<Widget> appIcons,
    String primaryLabel = 'Connect apps',
    String secondaryLabel = 'Not now',
    VoidCallback? onPrimary,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, __) {
        final tokens = PocketDesignTokens.of(ctx);
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);

        return _BlurredDialogBackdrop(
          animation: curve,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 368),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Material(
                  color: Colors.transparent,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.modalBg,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: tokens.modalBorder),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            height: 158,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFBAE6FD),
                                  Color(0xFF38BDF8),
                                  Color(0xFF2563EB),
                                ],
                              ),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (int i = 0;
                                        i < appIcons.take(3).length;
                                        i++)
                                      Transform.rotate(
                                        angle: i == 0
                                            ? -0.17
                                            : (i == 2 ? 0.17 : 0.0),
                                        child: Transform.translate(
                                          offset: Offset(
                                            i == 0 ? 10 : (i == 2 ? -10 : 0),
                                            i == 1 ? -4 : 2,
                                          ),
                                          child: Container(
                                            width: 56,
                                            height: 56,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x3D0F172A),
                                                  blurRadius: 20,
                                                  offset: Offset(0, 10),
                                                ),
                                              ],
                                            ),
                                            alignment: Alignment.center,
                                            child: appIcons[i],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Positioned(
                                  top: 12,
                                  right: 12,
                                  child: _HeroCloseCircle(
                                    onTap: () => Navigator.of(ctx).pop(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.25,
                                    color: tokens.textStrong,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  description,
                                  style: TextStyle(
                                    fontSize: 13.2,
                                    height: 1.48,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: PocketActionButton(
                                        label: secondaryLabel,
                                        variant: PocketButtonVariant.secondary,
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: PocketActionButton(
                                        label: primaryLabel,
                                        variant: PocketButtonVariant.primary,
                                        onPressed: () {
                                          Navigator.of(ctx).pop();
                                          onPrimary?.call();
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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
      },
    );
  }
}

// =============================================================================
// 3. SCALLOPED SUCCESS BOTTOM SHEET (64510.jpg â€” Blurred Backdrop + Scallop Badge)
// =============================================================================

class PocketSuccessBottomSheet {
  PocketSuccessBottomSheet._();

  static Future<void> show({
    required BuildContext context,
    String title = 'Successful',
    required String subtitle,
    String buttonLabel = 'Done',
    VoidCallback? onDone,
  }) {
    HapticFeedback.lightImpact();
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, __) {
        final tokens = PocketDesignTokens.of(ctx);
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        final mq = MediaQuery.of(ctx);

        return _BlurredDialogBackdrop(
          animation: curve,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(curve),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    12, 0, 12, math.max(12.0, mq.padding.bottom)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(22, 32, 22, 22),
                      decoration: BoxDecoration(
                        color: tokens.modalBg,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: tokens.modalBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 48,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 68,
                            height: 68,
                            child: CustomPaint(painter: _ScallopCheckPainter()),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: tokens.textStrong,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.4,
                              height: 1.46,
                              color: tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: PocketActionButton(
                              label: buttonLabel,
                              variant: PocketButtonVariant.primary,
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                onDone?.call();
                              },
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
      },
    );
  }
}

class _ScallopCheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final baseR = size.width * 0.43;
    const lobes = 10;
    final path = Path();
    const steps = 120;
    for (int i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2;
      final r = baseR + math.sin(a * lobes) * (size.width * 0.042);
      final x = cx + math.cos(a) * r;
      final y = cy + math.sin(a) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFBEF264));

    final check = Path()
      ..moveTo(size.width * 0.35, size.height * 0.50)
      ..lineTo(size.width * 0.46, size.height * 0.60)
      ..lineTo(size.width * 0.66, size.height * 0.39);
    canvas.drawPath(
      check,
      Paint()
        ..color = const Color(0xFF111114)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =============================================================================
// 4. DE-BOXED GLASS FORM DIALOG & PICKER BOTTOM SHEET (Chat Settings / Models)
// =============================================================================

@immutable
class PocketPickerItem<T> {
  const PocketPickerItem({
    required this.value,
    required this.title,
    this.subtitle,
    this.trailingMeta,
  });

  final T value;
  final String title;
  final String? subtitle;
  final String? trailingMeta;
}

class PocketGlassPickerSheet {
  PocketGlassPickerSheet._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required List<PocketPickerItem<T>> items,
    T? selectedValue,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final tokens = PocketDesignTokens.of(ctx);
        final mq = MediaQuery.of(ctx);

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(
              constraints: BoxConstraints(maxHeight: mq.size.height * 0.72),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                math.max(20.0, mq.padding.bottom + 12),
              ),
              decoration: BoxDecoration(
                color: tokens.modalBg.withValues(alpha: 0.94),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: tokens.modalBorder)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: tokens.hairlineStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: tokens.textStrong,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close_rounded,
                            size: 20, color: tokens.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 4),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        final isSel = item.value == selectedValue;
                        return Material(
                          color: isSel
                              ? tokens.accent.withValues(alpha: 0.14)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(ctx).pop(item.value);
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            fontSize: 14.2,
                                            fontWeight: FontWeight.w600,
                                            color: tokens.textStrong,
                                          ),
                                        ),
                                        if (item.subtitle != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            item.subtitle!,
                                            style: TextStyle(
                                              fontSize: 12.2,
                                              color: tokens.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (item.trailingMeta != null)
                                    Text(
                                      item.trailingMeta!,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: tokens.textMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Clean de-boxed glass form dialog (for Chat Settings, Persona creation, etc.).
class PocketGlassFormDialog {
  PocketGlassFormDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required WidgetBuilder bodyBuilder,
    String cancelLabel = 'Cancel',
    required String confirmLabel,
    required VoidCallback onConfirm,
  }) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, __) {
        final tokens = PocketDesignTokens.of(ctx);
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        final kbBottom = MediaQuery.viewInsetsOf(ctx).bottom;

        return _BlurredDialogBackdrop(
          animation: curve,
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 160),
            padding:
                EdgeInsets.fromLTRB(18, 24, 18, math.max(24.0, kbBottom + 16)),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Material(
                  color: Colors.transparent,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                        decoration: BoxDecoration(
                          color: tokens.modalBg.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: tokens.modalBorder),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 50,
                              offset: Offset(0, 22),
                            ),
                          ],
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.25,
                                      color: tokens.textStrong,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => Navigator.of(ctx).pop(),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              bodyBuilder(ctx),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: PocketActionButton(
                                      label: cancelLabel,
                                      variant: PocketButtonVariant.secondary,
                                      onPressed: () => Navigator.of(ctx).pop(),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: PocketActionButton(
                                      label: confirmLabel,
                                      variant: PocketButtonVariant.primary,
                                      onPressed: () {
                                        onConfirm();
                                        Navigator.of(ctx).pop();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// 5. SLIM EDITORIAL INLINE WARNING / ERROR CALLOUT
// =============================================================================

class PocketEditorialCallout extends StatelessWidget {
  const PocketEditorialCallout({
    super.key,
    required this.title,
    required this.message,
    this.tone = PocketStatusTone.warning,
  });

  final String title;
  final String message;
  final PocketStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final accent = switch (tone) {
      PocketStatusTone.completed => tokens.success,
      PocketStatusTone.warning => tokens.warning,
      PocketStatusTone.error => tokens.danger,
      PocketStatusTone.pending => tokens.accent,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.11),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
        border: Border(left: BorderSide(color: accent, width: 3.0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w700,
              color: tokens.textStrong,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message,
            style: TextStyle(
              fontSize: 12.4,
              height: 1.44,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// Shared blurred dialog backdrop helper
class _BlurredDialogBackdrop extends StatelessWidget {
  const _BlurredDialogBackdrop({
    required this.animation,
    required this.child,
    this.barrierDismissible = true,
  });

  final Animation<double> animation;
  final Widget child;
  final bool barrierDismissible;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        final sigma = (10.0 * t).clamp(0.001, 10.0);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: barrierDismissible
                    ? () => Navigator.of(context).pop()
                    : null,
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: ColoredBox(
                    color: tokens.modalScrim
                        .withValues(alpha: tokens.modalScrim.a * t),
                  ),
                ),
              ),
            ),
            Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: ui.lerpDouble(0.95, 1.0, t)!,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _HeroCloseCircle extends StatelessWidget {
  const _HeroCloseCircle({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.24),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.close_rounded, size: 15, color: Colors.white),
      ),
    );
  }
}
