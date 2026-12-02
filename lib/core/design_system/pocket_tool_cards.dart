import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pocket_controls.dart';
import 'pocket_design_tokens.dart';

// =============================================================================
// 1. REUSABLE COLOR-JACKETED IN-CHAT TOOL CARD SHELL (64512.jpg)
// =============================================================================

/// Signature color-jacketed micro-card rendered directly inside the chat feed
/// so users can inspect and edit live model tool calls without leaving the thread.
class PocketToolJacketCard extends StatefulWidget {
  const PocketToolJacketCard({
    super.key,
    required this.tone,
    required this.child,
    this.title,
    this.queryChip,
    this.topBarTitle,
    this.topBarTrailing,
    this.footerText,
    this.onPrev,
    this.onNext,
    this.collapsible = true,
    this.initiallyCollapsed = false,
  });

  final PocketToolJacketTone tone;
  final Widget child;

  /// Title rendered inside the neutral inner card (like Contacts / Tasks).
  final String? title;
  final String? queryChip;

  /// Optional colored top header strip (like Calendar / Clock).
  final String? topBarTitle;
  final Widget? topBarTrailing;

  /// Optional colored bottom status/pagination strip.
  final String? footerText;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  final bool collapsible;
  final bool initiallyCollapsed;

  @override
  State<PocketToolJacketCard> createState() => _PocketToolJacketCardState();
}

class _PocketToolJacketCardState extends State<PocketToolJacketCard> {
  late bool _collapsed;

  @override
  void initState() {
    super.initState();
    _collapsed = widget.initiallyCollapsed;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final pal = tokens.jacket(widget.tone);

    return Container(
      decoration: BoxDecoration(
        color: pal.jacketColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: pal.shadowColor,
            blurRadius: 28,
            spreadRadius: -10,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.all(5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.topBarTitle != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 8, 11, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.topBarTitle!,
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: pal.onJacketColor,
                      ),
                    ),
                  ),
                  if (widget.topBarTrailing != null)
                    DefaultTextStyle(
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: pal.onJacketColor.withValues(alpha: 0.90),
                      ),
                      child: IconTheme(
                        data: IconThemeData(color: pal.onJacketColor, size: 15),
                        child: widget.topBarTrailing!,
                      ),
                    ),
                ],
              ),
            ),

          // Crisp Neutral Inner Card
          Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            decoration: BoxDecoration(
              color: tokens.toolInnerBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.title != null)
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.title!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.2,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: tokens.textStrong,
                                ),
                              ),
                            ),
                            if (widget.queryChip != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.surface2,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: tokens.hairline),
                                ),
                                child: Text(
                                  widget.queryChip!,
                                  style: TextStyle(
                                    fontSize: 10.6,
                                    fontWeight: FontWeight.w600,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (widget.collapsible)
                        InkWell(
                          onTap: () => setState(() => _collapsed = !_collapsed),
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: AnimatedRotation(
                              turns: _collapsed ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 200),
                              child: Icon(
                                Icons.keyboard_arrow_up_rounded,
                                size: 18,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 200),
                  crossFadeState: _collapsed
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: Padding(
                    padding:
                        EdgeInsets.only(top: widget.title != null ? 10 : 0),
                    child: widget.child,
                  ),
                  secondChild: const SizedBox.shrink(),
                ),
              ],
            ),
          ),

          if (widget.footerText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 8, 11, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.footerText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        color: pal.onJacketColor,
                      ),
                    ),
                  ),
                  if (widget.onPrev != null || widget.onNext != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _JacketMiniIconBtn(
                          icon: Icons.chevron_left_rounded,
                          color: pal.onJacketColor,
                          onTap: widget.onPrev,
                        ),
                        const SizedBox(width: 4),
                        _JacketMiniIconBtn(
                          icon: Icons.chevron_right_rounded,
                          color: pal.onJacketColor,
                          onTap: widget.onNext,
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _JacketMiniIconBtn extends StatelessWidget {
  const _JacketMiniIconBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 15, color: color),
      ),
    );
  }
}

// =============================================================================
// 2. REAL-TIME CONTACTS TOP-5 PROBABILITY MATCH CARD (Sky Jacket)
// =============================================================================

@immutable
class ContactMatchCandidate {
  const ContactMatchCandidate({
    required this.id,
    required this.displayName,
    required this.subtitle,
    required this.confidence,
    this.avatarBytes,
    this.avatarColor = const Color(0xFF0284C7),
  });

  final String id;
  final String displayName;
  final String subtitle;

