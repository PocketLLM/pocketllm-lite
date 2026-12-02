import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/chat/domain/models/chat_message.dart';
import '../design_system/pocket_design_tokens.dart';

/// Segment kind packed inside [ContextWindowPacker].
enum ContextBlockKind {
  system,
  history,
  chunk,
  user;

  String get label => switch (this) {
        ContextBlockKind.system => 'System',
        ContextBlockKind.history => 'History',
        ContextBlockKind.chunk => 'Chunk',
        ContextBlockKind.user => 'Question',
      };
}

/// One token-budget block shown on the [ContextWindowPacker] track.
@immutable
class ContextBlockItem {
  const ContextBlockItem({
    required this.id,
    required this.kind,
    required this.tokens,
    this.label,
  });

  final int id;
  final ContextBlockKind kind;
  final int tokens;
  final String? label;

  String get displayLabel => label ?? kind.label;
}

/// Estimates live context blocks for any Chat or Code conversation so
/// [ContextWindowPacker] reflects actual session usage.
List<ContextBlockItem> buildLiveContextBlocks({
  String? systemPrompt,
  required List<ChatMessage> messages,
  int toolSchemaTokens = 0,
}) {
  int est(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return math.max(1, (trimmed.length / 3.5).ceil());
  }

  final items = <ContextBlockItem>[];
  var nextId = 1;

  final sysTokens = math.max(120, est(systemPrompt ?? '') + toolSchemaTokens);
  items.add(
    ContextBlockItem(
      id: nextId++,
      kind: ContextBlockKind.system,
      tokens: sysTokens,
      label: toolSchemaTokens > 0 ? 'System & tools' : 'System',
    ),
  );

  if (messages.isEmpty) {
    items.add(
      ContextBlockItem(
        id: nextId++,
        kind: ContextBlockKind.user,
        tokens: 64,
        label: 'Question',
      ),
    );
    return items;
  }

  // Separate older history turns, tool/attachment chunks, and the latest question.
  final lastUserIdx = messages.lastIndexWhere((m) => m.role == 'user');
  var historyTokens = 0;
  var chunkTokens = 0;

  for (var i = 0; i < messages.length; i++) {
    final m = messages[i];
    if (i == lastUserIdx) continue;
    historyTokens += est(m.content) + est(m.thinkingContent ?? '');
    if (m.attachments != null) {
      for (final a in m.attachments!) {
        chunkTokens += est(a.content);
      }
    }
    if (m.toolCalls != null && m.toolCalls!.isNotEmpty) {
      for (final raw in m.toolCalls!) {
        chunkTokens += est(raw);
      }
    }
  }

  if (historyTokens > 0) {
    items.add(
      ContextBlockItem(
        id: nextId++,
        kind: ContextBlockKind.history,
        tokens: historyTokens,
      ),
    );
  }
  if (chunkTokens > 0) {
    items.add(
      ContextBlockItem(
        id: nextId++,
        kind: ContextBlockKind.chunk,
        tokens: chunkTokens,
        label: 'Tools / RAG',
      ),
    );
  }

  final latestTokens =
      lastUserIdx >= 0 ? math.max(32, est(messages[lastUserIdx].content)) : 64;
  items.add(
    ContextBlockItem(
      id: nextId++,
      kind: ContextBlockKind.user,
      tokens: latestTokens,
    ),
  );
  return items;
}

/// Interactive context window packer & visualizer shared across Normal Chat,
/// Code Mode, and the Context Window sheet.
///
/// Shows how System prompt, History, Retrieved/Tool Chunks, and the User's
/// Question compete for the active token limit, highlights overflow with a
/// striped CUT OFF region, supports interactive Attention Fade dimming, and
/// lets the user test or switch window presets (`4K`, `8K`, `16K`, `32K`).
class ContextWindowPacker extends StatefulWidget {
  const ContextWindowPacker({
    super.key,
    this.initialItems,
    this.windows = const [4096, 8192, 16384, 32768],
    this.selectedWindow,
    this.onWindowChanged,
    this.showSimulatorControls = true,
  });

  final List<ContextBlockItem>? initialItems;
  final List<int> windows;
  final int? selectedWindow;
  final ValueChanged<int>? onWindowChanged;
  final bool showSimulatorControls;

