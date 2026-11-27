import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../design_system/components/agent_orb.dart';
import 'thinking_steps_sheet.dart';

/// One step of a model's reasoning: a short headline and the text under it.
@immutable
class ThinkingStep {
  const ThinkingStep({required this.title, required this.body});

  /// A few words in the style "Checking the units".
  final String title;

  /// The reasoning text for this step (may be empty for heading-only steps).
  final String body;

  @override
  bool operator ==(Object other) =>
      other is ThinkingStep && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(title, body);
}

/// Splits raw reasoning text into steps.
///
/// Paragraphs (blank-line separated) become steps. A paragraph that starts
/// with a heading (`**Title**`, `## Title` or a short `Title:` line) uses that
/// heading as its title; otherwise a title is written from its first sentence.
/// A single long paragraph is grouped into steps of two sentences.
List<ThinkingStep> parseThinkingSteps(String raw) {
  final text =
      raw.replaceAll(RegExp(r'</?think>'), '').replaceAll('\r\n', '\n').trim();
  if (text.isEmpty) return const [];

  var blocks = text
      .split(RegExp(r'\n\s*\n'))
      .map((block) => block.trim())
      .where((block) => block.isNotEmpty)
      .toList();

  // One block written as separate lines: each line is a step.
  if (blocks.length == 1 && blocks.first.contains('\n')) {
    blocks = blocks.first
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  // One long paragraph: group sentences so the headline still moves.
  if (blocks.length == 1) {
    final sentences = _splitSentences(blocks.first);
    if (sentences.length > 2) {
      blocks = [
        for (var i = 0; i < sentences.length; i += 2)
          sentences.skip(i).take(2).join(' '),
      ];
    }
  }

  final steps = <ThinkingStep>[];
  for (final block in blocks) {
    final step = _stepFromBlock(block);
    if (step != null) steps.add(step);
  }
  return steps;
}

ThinkingStep? _stepFromBlock(String block) {
  final lines = block.split('\n');
  final first = lines.first.trim();
  final heading = _headingOf(first);
  if (heading != null) {
    final body = _plain(lines.skip(1).join('\n'));
    if (heading.isEmpty && body.isEmpty) return null;
    return ThinkingStep(
      title: heading.isEmpty ? headlineFor(body) : heading,
      body: body,
    );
  }
  final body = _plain(block);
  if (body.isEmpty) return null;
  return ThinkingStep(title: headlineFor(body), body: body);
}

/// Returns the heading text when [line] is a heading, or null.
String? _headingOf(String line) {
  final bold = RegExp(r'^\*\*(.+?)\*\*:?$').firstMatch(line);
  if (bold != null) return _plain(bold.group(1)!);
  final hash = RegExp(r'^#{1,6}\s+(.+)$').firstMatch(line);
  if (hash != null) return _plain(hash.group(1)!);
  if (line.length <= 48 &&
      line.endsWith(':') &&
      !line.contains('. ') &&
      line.split(' ').length <= 7) {
    return _plain(line.substring(0, line.length - 1));
  }
  return null;
}

/// Removes markdown decoration and list markers.
String _plain(String text) => text
    .split('\n')
    .map(
      (line) => line
          .replaceFirst(RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+'), '')
          .replaceAll(RegExp(r'\*\*|__|`'), '')
          .trimRight(),
    )
    .where((line) => line.trim().isNotEmpty)
    .join('\n')
    .trim();

List<String> _splitSentences(String text) {
  final sentences = <String>[];
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    buffer.write(char);
    final endsSentence = char == '.' || char == '!' || char == '?';
    if (endsSentence && i + 1 < text.length && text[i + 1].trim().isEmpty) {
      final sentence = buffer.toString().trim();
      if (sentence.isNotEmpty) sentences.add(sentence);
      buffer.clear();
    }
  }
  final tail = buffer.toString().trim();
  if (tail.isNotEmpty) sentences.add(tail);
  return sentences;
}

final _filler = RegExp(
  r'^(?:okay|ok|alright|all right|so|hmm+|well|now|first(?:ly)?|next|then|'
  r'also|wait|right|great|good|oh|ah|but|and|actually|anyway|maybe|perhaps|hmm)\b[,.!:]?\s*',
  caseSensitive: false,
);
final _intent = RegExp(
  r"^(?:let me|let's|i need to|i should|i'll|i will|i want to|i have to|"
  r"i must|i can|i'm going to|i am going to|we need to|we should|"
  r"maybe i should|perhaps i should|i think i should|i'd|i would)\s+"
  r"([a-z]+)\b(.*)$",
  caseSensitive: false,
);
final _progressive = RegExp(
  r"^(?:i'm|i am|we're|we are)\s+([a-z]+ing)\b(.*)$",
  caseSensitive: false,
);
final _userSaid = RegExp(
  r'^the user (?:just )?(?:said|wrote|sent|typed|greeted|replied|messaged)\b',
  caseSensitive: false,
);

/// "The subject is/are …" with a short subject.
final _statement = RegExp(
  r'^(the |this |that |these |those |its |their )?'
  r"([A-Za-z0-9'][\w' -]{1,38}?)\s+(?:is|are|was|were|means|includes|has)\b",
  caseSensitive: false,
);
final _userAsks = RegExp(
  r'^the user (?:is asking|asks|asked|wants|would like|needs|is looking|'
  r'is trying|requested|request)\b',
  caseSensitive: false,
);

/// Writes a short headline ("Checking the units") from a reasoning passage.
String headlineFor(String passage) {
  var sentence = passage.trim().split('\n').first;
  final sentences = _splitSentences(sentence);
  if (sentences.isNotEmpty) sentence = sentences.first;

  for (var i = 0; i < 3; i++) {
    final stripped = sentence.replaceFirst(_filler, '');
    if (stripped == sentence) break;
    sentence = stripped;
  }
  sentence = sentence.trim();
  if (sentence.isEmpty) return 'Thinking';

  if (_userSaid.hasMatch(sentence)) return 'Reading the message';
  if (_userAsks.hasMatch(sentence)) return 'Understanding the request';

  final intent = _intent.firstMatch(sentence);
  final progressive = _progressive.firstMatch(sentence);
  final statement = _statement.firstMatch(sentence);
  if (intent != null) {
    sentence = '${_gerund(intent.group(1)!)}${intent.group(2)}';
  } else if (progressive != null) {
    sentence = '${progressive.group(1)!.toLowerCase()}${progressive.group(2)}';
  } else if (statement != null) {
    // "The Pomodoro Technique is a time…" → "Recalling the Pomodoro Technique"
    final article = statement.group(1)?.toLowerCase().trim();
    final subject = statement.group(2)!.trim();
    sentence =
        'Recalling ${article == null || article.isEmpty ? '' : '$article '}'
        '$subject';
  }

  // Keep the first clause, at most six words.
  final clause = sentence.split(RegExp(r'[,;:(—–]|\s-\s')).first.trim();
  if (clause.split(' ').length >= 2) sentence = clause;
  // Stop at a joining word too, when enough is left to stand on its own.
  final join = RegExp(
    r'\s(?:and|but|so|because|since|which|while|then|or)\s',
    caseSensitive: false,
  ).firstMatch(sentence);
  if (join != null &&
      sentence.substring(0, join.start).split(' ').length >= 2) {
    sentence = sentence.substring(0, join.start);
  }
  var words = sentence.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.length > 6) words = words.take(6);
  var headline = words.join(' ').replaceAll(RegExp(r'[.!?…,]+$'), '').trim();
  if (headline.isEmpty) return 'Thinking';
  headline = headline[0].toUpperCase() + headline.substring(1);
  return headline;
}