  /// Match probability in `[0.0 .. 1.0]` (displayed sorted highest-first).
  final double confidence;

  /// Optional real Android contact photo PNG/JPEG bytes.
  final Uint8List? avatarBytes;
  final Color avatarColor;
}

class PocketContactsMatchCard extends StatelessWidget {
  const PocketContactsMatchCard({
    super.key,
    required this.query,
    required this.candidates,
    required this.selectedId,
    required this.onSelect,
  });

  final String query;
  final List<ContactMatchCandidate> candidates;
  final String? selectedId;
  final ValueChanged<ContactMatchCandidate> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final topFive = [...candidates]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    final visible = topFive.take(5).toList();

    final selected = visible.cast<ContactMatchCandidate?>().firstWhere(
          (c) => c?.id == selectedId,
          orElse: () => visible.isNotEmpty ? visible.first : null,
        );

    return PocketToolJacketCard(
      tone: PocketToolJacketTone.contactsSky,
      title: 'Contacts Match',
      queryChip: 'query: "$query"',
      footerText: selected != null
          ? 'Selected: ${selected.displayName} (${(selected.confidence * 100).round()}%)'
          : 'No matching contacts found',
      child: Column(
        children: [
          for (int i = 0; i < visible.length; i++)
            _ContactMatchRow(
              candidate: visible[i],
              isTopMatch: i == 0,
              isSelected: visible[i].id == selected?.id,
              tokens: tokens,
              onTap: () {
                HapticFeedback.selectionClick();
                onSelect(visible[i]);
              },
            ),
        ],
      ),
    );
  }
}

class _ContactMatchRow extends StatelessWidget {
  const _ContactMatchRow({
    required this.candidate,
    required this.isTopMatch,
    required this.isSelected,
    required this.tokens,
    required this.onTap,
  });

  final ContactMatchCandidate candidate;
  final bool isTopMatch;
  final bool isSelected;
  final PocketDesignTokens tokens;
  final VoidCallback onTap;