  static const List<ContextBlockItem> demoItems = [
    ContextBlockItem(id: 1, kind: ContextBlockKind.system, tokens: 600),
    ContextBlockItem(id: 2, kind: ContextBlockKind.history, tokens: 1800),
    ContextBlockItem(id: 3, kind: ContextBlockKind.chunk, tokens: 900),
    ContextBlockItem(id: 4, kind: ContextBlockKind.chunk, tokens: 900),
    ContextBlockItem(id: 5, kind: ContextBlockKind.chunk, tokens: 900),
    ContextBlockItem(id: 6, kind: ContextBlockKind.user, tokens: 150),
  ];

  @override
  State<ContextWindowPacker> createState() => _ContextWindowPackerState();
}

class _ContextWindowPackerState extends State<ContextWindowPacker> {
  late List<ContextBlockItem> _baseItems;
  late List<ContextBlockItem> _items;
  late int _windowIndex;
  bool _attentionFade = true;

  @override
  void initState() {
    super.initState();
    _baseItems = List<ContextBlockItem>.from(
      widget.initialItems ?? ContextWindowPacker.demoItems,
    );
    _items = List<ContextBlockItem>.from(_baseItems);
    _windowIndex = _indexForWindow(widget.selectedWindow);
  }

  @override
  void didUpdateWidget(covariant ContextWindowPacker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedWindow != null &&
        widget.selectedWindow != oldWidget.selectedWindow) {
      _windowIndex = _indexForWindow(widget.selectedWindow);
    }
  }

  int _indexForWindow(int? target) {
    if (target == null || widget.windows.isEmpty) return 0;
    final exact = widget.windows.indexOf(target);
    if (exact >= 0) return exact;
    var bestIdx = 0;
    var bestDiff = (widget.windows.first - target).abs();
    for (var i = 1; i < widget.windows.length; i++) {
      final diff = (widget.windows[i] - target).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  int get _limit => widget.windows[_windowIndex];

  void _addChunk() {
    HapticFeedback.selectionClick();
    setState(() {
      final nextId =
          _items.fold<int>(0, (prev, el) => math.max(prev, el.id)) + 1;
      final copy = List<ContextBlockItem>.from(_items);
      final insertAt = copy.isEmpty ? 0 : copy.length - 1;
      copy.insert(
        insertAt,
        ContextBlockItem(id: nextId, kind: ContextBlockKind.chunk, tokens: 900),
      );
      _items = copy;
    });
  }

  void _addTurn() {
    HapticFeedback.selectionClick();
    setState(() {
      final nextId =
          _items.fold<int>(0, (prev, el) => math.max(prev, el.id)) + 1;
      final copy = List<ContextBlockItem>.from(_items);
      final chunkAt =
          copy.indexWhere((element) => element.kind == ContextBlockKind.chunk);
      final insertAt =
          chunkAt >= 0 ? chunkAt : (copy.isEmpty ? 0 : copy.length - 1);
      copy.insert(
        insertAt,
        ContextBlockItem(
          id: nextId,
          kind: ContextBlockKind.history,
          tokens: 700,
        ),
      );
      _items = copy;
    });
  }

  void _removeLast() {
    HapticFeedback.selectionClick();
    setState(() {
      final removable = _items.where(
        (x) =>
            x.kind == ContextBlockKind.history ||
            x.kind == ContextBlockKind.chunk,
      );
      if (removable.isEmpty) return;
      final maxId = removable.fold<int>(0, (prev, el) => math.max(prev, el.id));
      _items = _items.where((x) => x.id != maxId).toList();
    });
  }

  void _reset() {
    HapticFeedback.selectionClick();
    setState(() {
      _items = List<ContextBlockItem>.from(_baseItems);
    });
  }

  void _selectWindow(int index) {
    HapticFeedback.selectionClick();
    setState(() => _windowIndex = index);
    widget.onWindowChanged?.call(widget.windows[index]);
  }

  static String _formatNumber(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final remaining = s.length - i;
      if (i > 0 && remaining % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  static String _formatK(int tokens) {
    if (tokens % 1024 == 0) return '${tokens ~/ 1024}K';
    if (tokens % 1000 == 0) return '${tokens ~/ 1000}K';
    return '${(tokens / 1000).toStringAsFixed(1)}K';
  }

  Color _blockColor(
    ContextBlockKind kind,
    ColorScheme colors,
    PocketDesignTokens tokens,
    bool isDark,
  ) {
    return switch (kind) {
      ContextBlockKind.system => Color.lerp(
          colors.primaryContainer, colors.primary, isDark ? 0.45 : 0.32)!,
      ContextBlockKind.history => Color.lerp(colors.surfaceContainerHighest,
          tokens.warning, isDark ? 0.72 : 0.62)!,
      ContextBlockKind.chunk => Color.lerp(colors.surfaceContainerHighest,
          tokens.success, isDark ? 0.68 : 0.56)!,
      ContextBlockKind.user => Color.lerp(
          colors.tertiaryContainer, colors.tertiary, isDark ? 0.42 : 0.34)!,
    };
  }

  double _fadeFor(int start, int tokens, int limit) {
    if (!_attentionFade || limit <= 0) return 1.0;
    final center = (start + tokens / 2.0) / limit;
    if (center >= 1.0) return 1.0;
    return (1.0 - 0.5 * (1.0 - (2.0 * center - 1.0).abs())).clamp(0.45, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration =
        reducedMotion ? Duration.zero : const Duration(milliseconds: 420);
    const animCurve = Cubic(0.2, 0.7, 0.2, 1.0);

    final limit = _limit;
    final total = _items.fold<int>(0, (sum, item) => sum + item.tokens);
    final scale = math.max(total, limit).clamp(1, 1 << 30);
    final over = math.max(0, total - limit);

    var acc = 0;
    final positioned = <({ContextBlockItem item, int start})>[];
    for (final item in _items) {
      positioned.add((item: item, start: acc));
      acc += item.tokens;
    }
    final questionCut = positioned.isNotEmpty &&
        positioned.last.item.kind == ContextBlockKind.user &&
        positioned.last.start + positioned.last.item.tokens > limit;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? colors.surfaceBright.withValues(alpha: 0.05)
            : colors.surfaceContainerLow.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.36),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Context Window Packer',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _formatNumber(total),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: over > 0 ? colors.error : colors.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    TextSpan(
                      text: ' / ${_formatNumber(limit)} tok',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // Visual track + animated limit line + striped CUT OFF region
          LayoutBuilder(
            builder: (context, constraints) {
              final trackW = constraints.maxWidth;
              final limitX = (limit / scale) * trackW;
              final cutLeft = limitX.clamp(0.0, trackW);

              return SizedBox(
                height: 76,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Hatched track + proportional blocks
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 68,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: _TrackHatchPainter(
                            lineColor:
                                colors.outlineVariant.withValues(alpha: 0.45),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.outlineVariant
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                            child: Stack(
                              children: [
                                Row(
                                  children: [
                                    for (final entry in positioned)
                                      _ContextTrackBlock(
                                        key: ValueKey(entry.item.id),
                                        width: (entry.item.tokens / scale) *
                                            trackW,
                                        widthFraction:
                                            entry.item.tokens / scale,
                                        label: entry.item.displayLabel,
                                        tokensText:
                                            _formatNumber(entry.item.tokens),
                                        color: _blockColor(
                                          entry.item.kind,
                                          colors,
                                          tokens,
                                          isDark,
                                        ),
                                        dividerColor: colors.surface,
                                        opacity: _fadeFor(
                                          entry.start,
                                          entry.item.tokens,
                                          limit,
                                        ),
                                        duration: animDuration,
                                        curve: animCurve,
                                      ),
                                  ],
                                ),
                                if (over > 0)
                                  AnimatedPositioned(
                                    duration: animDuration,
                                    curve: animCurve,
                                    left: cutLeft,
                                    right: 0,
                                    top: 0,
                                    bottom: 0,
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _CutoffHatchPainter(
                                          stripeColor: colors.error
                                              .withValues(alpha: 0.42),
                                          borderColor: colors.error,
                                        ),
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.error,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              'CUT OFF',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.onError,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.7,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Animated limit marker line & pill label
                    AnimatedPositioned(
                      duration: animDuration,
                      curve: animCurve,
                      left: (limitX - 1).clamp(0.0, math.max(0.0, trackW - 2)),
                      top: -22,
                      bottom: 2,
                      child: IgnorePointer(
                        child: Container(
                          width: 2,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: animDuration,
                      curve: animCurve,
                      right: (trackW - limitX + 6)
                          .clamp(0.0, math.max(0.0, trackW - 76)),
                      top: -22,
                      child: IgnorePointer(
                        child: Text(
                          '${_formatK(limit)} window',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),

          // Status line
          Text(
            over > 0
                ? '${_formatNumber(over)} tokens do not fit.${questionCut ? ' Includes your latest question.' : ''}'
                : 'Everything fits inside the ${_formatK(limit)} context window.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: over > 0 ? colors.error : tokens.success,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),

          if (widget.showSimulatorControls) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _PackerPillButton(
                  label: 'Add chunk',
                  dotColor: _blockColor(
                    ContextBlockKind.chunk,
                    colors,
                    tokens,
                    isDark,
                  ),
                  onTap: _addChunk,
                ),
                _PackerPillButton(
                  label: 'Add turn',
                  dotColor: _blockColor(
                    ContextBlockKind.history,
                    colors,
                    tokens,
                    isDark,
                  ),
                  onTap: _addTurn,
                ),
                _PackerPillButton(
                  label: 'Remove last',
                  onTap: _removeLast,
                ),
                _PackerPillButton(
                  label: 'Reset',
                  onTap: _reset,
                ),
              ],
            ),
          ],

          const SizedBox(height: 10),

          // Window presets + Attention fade toggle
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Window',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              for (var i = 0; i < widget.windows.length; i++)
                _PackerPillButton(
                  label: _formatK(widget.windows[i]),
                  selected: i == _windowIndex,
                  onTap: () => _selectWindow(i),
                ),
              _PackerPillButton(
                label: 'Attention fade',
                selected: _attentionFade,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _attentionFade = !_attentionFade);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContextTrackBlock extends StatelessWidget {
  const _ContextTrackBlock({
    super.key,
    required this.width,
    required this.widthFraction,
    required this.label,
    required this.tokensText,
    required this.color,
    required this.dividerColor,
    required this.opacity,
    required this.duration,
    required this.curve,
  });

  final double width;
  final double widthFraction;
  final String label;
  final String tokensText;
  final Color color;
  final Color dividerColor;
  final double opacity;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final fg = color.computeLuminance() > 0.45
        ? (isDark ? colors.surface : colors.onSurface)
        : (isDark ? colors.onSurface : colors.surface);

    return AnimatedContainer(
      duration: duration,
      curve: curve,
      width: width.clamp(0.0, double.infinity),
      height: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: color.withValues(alpha: opacity),
        border: Border(
          right: BorderSide(color: dividerColor, width: 2),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: widthFraction > 0.11 ? 8 : 0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widthFraction > 0.12)
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          if (widthFraction > 0.18)
            Text(
              tokensText,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg.withValues(alpha: 0.78),
                fontSize: 10.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

class _PackerPillButton extends StatelessWidget {
  const _PackerPillButton({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.dotColor,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: selected
          ? colors.onSurface
          : colors.onSurface.withValues(alpha: 0.07),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? colors.onSurface
              : colors.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: selected ? colors.surface : colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackHatchPainter extends CustomPainter {
  const _TrackHatchPainter({required this.lineColor});

  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TrackHatchPainter old) =>
      old.lineColor != lineColor;
}

class _CutoffHatchPainter extends CustomPainter {
  const _CutoffHatchPainter({
    required this.stripeColor,
    required this.borderColor,
  });

  final Color stripeColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = stripeColor.withValues(alpha: 0.22);
    canvas.drawRect(Offset.zero & size, bg);

    final stripe = Paint()
      ..color = stripeColor
      ..strokeWidth = 4;
    for (double x = -size.height; x < size.width + size.height; x += 12) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        stripe,
      );
    }
    final border = Paint()
      ..color = borderColor
      ..strokeWidth = 2;
    canvas.drawLine(Offset.zero, Offset(0, size.height), border);
  }

  @override
  bool shouldRepaint(covariant _CutoffHatchPainter old) =>
      old.stripeColor != stripeColor || old.borderColor != borderColor;
}
