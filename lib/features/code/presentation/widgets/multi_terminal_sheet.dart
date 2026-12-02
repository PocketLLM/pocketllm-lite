import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_tokens.dart';
import '../../../../design_system/design_system.dart';
import '../../domain/code_models.dart';
import '../../providers/code_providers.dart';
import '../../services/ansi_terminal_buffer.dart';

/// Opens the Multi-Terminal & Multi-Shell Liquid Glass sheet:
/// - Switch between user-created and agent-owned shells
/// - `+ New` creates a brand-new independent user terminal anytime
/// - Real-time WebSocket ANSI VT100 streaming + keyboard input + resize sync
/// - Share last output back into the active Code chat context.
Future<void> showMultiTerminalSheet(
  BuildContext context, {
  required BridgeDevice device,
  String? initialSessionId,
  void Function(String command, String output)? onShareOutput,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (_) => _MultiTerminalSheet(
      device: device,
      initialSessionId: initialSessionId,
      onShareOutput: onShareOutput,
    ),
  );
}

class _MultiTerminalSheet extends ConsumerStatefulWidget {
  const _MultiTerminalSheet({
    required this.device,
    this.initialSessionId,
    this.onShareOutput,
  });

  final BridgeDevice device;
  final String? initialSessionId;
  final void Function(String command, String output)? onShareOutput;

  @override
  ConsumerState<_MultiTerminalSheet> createState() =>
      _MultiTerminalSheetState();
}