const _irregularGerunds = {
  'be': 'being',
  'see': 'seeing',
  'go': 'going',
  'do': 'doing',
  'run': 'running',
  'get': 'getting',
  'put': 'putting',
  'set': 'setting',
  'plan': 'planning',
  'begin': 'beginning',
  'stop': 'stopping',
  'sit': 'sitting',
  'cut': 'cutting',
  'dig': 'digging',
  'map': 'mapping',
  'jot': 'jotting',
  'lie': 'lying',
  'die': 'dying',
  'tie': 'tying',
};

String _gerund(String verb) {
  final lower = verb.toLowerCase();
  final irregular = _irregularGerunds[lower];
  if (irregular != null) return irregular;
  if (lower.endsWith('ing')) return lower;
  if (lower.endsWith('ee') || lower.endsWith('ye') || lower.endsWith('oe')) {
    return '${lower}ing';
  }
  if (lower.endsWith('e') && lower.length > 2) {
    return '${lower.substring(0, lower.length - 1)}ing';
  }
  return '${lower}ing';
}

/// The live "the model is reasoning" view.
///
/// A petal orb and the current step's headline sit on one line; a slim rail
/// hangs under the orb with the newest reasoning text beside it. New headlines
/// slide up over the old ones, the text keeps its newest lines in view, and the
/// last characters fade in as they stream.
class LiveThinking extends StatelessWidget {
  const LiveThinking({
    super.key,
    required this.thinking,
    this.fontSize = 16,
  });

  final String thinking;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final steps = parseThinkingSteps(thinking);
    final current = steps.isEmpty ? null : steps.last;
    return ThinkingHeadline(
      title: current?.title ?? 'Thinking',
      orbState: AgentOrbState.reasoning,
      fontSize: fontSize,
      body: current == null || current.body.isEmpty
          ? null
          : _StreamingTail(
              key: ValueKey(steps.length),
              text: current.body,
              fontSize: fontSize,
            ),
    );
  }
}

/// Orb + animated headline, with an optional rail and body underneath.
class ThinkingHeadline extends StatelessWidget {
  const ThinkingHeadline({
    super.key,
    required this.title,
    this.body,
    this.orbState = AgentOrbState.waiting,
    this.fontSize = 16,
    this.shimmer = true,
  });

  final String title;
  final Widget? body;
  final AgentOrbState orbState;
  final double fontSize;
  final bool shimmer;