  String get _initials {
    final parts = candidate.displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final pct = (candidate.confidence.clamp(0.0, 1.0) * 100).round();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: candidate.avatarColor,
              backgroundImage: candidate.avatarBytes != null
                  ? MemoryImage(candidate.avatarBytes!)
                  : null,
              child: candidate.avatarBytes == null
                  ? Text(
                      _initials,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          candidate.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.6,
                            fontWeight: FontWeight.w600,
                            color: tokens.textStrong,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: isTopMatch
                              ? const Color(0xFF0284C7).withValues(alpha: 0.16)
                              : tokens.surface2,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: 10.2,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isTopMatch
                                ? (tokens.isDark
                                    ? const Color(0xFF38BDF8)
                                    : const Color(0xFF0284C7))
                                : tokens.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    candidate.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.6, color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? tokens.ctaBg : Colors.transparent,
                border: Border.all(
                  color:
                      isSelected ? Colors.transparent : tokens.hairlineStrong,
                ),
              ),
              child: Icon(
                isSelected ? Icons.check_rounded : Icons.add_rounded,
                size: 15,
                color: isSelected ? tokens.ctaFg : tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 3. REAL-TIME AGENT TASKS CHECKLIST CARD (Amber Yellow Jacket)
// =============================================================================

@immutable
class AgentTaskItem {
  const AgentTaskItem({
    required this.id,
    required this.title,
    required this.completed,
  });

  final String id;
  final String title;
  final bool completed;
}

class PocketAgentTasksCard extends StatelessWidget {
  const PocketAgentTasksCard({
    super.key,
    this.title = 'Agent Plan Â· Local Actions',
    required this.tasks,
    this.onToggleTask,
  });

  final String title;
  final List<AgentTaskItem> tasks;
  final ValueChanged<AgentTaskItem>? onToggleTask;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final doneCount = tasks.where((t) => t.completed).length;

    return PocketToolJacketCard(
      tone: PocketToolJacketTone.tasksYellow,
      title: title,
      footerText: '$doneCount of ${tasks.length} completed',
      child: Column(
        children: [
          for (final task in tasks)
            InkWell(
              onTap: onToggleTask == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      onToggleTask!(task);
                    },
              borderRadius: BorderRadius.circular(11),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color:
                            task.completed ? tokens.ctaBg : Colors.transparent,
                        border: Border.all(
                          color: task.completed
                              ? Colors.transparent
                              : tokens.hairlineStrong,
                          width: 1.5,
                        ),
                      ),
                      child: task.completed
                          ? Icon(Icons.check_rounded,
                              size: 14, color: tokens.ctaFg)
                          : null,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.4,
                          color: task.completed
                              ? tokens.textSecondary
                              : tokens.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. REAL-TIME CALENDAR DATE PICKER CARD (Cobalt Jacket)
// =============================================================================

class PocketCalendarPickerCard extends StatelessWidget {
  const PocketCalendarPickerCard({
    super.key,
    required this.eventTitle,
    required this.selectedDate,
    required this.timeLabel,
    required this.onDateChanged,
    required this.onConfirm,
    required this.onCancel,
    this.appLabel = 'Calendar',
  });

  final String eventTitle;
  final DateTime selectedDate;
  final String timeLabel;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final String appLabel;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final year = selectedDate.year;
    final month = selectedDate.month;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    final firstWeekdayOffset = (DateTime(year, month, 1).weekday - 1) % 7;

    return PocketToolJacketCard(
      tone: PocketToolJacketTone.calendarCobalt,
      topBarTitle: eventTitle,
      topBarTrailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _JacketMiniIconBtn(
            icon: Icons.chevron_left_rounded,
            color: Colors.white,
            onTap: () =>
                onDateChanged(selectedDate.subtract(const Duration(days: 1))),
          ),
          const SizedBox(width: 4),
          _JacketMiniIconBtn(
            icon: Icons.chevron_right_rounded,
            color: Colors.white,
            onTap: () =>
                onDateChanged(selectedDate.add(const Duration(days: 1))),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                appLabel,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              ),
              Row(
                children: [
                  _MiniPill(label: _months[month - 1]),
                  const SizedBox(width: 6),
                  _MiniPill(label: '$year'),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in const ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'])
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: tokens.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 3,
              crossAxisSpacing: 3,
              childAspectRatio: 1.05,
            ),
            itemCount: firstWeekdayOffset + daysInMonth,
            itemBuilder: (context, idx) {
              if (idx < firstWeekdayOffset) return const SizedBox.shrink();
              final day = idx - firstWeekdayOffset + 1;
              final isSel = day == selectedDate.day;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onDateChanged(DateTime(year, month, day));
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSel ? const Color(0xFF2D63EB) : Colors.transparent,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 12.2,
                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                      color: isSel ? Colors.white : tokens.textPrimary,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2D63EB),
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: const Text('Confirm', style: TextStyle(fontSize: 12.6)),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: tokens.textSecondary,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 34),
                ),
                child: const Text('Cancel', style: TextStyle(fontSize: 12.6)),
              ),
              const Spacer(),
              Text(
                '${_months[month - 1]} ${selectedDate.day} · $timeLabel',
                style: TextStyle(
                  fontSize: 11.2,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.hairline),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.8,
          fontWeight: FontWeight.w600,
          color: tokens.textStrong,
        ),
      ),
    );
  }
}

// =============================================================================
// 5. INLINE CLOCK DURATION SCRUBBER CARD (Orange Jacket + Odometer Scrubber)
// =============================================================================

class PocketClockScrubberCard extends StatelessWidget {
  const PocketClockScrubberCard({
    super.key,
    required this.title,
    required this.minutes,
    required this.onMinutesChanged,
    required this.onConfirm,
    required this.onCancel,
    this.startLabel = 'Now',
    this.endLabel = '+12h',
    this.maxMinutes = 720,
  });

  final String title;
  final double minutes;
  final ValueChanged<double> onMinutesChanged;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final String startLabel;
  final String endLabel;
  final double maxMinutes;

  static String formatDuration(double mins) {
    final m = mins.round();
    if (m <= 0) return '0m';
    final h = m ~/ 60;
    final rem = m % 60;
    if (h == 0) return '${rem}m';
    if (rem == 0) return '${h}h';
    return '${h}h ${rem}m';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    return PocketToolJacketCard(
      tone: PocketToolJacketTone.clockOrange,
      topBarTitle: title,
      topBarTrailing: const Text('Offline Intent'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PocketOdometerScrubber(
            value: minutes,
            min: 0,
            max: maxMinutes,
            startLabel: startLabel,
            endLabel: endLabel,
            formatBadge: formatDuration,
            onChanged: onMinutesChanged,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton(
                onPressed: onConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.signalOrange,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child:
                    const Text('Set Timer', style: TextStyle(fontSize: 12.6)),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: tokens.textSecondary,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 34),
                ),
                child: const Text('Cancel', style: TextStyle(fontSize: 12.6)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