class _MultiTerminalSheetState extends ConsumerState<_MultiTerminalSheet> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final Map<String, AnsiTerminalBuffer> _buffers = {};
  final List<String> _history = [];
  int _historyIdx = -1;
  String? _activeSessionId;
  String? _lastCommand;
  WebSocket? _ws;
  StreamSubscription<dynamic>? _wsSub;
  bool _fullHeight = false;
  bool _connecting = false;
  String? _statusNote;

  @override
  void initState() {
    super.initState();
    _initSessions();
  }

  @override
  void dispose() {
    _detachSocket();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  AnsiTerminalBuffer _bufferFor(String id) =>
      _buffers.putIfAbsent(id, () => AnsiTerminalBuffer());

  Future<void> _initSessions() async {
    await ref
        .read(codeDevicesProvider.notifier)
        .refreshDevice(widget.device.id);
    if (!mounted) return;
    final sessions =
        ref.read(codeDevicesProvider).sessionsFor(widget.device.id);
    if (widget.initialSessionId != null &&
        sessions.any((s) => s.id == widget.initialSessionId)) {
      await _attachToSession(widget.initialSessionId!);
    } else if (sessions.isNotEmpty) {
      await _attachToSession(sessions.first.id);
    } else {
      await _createNewUserShell();
    }
  }

  Future<void> _createNewUserShell() async {
    setState(() {
      _connecting = true;
      _statusNote = 'Starting new shell…';
    });
    try {
      final created = await ref
          .read(codeDevicesProvider.notifier)
          .createUserTerminal(device: widget.device);
      if (mounted) {
        await _attachToSession(created.id);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _statusNote = 'Failed to create shell: $e';
        });
      }
    }
  }

  Future<void> _attachToSession(String sessionId) async {
    _detachSocket();
    setState(() {
      _activeSessionId = sessionId;
      _connecting = true;
      _statusNote = null;
    });

    final token = await ref
        .read(codeDevicesProvider.notifier)
        .tokenForDevice(widget.device.id);
    if (token == null || token.isEmpty) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _statusNote = 'Missing auth token';
        });
      }
      return;
    }

    try {
      final ws =
          await ref.read(localBridgeClientProvider).connectTerminalWebSocket(
                device: widget.device,
                token: token,
                sessionId: sessionId,
              );
      if (!mounted) {
        await ws.close();
        return;
      }
      _ws = ws;
      final buf = _bufferFor(sessionId)..clear();
      _wsSub = ws.listen(
        (event) {
          if (!mounted) return;
          if (event is String) {
            try {
              final decoded = jsonDecode(event);
              if (decoded is Map && decoded['type'] == 'output') {
                buf.write(decoded['data']?.toString() ?? '');
              } else {
                buf.write(event);
              }
            } catch (_) {
              buf.write(event);
            }
            setState(() {});
            _scrollToBottom();
          }
        },
        onError: (Object err) {
          if (mounted) setState(() => _statusNote = 'Disconnected: $err');
        },
        onDone: () {
          if (mounted) setState(() => _statusNote = 'Session stream ended');
        },
      );

      // Sync terminal size cleanly.
      _sendResize(80, _fullHeight ? 32 : 20);
      setState(() => _connecting = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _statusNote = 'Unable to attach: $e';
        });
      }
    }
  }

  void _detachSocket() {
    _wsSub?.cancel();
    _wsSub = null;
    _ws?.close();
    _ws = null;
  }

  void _sendRawInput(String data) {
    final ws = _ws;
    if (ws == null) return;
    ws.add(jsonEncode({'type': 'input', 'data': data}));
  }

  void _sendResize(int cols, int rows) {
    final ws = _ws;
    if (ws == null) return;
    ws.add(jsonEncode({'type': 'resize', 'cols': cols, 'rows': rows}));
  }

  void _submitCommand() {
    final cmd = _inputCtrl.text;
    if (cmd.trim().isNotEmpty) {
      _history.add(cmd);
      _historyIdx = _history.length;
      _lastCommand = cmd.trim();
    }
    _sendRawInput('$cmd\n');
    _inputCtrl.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final sessions =
        ref.watch(codeDevicesProvider).sessionsFor(widget.device.id);
    final activeId = _activeSessionId;
    final activeBuf = activeId != null ? _bufferFor(activeId) : null;
    final screenH = MediaQuery.sizeOf(context).height;

    // The ANSI palette is made for a dark screen, so the terminal stays dark in
    // both themes.
    final isDark = theme.brightness == Brightness.dark;
    final termBackground =
        isDark ? colors.surfaceContainerLowest : colors.inverseSurface;
    final termForeground = isDark ? colors.onSurface : colors.onInverseSurface;

    final baseTermStyle = TextStyle(
      fontFamily: 'monospace',
      fontSize: 12.0,
      height: 1.45,
      color: termForeground,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: screenH * (_fullHeight ? 0.88 : 0.62),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.device.isConnected
                        ? tokens.success
                        : tokens.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${widget.device.name} · Terminals',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (widget.onShareOutput != null && activeBuf != null)
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      final lines = activeBuf.plainLines;
                      final tail = lines.length > 40
                          ? lines.sublist(lines.length - 40).join('\n')
                          : lines.join('\n');
                      widget.onShareOutput!(
                        _lastCommand ?? 'terminal',
                        tail.trim(),
                      );
                      Navigator.pop(context);
                    },
                    icon: const Icon(LucideIcons.share2, size: 14),
                    label: const Text('Share'),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.onSurface,
                      minimumSize: const Size(0, 34),
                    ),
                  ),
                IconButton(
                  tooltip: _fullHeight ? 'Compact view' : 'Expand terminal',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _fullHeight = !_fullHeight);
                    _sendResize(80, _fullHeight ? 32 : 20);
                  },
                  icon: Icon(
                    _fullHeight ? LucideIcons.minimize2 : LucideIcons.maximize2,
                    size: 17,
                  ),
                ),
                GlassCloseCircleButton(
                  tooltip: 'Close',
                  size: 34,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Multi-shell session switcher strip + "+ New" button
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final sess in sessions) ...[
                  _SessionTabChip(
                    session: sess,
                    selected: sess.id == activeId,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      unawaited(_attachToSession(sess.id));
                    },
                    onClose: () async {
                      HapticFeedback.lightImpact();
                      await ref
                          .read(codeDevicesProvider.notifier)
                          .closeTerminal(
                            device: widget.device,
                            sessionId: sess.id,
                          );
                      if (sess.id == _activeSessionId && mounted) {
                        final remaining = ref
                            .read(codeDevicesProvider)
                            .sessionsFor(widget.device.id);
                        if (remaining.isNotEmpty) {
                          unawaited(_attachToSession(remaining.first.id));
                        } else {
                          _detachSocket();
                          setState(() => _activeSessionId = null);
                        }
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                ],
                ActionChip(
                  avatar: Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: colors.onSurface,
                  ),
                  label: const Text('New terminal'),
                  onPressed: _createNewUserShell,
                  shape: const StadiumBorder(),
                  side: BorderSide(color: colors.outlineVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Terminal viewport
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  color: termBackground,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_statusNote != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          color: colors.errorContainer.withValues(alpha: 0.35),
                          child: Text(
                            _statusNote!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: termForeground,
                            ),
                          ),
                        ),
                      Expanded(
                        child: _connecting
                            ? Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: termForeground,
                                ),
                              )
                            : SelectionArea(
                                child: ListView.builder(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.all(12),
                                  itemCount: activeBuf == null
                                      ? 0
                                      : activeBuf
                                          .buildLineSpans(baseTermStyle)
                                          .length,
                                  itemBuilder: (context, idx) {
                                    final spans = activeBuf!
                                        .buildLineSpans(baseTermStyle);
                                    return Text.rich(spans[idx]);
                                  },
                                ),
                              ),
                      ),
                      // Prompt input bar
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: termForeground.withValues(alpha: 0.14),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '\$ ',
                              style: baseTermStyle.copyWith(
                                color: tokens.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _inputCtrl,
                                style: baseTermStyle,
                                cursorColor: tokens.success,
                                autocorrect: false,
                                enableSuggestions: false,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _submitCommand(),
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: false,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  hintText: 'Run command…',
                                  hintStyle: baseTermStyle.copyWith(
                                    color:
                                        termForeground.withValues(alpha: 0.45),
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Send',
                              onPressed: _submitCommand,
                              icon: Icon(
                                LucideIcons.cornerDownLeft,
                                size: 16,
                                color: termForeground,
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
          ),

          // Quick-key bar (Termux/VT100 controls)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                for (final item in const [
                  ('TAB', '\t'),
                  ('ESC', '\x1b'),
                  ('/', '/'),
                  ('|', '|'),
                  ('↑', 'UP'),
                  ('↓', 'DOWN'),
                  ('^C', '\x03'),
                ]) ...[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Material(
                        color: item.$1 == '^C'
                            ? colors.errorContainer.withValues(alpha: 0.45)
                            : colors.surfaceContainerHighest
                                .withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(10),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            if (item.$2 == 'UP') {
                              if (_history.isNotEmpty && _historyIdx > 0) {
                                _historyIdx--;
                                _inputCtrl.text = _history[_historyIdx];
                              }
                            } else if (item.$2 == 'DOWN') {
                              if (_historyIdx < _history.length - 1) {
                                _historyIdx++;
                                _inputCtrl.text = _history[_historyIdx];
                              } else {
                                _inputCtrl.clear();
                              }
                            } else if (item.$1 == '/' || item.$1 == '|') {
                              _inputCtrl.text += item.$2;
                            } else {
                              _sendRawInput(item.$2);
                            }
                          },
                          child: SizedBox(
                            height: 34,
                            child: Center(
                              child: Text(
                                item.$1,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: item.$1 == '^C'
                                      ? colors.error
                                      : colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTabChip extends StatelessWidget {
  const _SessionTabChip({
    required this.session,
    required this.selected,
    required this.onTap,
    required this.onClose,
  });

  final TerminalSessionInfo session;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);

    return Material(
      color: selected
          ? colors.onSurface
          : colors.surfaceContainerHighest.withValues(alpha: 0.5),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 6, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: session.isRunning
                      ? tokens.success
                      : colors.onSurfaceVariant,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                session.isAgent ? LucideIcons.bot : LucideIcons.terminal,
                size: 13,
                color: selected ? colors.surface : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                session.label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: selected ? colors.surface : colors.onSurface,
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: onClose,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    LucideIcons.x,
                    size: 13,
                    color: selected
                        ? colors.surface.withValues(alpha: 0.8)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