  static const double orbSize = 22;
  static const double gap = 12;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(
      fontSize: fontSize * 0.98,
      fontWeight: FontWeight.w500,
      color: colors.onSurfaceVariant,
      height: 1.3,
      letterSpacing: -0.1,
    );

    return Semantics(
      liveRegion: true,
      label: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 30,
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: AgentOrb(
                    key: ValueKey(orbState),
                    state: orbState,
                    size: orbSize,
                  ),
                ),
                const SizedBox(width: gap),
                Expanded(
                  child: ClipRect(
                    child: _SlidingTitle(
                      title: title,
                      style: titleStyle,
                      shimmer: shimmer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (body != null)
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topLeft,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      left: orbSize + gap,
                      top: 4,
                      bottom: 2,
                    ),
                    child: body,
                  ),
                  // The rail hangs from the orb and runs the height of the text.
                  Positioned(
                    left: orbSize / 2 - 0.75,
                    top: 6,
                    bottom: 4,
                    child: const _Rail(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 1.5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.primary,
            colors.outlineVariant.withValues(alpha: 0.9),
            colors.outlineVariant.withValues(alpha: 0.5),
          ],
          stops: const [0, 0.35, 1],
        ),
      ),
    );
  }
}

/// New titles rise in from below while the old one drifts up and fades.
class _SlidingTitle extends StatelessWidget {
  const _SlidingTitle({
    required this.title,
    required this.style,
    required this.shimmer,
  });

  final String title;
  final TextStyle? style;
  final bool shimmer;

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(title);
    Widget text = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (shimmer) text = ShimmerText(child: text);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) {
        final incoming = child.key == key;
        final offset = Tween<Offset>(
          begin: incoming ? const Offset(0, 0.7) : const Offset(0, -0.7),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
      child: KeyedSubtree(key: key, child: text),
    );
  }
}

/// A soft highlight that sweeps across text every few seconds.
class ShimmerText extends StatefulWidget {
  const ShimmerText({super.key, required this.child});

  final Widget child;

  @override
  State<ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<ShimmerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (!_controller.isAnimating) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (rect) {
            final center = -0.4 + 1.8 * t;
            return LinearGradient(
              colors: [
                colors.onSurfaceVariant,
                colors.onSurface,
                colors.onSurfaceVariant,
              ],
              stops: [
                (center - 0.18).clamp(0.0, 1.0),
                center.clamp(0.0, 1.0),
                (center + 0.18).clamp(0.0, 1.0),
              ],
            ).createShader(rect);
          },
          child: child,
        );
      },
    );
  }
}

/// Streams reasoning text: keeps the newest lines visible inside a short
/// window, fades the oldest visible line at the top, and fades the last few
/// characters so new text appears to ink in.
class _StreamingTail extends StatelessWidget {
  const _StreamingTail({
    super.key,
    required this.text,
    required this.fontSize,
  });

  final String text;
  final double fontSize;

  static const int _maxLines = 4;
  static const int _inkChars = 8;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.bodyMedium!.copyWith(
      fontSize: fontSize * 0.9,
      height: 1.5,
      color: colors.onSurfaceVariant.withValues(alpha: 0.9),
    );
    final flat = text.replaceAll('\n', ' ');

    final inkStart = flat.length > _inkChars ? flat.length - _inkChars : 0;
    final spans = <InlineSpan>[TextSpan(text: flat.substring(0, inkStart))];
    final tail = flat.substring(inkStart);
    for (var i = 0; i < tail.length; i++) {
      final fade = 1 - (i + 1) / (tail.length + 1);
      spans.add(
        TextSpan(
          text: tail[i],
          style: style.copyWith(color: style.color!.withValues(alpha: fade)),
        ),
      );
    }
    final rich = Text.rich(TextSpan(style: style, children: spans));

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: flat, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final lineHeight = painter.preferredLineHeight;
        final overflows = painter.height > lineHeight * _maxLines + 1;
        painter.dispose();
        if (!overflows) return rich;

        final window = lineHeight * _maxLines;
        return SizedBox(
          height: window,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colors.surface.withValues(alpha: 0),
                colors.surface,
              ],
              stops: const [0, 0.32],
            ).createShader(rect),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.bottomLeft,
                minHeight: 0,
                maxHeight: double.infinity,
                child: rich,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The settled "Show thinking ›" row under a finished (or answering) reply.
/// Opens the step-by-step sheet.
class ShowThinkingButton extends StatelessWidget {
  const ShowThinkingButton({
    super.key,
    required this.thinking,
    this.fontSize = 16,
  });

  final String thinking;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = theme.textTheme.bodyLarge?.copyWith(
      fontSize: fontSize * 0.98,
      fontWeight: FontWeight.w500,
      color: colors.onSurfaceVariant,
      height: 1.3,
    );

    return Semantics(
      button: true,
      label: 'Show thinking',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          showThinkingStepsSheet(context, thinking);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AgentOrb(
                  size: ThinkingHeadline.orbSize,
                  state: AgentOrbState.reasoning,
                  paused: true,
                ),
                const SizedBox(width: ThinkingHeadline.gap),
                Text('Show thinking', style: label),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
