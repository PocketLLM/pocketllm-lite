import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../design_system/components/agent_orb.dart';
import '../../domain/models/chat_message.dart';
import 'thinking_trace.dart';

// ---------------------------------------------------------------------------
// Tool messages → activities

const String toolCallPrefix = '🔧 [TOOL_CALL]';
const String toolResponsePrefix = '🔧 [TOOL_RESPONSE]';

bool isToolMessage(ChatMessage message) =>
    message.content.startsWith(toolCallPrefix) ||
    message.content.startsWith(toolResponsePrefix);

/// One tool call and, once it has run, its result.
class ToolActivity {
  ToolActivity({required this.name, required this.arguments, this.result});

  final String name;
  final String arguments;
  String? result;

  bool get done => result != null;

  bool get failed {
    final r = result?.trimLeft().toLowerCase();
    if (r == null) return false;
    return r.startsWith('error') ||
        r.startsWith('failed') ||
        r.contains('"error":');
  }

  Map<String, dynamic> get argumentMap {
    try {
      final decoded = jsonDecode(arguments);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return const {};
  }
}

/// Pairs tool call and response messages, in order.
List<ToolActivity> parseToolActivities(Iterable<ChatMessage> messages) {
  final out = <ToolActivity>[];
  for (final message in messages) {
    final content = message.content;
    if (content.startsWith(toolCallPrefix)) {
      final body = content.substring(toolCallPrefix.length).trim();
      final newline = body.indexOf('\n');
      out.add(
        ToolActivity(
          name: (newline < 0 ? body : body.substring(0, newline)).trim(),
          arguments: newline < 0 ? '' : body.substring(newline + 1).trim(),
        ),
      );
    } else if (content.startsWith(toolResponsePrefix)) {
      final body = content.substring(toolResponsePrefix.length).trim();
      final newline = body.indexOf('\n');
      final name = (newline < 0 ? body : body.substring(0, newline)).trim();
      final result = newline < 0 ? '' : body.substring(newline + 1).trim();
      final open = out.lastWhere(
        (a) => !a.done && a.name == name,
        orElse: () => out.lastWhere(
          (a) => !a.done,
          orElse: () => ToolActivity(name: name, arguments: ''),
        ),
      );
      if (!out.contains(open)) out.add(open);
      open.result = result;
    }
  }
  return out;
}

/// Label, icon and one-line detail for a tool, like "Web · rust async".
({String label, IconData icon, String detail, bool mono}) toolChipContent(
  ToolActivity tool,
) {
  final args = tool.argumentMap;
  String pick(List<String> keys) {
    for (final key in keys) {
      final value = args[key];
      if (value is String && value.trim().isNotEmpty) return singleLine(value);
      if (value is num) return value.toString();
    }
    for (final value in args.values) {
      if (value is String && value.trim().isNotEmpty) return singleLine(value);
    }
    return '';
  }

  switch (tool.name) {
    case 'web_search':
      return (
        label: 'Web',
        icon: LucideIcons.globe,
        detail: pick(['query', 'q']),
        mono: false,
      );
    case 'wikipedia_search':
      return (
        label: 'Wikipedia',
        icon: LucideIcons.bookOpen,
        detail: pick(['query']),
        mono: false,
      );
    case 'arxiv_search':
      return (
        label: 'arXiv',
        icon: LucideIcons.graduationCap,
        detail: pick(['query']),
        mono: false,
      );
    case 'fetch_url':
      return (
        label: 'Read',
        icon: LucideIcons.fileText,
        detail: pick(['url']),
        mono: true,
      );
    case 'open_url':
      final url = pick(['url']);
      return (
        label: 'Open',
        icon: LucideIcons.externalLink,
        detail: Uri.tryParse(url)?.host.isNotEmpty == true
            ? Uri.parse(url).host
            : url,
        mono: false,
      );
    case 'calculator':
      return (
        label: 'Calculate',
        icon: LucideIcons.calculator,
        detail: pick(['expression', 'input']),
        mono: true,
      );
    case 'notes':
      return (
        label: 'Notes',
        icon: LucideIcons.notebookPen,
        detail: pick(['title', 'action', 'query']),
        mono: false,
      );
    case 'reminders':
      return (
        label: 'Reminder',
        icon: LucideIcons.bellRing,
        detail: pick(['title', 'text', 'when']),
        mono: false,
      );
    case 'clipboard':
      return (
        label: 'Clipboard',
        icon: LucideIcons.clipboard,
        detail: pick(['action', 'text']),
        mono: false,
      );
    case 'draft_email':
      return (
        label: 'Draft email',
        icon: LucideIcons.mail,
        detail: pick(['subject', 'to']),
        mono: false,
      );
    case 'system_info':
      return (
        label: 'System',
        icon: LucideIcons.cpu,
        detail: pick(['kind', 'type']),
        mono: true,
      );
    case 'shell_exec':
      return (
        label: 'Shell',
        icon: LucideIcons.terminal,
        detail: pick(['command', 'title']),
        mono: true,
      );
    case 'workspace_write':
      return (
        label: 'Write',
        icon: LucideIcons.filePenLine,
        detail: pick(['path']),
        mono: true,
      );
    case 'workspace_read':
      return (
        label: 'Read',
        icon: LucideIcons.fileCode,
        detail: pick(['path']),
        mono: true,
      );
    case 'surface_artifact':
      return (
        label: 'Artifact',
        icon: LucideIcons.paperclip,
        detail: pick(['path']),
        mono: true,
      );
    default:
      return (
        label: 'Tool',
        icon: LucideIcons.wrench,
        detail: tool.name,
        mono: true,
      );
  }
}

String singleLine(String text) =>
    text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');

String _plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

/// "Searched 2 times · opened 1 page · 1 failed" for a group of tools.
String toolGroupSummary(List<ToolActivity> tools) {
  var searches = 0, opens = 0, calcs = 0, other = 0, failed = 0;
  for (final tool in tools) {
    if (tool.failed) failed++;
    switch (tool.name) {
      case 'web_search':
      case 'wikipedia_search':
      case 'arxiv_search':
        searches++;
      case 'open_url':
      case 'fetch_url':
        opens++;
      case 'calculator':
        calcs++;
      default:
        other++;
    }
  }
  final segments = <String>[
    if (searches > 0) 'searched ${_plural(searches, 'time', 'times')}',
    if (opens > 0) 'opened ${_plural(opens, 'page', 'pages')}',
    if (calcs > 0) 'ran ${_plural(calcs, 'calculation', 'calculations')}',
    if (other > 0) 'used ${_plural(other, 'tool', 'tools')}',
    if (failed > 0) '$failed failed',
  ];
  final text = segments.join(' · ');
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// Web pages a tool result mentions, for the source chips.
List<Uri> sourcesIn(String? text) {
  if (text == null) return const [];
  final seen = <String>{};
  final out = <Uri>[];
  for (final match in RegExp(r'https?://[^\s)\]"<>]+').allMatches(text)) {
    final uri =
        Uri.tryParse(match.group(0)!.replaceAll(RegExp(r'[.,;]+$'), ''));
    if (uri == null || uri.host.isEmpty || !seen.add(uri.host)) continue;
    out.add(uri);
    if (out.length == 6) break;
  }
  return out;
}

// ---------------------------------------------------------------------------
// Trace nodes

sealed class TraceNode {
  const TraceNode();
}

class ThoughtNode extends TraceNode {
  const ThoughtNode(this.text);
  final String text;
}

class ToolNode extends TraceNode {
  const ToolNode(this.tool);
  final ToolActivity tool;
}

// Geometry, from the reference rail (all logical pixels).
const double _rowHeight = 34;
const double _headerHeight = 30;
const double _trunkX = 12.5;
const double _bendRadius = 6;
const double _branchEndX = 28;
const double _iconLeft = 32;
const double _iconSize = 16;
const double _contentLeft = 58;
const Duration _fold = Duration(milliseconds: 160);
const Curve _foldCurve = Cubic(0.23, 1, 0.32, 1);

/// The detailed activity view: a summary header that shimmers while the model
/// works, and a rail tree with one row per thought or tool call. Each row can
/// open to show what was asked and what came back. Open while live; folds
/// away once the work settles unless the person opened it.
class ActivityTrace extends StatefulWidget {
  const ActivityTrace({
    super.key,
    required this.nodes,
    this.live = false,
    this.initiallyExpanded,
    this.onOpenUrl,
  });

  final List<TraceNode> nodes;
  final bool live;
  final bool? initiallyExpanded;
  final ValueChanged<Uri>? onOpenUrl;

  @override
  State<ActivityTrace> createState() => _ActivityTraceState();
}

class _ActivityTraceState extends State<ActivityTrace> {
  late bool? _manual = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final nodes = widget.nodes;
    final tools = [
      for (final n in nodes)
        if (n is ToolNode) n.tool
    ];
    final hasThought = nodes.any((n) => n is ThoughtNode);
    final summary = toolGroupSummary(tools);
    final lastIsThought = nodes.isNotEmpty && nodes.last is ThoughtNode;
    final title = summary.isNotEmpty
        ? summary
        : widget.live
            ? (lastIsThought ? 'Thinking…' : 'Working…')
            : (hasThought ? 'Thought it through' : 'Worked');
    final expanded = _manual ?? widget.live;

    final titleStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: widget.live ? FontWeight.w600 : FontWeight.w500,
      height: 1.3,
    );
    Widget titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: titleStyle,
    );
    if (widget.live) titleText = ShimmerText(child: titleText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          label: title,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _manual = !expanded);
            },
            child: SizedBox(
              height: _headerHeight + 14,
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    child: AnimatedRotation(
                      turns: expanded ? 0 : -0.25,
                      duration: _fold,
                      curve: _foldCurve,
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: titleText),
                ],
              ),
            ),
          ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: _fold,
            curve: _foldCurve,
            alignment: Alignment.topLeft,
            child: AnimatedOpacity(
              duration: _fold,
              opacity: expanded ? 1 : 0,
              child: expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < nodes.length; i++)
                          _StaggerIn(
                            key: ValueKey('row-$i'),
                            index: i,
                            child: switch (nodes[i]) {
                              ThoughtNode(:final text) => _ThoughtRow(
                                  text: text,
                                  first: i == 0,
                                  last: i == nodes.length - 1,
                                  active: widget.live && i == nodes.length - 1,
                                ),
                              ToolNode(:final tool) => _ToolRow(
                                  tool: tool,
                                  first: i == 0,
                                  last: i == nodes.length - 1,
                                  active: widget.live && !tool.done,
                                  onOpenUrl: widget.onOpenUrl,
                                ),
                            },
                          ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fade and lift each row in, one after another.
class _StaggerIn extends StatefulWidget {
  const _StaggerIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<_StaggerIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final delay = 90 + 65 * widget.index.clamp(0, 8);
    _timer = Timer(Duration(milliseconds: delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _timer?.cancel();
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.16, 1, 0.3, 1),
    );
    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 4 * (1 - curved.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Trunk, elbow and branch for one row, painted in one coordinate space so
/// the joints meet without half-pixel steps.
class _RailPainter extends CustomPainter {
  _RailPainter({
    required this.color,
    required this.hasPredecessor,
    required this.continues,
  });

  final Color color;
  final bool hasPredecessor;
  final bool continues;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    const branchY = _rowHeight / 2;
    const bendY = branchY - _bendRadius;
    canvas.drawLine(
      Offset(_trunkX, hasPredecessor ? 0 : -14),
      const Offset(_trunkX, bendY),
      paint,
    );
    final path = Path()
      ..moveTo(_trunkX, bendY)
      ..quadraticBezierTo(_trunkX, branchY, _trunkX + _bendRadius, branchY)
      ..lineTo(_branchEndX, branchY);
    canvas.drawPath(path, paint);
    if (continues) {
      canvas.drawLine(
        const Offset(_trunkX, bendY),
        Offset(_trunkX, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RailPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.hasPredecessor != hasPredecessor ||
      oldDelegate.continues != continues;
}

/// One rail row: icon at the branch tip, a label and detail, and an optional
/// fold with the full content.
class _RailRow extends StatelessWidget {
  const _RailRow({
    required this.first,
    required this.last,
    required this.failed,
    required this.icon,
    required this.label,
    required this.open,
    required this.onToggle,
    this.labelSuffix,
    this.detail,
    this.monoDetail = false,
    this.body,
  });

  final bool first;
  final bool last;
  final bool failed;
  final Widget icon;
  final String label;
  final Widget? labelSuffix;
  final String? detail;
  final bool monoDetail;
  final bool open;
  final VoidCallback? onToggle;
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final railColor =
        failed ? colors.error.withValues(alpha: 0.55) : colors.outlineVariant;
    final labelColor = failed ? colors.error : colors.onSurfaceVariant;
    final expandable = body != null && onToggle != null;

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _RailPainter(
              color: railColor,
              hasPredecessor: !first,
              continues: !last || open,
            ),
          ),
        ),
        Positioned(
          left: _iconLeft,
          top: _rowHeight / 2 - _iconSize / 2,
          width: _iconSize + 2,
          height: _iconSize + 2,
          child: Center(child: icon),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: _contentLeft),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: expandable
                    ? () {
                        HapticFeedback.selectionClick();
                        onToggle!();
                      }
                    : null,
                child: SizedBox(
                  height: _rowHeight,
                  child: Row(
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: labelColor,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                      if (labelSuffix != null) ...[
                        const SizedBox(width: 6),
                        labelSuffix!,
                      ],
                      if (detail != null && detail!.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest
                                  .withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              detail!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurface.withValues(alpha: 0.85),
                                fontFamily: monoDetail ? 'monospace' : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (expandable)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(
                            open
                                ? Icons.expand_more_rounded
                                : Icons.chevron_right_rounded,
                            size: 18,
                            color:
                                colors.onSurfaceVariant.withValues(alpha: 0.75),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (body != null)
              ClipRect(
                child: AnimatedSize(
                  duration: _fold,
                  curve: _foldCurve,
                  alignment: Alignment.topLeft,
                  child: open
                      ? Padding(
                          padding: const EdgeInsets.only(
                            left: _contentLeft,
                            bottom: 8,
                          ),
                          child: body,
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ToolRow extends StatefulWidget {
  const _ToolRow({
    required this.tool,
    required this.first,
    required this.last,
    required this.active,
    this.onOpenUrl,
  });

  final ToolActivity tool;
  final bool first;
  final bool last;
  final bool active;
  final ValueChanged<Uri>? onOpenUrl;

  @override
  State<_ToolRow> createState() => _ToolRowState();
}

class _ToolRowState extends State<_ToolRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tool = widget.tool;
    final chip = toolChipContent(tool);
    final failed = tool.failed;
    final sources =
        const {'web_search', 'wikipedia_search', 'arxiv_search'}.contains(
      tool.name,
    )
            ? sourcesIn(tool.result)
            : const <Uri>[];

    final icon = widget.active
        ? AgentOrb(
            state: tool.name == 'web_search'
                ? AgentOrbState.searching
                : AgentOrbState.working,
            size: 18,
          )
        : Icon(
            chip.icon,
            size: _iconSize,
            color: failed ? colors.error : colors.onSurfaceVariant,
          );

    return _RailRow(
      first: widget.first,
      last: widget.last,
      failed: failed,
      icon: icon,
      label: chip.label,
      detail: chip.detail,
      monoDetail: chip.mono,
      open: _open,
      onToggle: () => setState(() => _open = !_open),
      body: _ToolBody(
        tool: tool,
        sources: sources,
        onOpenUrl: widget.onOpenUrl,
      ),
    );
  }
}

/// What was asked (tertiary outline) and what came back (primary outline),
/// in monospace blocks, plus source chips for web results.
class _ToolBody extends StatelessWidget {
  const _ToolBody({required this.tool, required this.sources, this.onOpenUrl});

  final ToolActivity tool;
  final List<Uri> sources;
  final ValueChanged<Uri>? onOpenUrl;

  static const int _maxLines = 24;

  String _pretty(String raw) {
    try {
      return const JsonEncoder.withIndent('  ').convert(jsonDecode(raw));
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tool.arguments.isNotEmpty)
          _CodeBlock(
            title: 'Input',
            text: _pretty(tool.arguments),
            border: colors.tertiary,
            maxLines: _maxLines,
          ),
        if (tool.result != null) ...[
          const SizedBox(height: 8),
          _CodeBlock(
            title: tool.failed ? 'Error' : 'Output',
            text: _pretty(tool.result!),
            border: tool.failed ? colors.error : colors.primary,
            maxLines: _maxLines,
          ),
        ],
        if (sources.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final uri in sources)
                ActionChip(
                  avatar: Icon(
                    LucideIcons.globe,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  label: Text(
                    uri.host.replaceFirst('www.', ''),
                    style: theme.textTheme.labelSmall,
                  ),
                  visualDensity: VisualDensity.compact,
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: colors.outlineVariant.withValues(alpha: 0.6),
                  ),
                  onPressed: onOpenUrl == null ? null : () => onOpenUrl!(uri),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock({
    required this.title,
    required this.text,
    required this.border,
    required this.maxLines,
  });

  final String title;
  final String text;
  final Color border;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lines = text.trimRight().split('\n');
    final hidden = lines.length - maxLines;
    final shown =
        hidden > 0 ? lines.take(maxLines).join('\n') : lines.join('\n');
    final mono = theme.textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      fontSize: 12,
      height: 1.5,
      color: colors.onSurfaceVariant,
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border.withValues(alpha: 0.7), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: border,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(ClipboardData(text: text));
                    },
                    icon: Icon(
                      LucideIcons.copy,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: SelectableText(shown, style: mono),
            ),
            if (hidden > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Text('… $hidden more lines', style: mono),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Thought process" as a rail row: live seconds while it streams, and a
/// nested body whose newest lines stay in view.
class _ThoughtRow extends StatefulWidget {
  const _ThoughtRow({
    required this.text,
    required this.first,
    required this.last,
    required this.active,
  });

  final String text;
  final bool first;
  final bool last;
  final bool active;

  @override
  State<_ThoughtRow> createState() => _ThoughtRowState();
}

class _ThoughtRowState extends State<_ThoughtRow> {
  bool? _manualOpen;
  Stopwatch? _watch;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(_ThoughtRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && _watch == null) _start();
    if (!widget.active) {
      _watch?.stop();
      _tick?.cancel();
    }
  }

  void _start() {
    _watch = Stopwatch()..start();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final open = _manualOpen ?? widget.active;
    final seconds = _watch == null
        ? null
        : (_watch!.elapsedMilliseconds / 1000).toStringAsFixed(1);

    return _RailRow(
      first: widget.first,
      last: widget.last,
      failed: false,
      icon: widget.active
          ? const AgentOrb(state: AgentOrbState.reasoning, size: 18)
          : Icon(
              LucideIcons.brain,
              size: _iconSize,
              color: colors.onSurfaceVariant,
            ),
      label: 'Thought process',
      labelSuffix: seconds == null
          ? null
          : Text(
              '${seconds}s',
              style: theme.textTheme.labelSmall?.copyWith(
                fontFamily: 'monospace',
                color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
      open: open,
      onToggle: () => setState(() => _manualOpen = !open),
      body: _ThoughtBody(text: widget.text, live: widget.active),
    );
  }
}

class _ThoughtBody extends StatelessWidget {
  const _ThoughtBody({required this.text, required this.live});

  final String text;
  final bool live;

  static const double _maxHeight = 184;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      fontSize: 13,
      height: 1.55,
      color: colors.onSurfaceVariant,
    );
    final steps = parseThinkingSteps(text);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final step in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child:
                Text(step.body.isEmpty ? step.title : step.body, style: style),
          ),
      ],
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _maxHeight),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.surface.withValues(alpha: rect.height >= _maxHeight ? 0 : 1),
            colors.surface,
          ],
          stops: const [0, 0.12],
        ).createShader(rect),
        child: SingleChildScrollView(
          reverse: true,
          physics: live
              ? const NeverScrollableScrollPhysics()
              : const BouncingScrollPhysics(),
          child: content,
        ),
      ),
    );
  }
}

/// The calm counterpart of [ActivityTrace] for simple mode: one line with an
/// orb and a summary ("Searched the web · 3 sources ›") that opens the full
/// trace in a glass sheet.
class ToolStepsRow extends StatelessWidget {
  const ToolStepsRow({
    super.key,
    required this.tools,
    required this.live,
    required this.onOpen,
  });

  final List<ToolActivity> tools;
  final bool live;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final onlySearch = tools.every((t) => t.name == 'web_search');
    final running = tools.lastWhere((t) => !t.done, orElse: () => tools.last);
    final sourceCount = {
      for (final t in tools) ...sourcesIn(t.result).map((u) => u.host),
    }.length;

    if (live) {
      final chip = toolChipContent(running);
      final query = chip.detail.isEmpty ? '' : ' for "${chip.detail}"';
      return ThinkingHeadline(
        title: onlySearch ? 'Searching the web$query' : 'Using ${chip.label}',
        orbState: onlySearch ? AgentOrbState.searching : AgentOrbState.working,
      );
    }

    final label = onlySearch
        ? 'Searched the web${sourceCount > 0 ? ' · $sourceCount sources' : ''}'
        : toolGroupSummary(tools);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          onOpen();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AgentOrb(
                state: onlySearch
                    ? AgentOrbState.searching
                    : AgentOrbState.working,
                size: ThinkingHeadline.orbSize,
                paused: true,
              ),
              const SizedBox(width: ThinkingHeadline.gap),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
