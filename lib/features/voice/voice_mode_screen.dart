import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../chat/presentation/providers/audio_provider.dart';
import '../chat/presentation/providers/chat_provider.dart';
import 'voice_session.dart';

/// Hands-free voice conversation screen with a reactive layered gradient panel,
/// live captions, morphing voice orb, elapsed call timer, and pill control tray.
class VoiceModeScreen extends ConsumerStatefulWidget {
  const VoiceModeScreen({super.key});

  @override
  ConsumerState<VoiceModeScreen> createState() => _VoiceModeScreenState();
}

class _VoiceModeScreenState extends ConsumerState<VoiceModeScreen>
    with SingleTickerProviderStateMixin {
  late final VoiceSession _session;
  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);

  Timer? _callTimer;
  int _elapsedSeconds = 0;
  bool _muted = false;
  bool _showCaptions = true;
  bool _speakerOn = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _session = VoiceSession(_ProviderVoiceIo(ref))..addListener(_onChange);
    _ticker = createTicker((elapsed) {
      _seconds.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    });
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_session.isActive) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    _ticker.dispose();
    _seconds.dispose();
    _session
      ..removeListener(_onChange)
      ..stop();
    _session.dispose();
    super.dispose();
  }

  void _onOrbTap() {
    HapticFeedback.selectionClick();
    switch (_session.phase) {
      case VoicePhase.idle:
        if (!_muted) {
          unawaited(_session.start());
        }
      case VoicePhase.speaking:
        unawaited(_session.interrupt());
      case VoicePhase.listening:
      case VoicePhase.thinking:
        unawaited(_session.stop());
    }
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    setState(() => _muted = !_muted);
    if (_muted && _session.phase == VoicePhase.listening) {
      unawaited(_session.stop());
    } else if (!_muted && _session.phase == VoicePhase.idle) {
      unawaited(_session.start());
    }
  }

  void _endCall() {
    HapticFeedback.mediumImpact();
    unawaited(_session.stop());
    if (mounted) context.pop();
  }

  String _formatTimer(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _phaseLabel(String modelName) => switch (_session.phase) {
        VoicePhase.idle => 'Ready · $modelName',
        VoicePhase.listening => 'Listening · $modelName',
        VoicePhase.thinking => 'Thinking · $modelName',
        VoicePhase.speaking => 'Speaking · $modelName',
      };

  double get _intensity => switch (_session.phase) {
        VoicePhase.idle => 0.15,
        VoicePhase.listening => 0.95,
        VoicePhase.thinking => 0.50,
        VoicePhase.speaking => 1.0,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final model = ref.watch(chatProvider.select((s) => s.selectedModel));
    final modelShort =
        model.trim().isEmpty ? 'Local Model' : model.split('/').last;
    final sttAvailable = ref.watch(sttProvider.select((s) => s.isAvailable));

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            children: [
              // ── Top Bar with Timer & Audio Controls ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CircleActionButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    tooltip: 'Minimize voice conversation',
                    onPressed: () {
                      unawaited(_session.stop());
                      context.pop();
                    },
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatTimer(_elapsedSeconds),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontFamily: 'monospace',
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _phaseLabel(modelShort),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  _CircleActionButton(
                    icon: _speakerOn
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    tooltip: _speakerOn
                        ? 'Mute speaker output'
                        : 'Enable speaker output',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _speakerOn = !_speakerOn);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Rounded 32dp Gradient Panel with Live Caption & Morphing Orb ──
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Layered blurred radial color fields + subtle grain.
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: _VoiceGradientPanelPainter(
                            seconds: _seconds,
                            phase: _session.phase,
                            intensity: _intensity,
                            primary: colors.primary,
                            primaryContainer: colors.primaryContainer,
                            frozen: _reduceMotion,
                          ),
                        ),
                      ),
                      // Foreground captions & interactive morphing orb.
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_showCaptions)
                              Expanded(
                                child: SingleChildScrollView(
                                  child: _VoiceLiveCaption(
                                    phase: _session.phase,
                                    heard: _session.heard,
                                    reply: _session.reply,
                                    problem: _session.problem,
                                    sttAvailable: sttAvailable,
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            const SizedBox(height: 16),
                            Center(
                              child: Semantics(
                                button: true,
                                label: _session.isActive
                                    ? 'Voice orb active, tap to stop or interrupt'
                                    : 'Tap orb to start talking',
                                child: GestureDetector(
                                  onTap: _onOrbTap,
                                  child: SizedBox(
                                    width: 176,
                                    height: 176,
                                    child: RepaintBoundary(
                                      child: CustomPaint(
                                        painter: _VoiceMorphBlobPainter(
                                          seconds: _seconds,
                                          phase: _session.phase,
                                          intensity: _intensity,
                                          frozen: _reduceMotion,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _session.phase == VoicePhase.speaking
                                  ? 'On-device TTS · Speaking'
                                  : 'On-device Whisper + $modelShort',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.88),
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Bottom Call Control Pill Tray ──
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CircleActionButton(
                      icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                      tooltip: _muted ? 'Unmute microphone' : 'Mute microphone',
                      backgroundColor: _muted
                          ? colors.errorContainer
                          : colors.surfaceContainerLowest,
                      foregroundColor:
                          _muted ? colors.onErrorContainer : colors.onSurface,
                      onPressed: _toggleMute,
                    ),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: Material(
                        color: const Color(0xFFC8371B),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _endCall,
                          child: const Tooltip(
                            message: 'End voice chat',
                            child: Icon(
                              Icons.call_end_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    _CircleActionButton(
                      icon: Icons.closed_caption_rounded,
                      tooltip: 'Toggle live captions',
                      backgroundColor: _showCaptions
                          ? colors.secondaryContainer
                          : colors.surfaceContainerLowest,
                      foregroundColor: _showCaptions
                          ? colors.onSecondaryContainer
                          : colors.onSurface,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _showCaptions = !_showCaptions);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 48,
      height: 48,
      child: Material(
        color: backgroundColor ?? colors.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Tooltip(
            message: tooltip,
            child: Icon(
              icon,
              size: 22,
              color: foregroundColor ?? colors.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _VoiceLiveCaption extends StatelessWidget {
  const _VoiceLiveCaption({
    required this.phase,
    required this.heard,
    required this.reply,
    required this.problem,
    required this.sttAvailable,
  });

  final VoicePhase phase;
  final String heard;
  final String reply;
  final String? problem;
  final bool sttAvailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = theme.textTheme.headlineSmall?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w500,
      height: 1.32,
    );

    if (problem != null && problem!.isNotEmpty) {
      return Text(
        problem!,
        style: baseStyle?.copyWith(
          fontSize: 18,
          color: const Color(0xFFFFDAD6),
        ),
      );
    }

    if (reply.isNotEmpty) {
      final split = (reply.length * 0.55).floor();
      final prefix = reply.substring(0, split);
      final tail = reply.substring(split);
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: prefix,
              style: baseStyle?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            TextSpan(text: tail, style: baseStyle),
          ],
        ),
      );
    }

    if (heard.isNotEmpty) {
      return Text(
        '\u201c$heard\u201d',
        style: baseStyle?.copyWith(
          color: Colors.white.withValues(alpha: 0.92),
        ),
      );
    }

    final placeholder = switch (phase) {
      VoicePhase.idle => sttAvailable
          ? 'Tap the glowing orb to start a hands-free conversation.'
          : 'Tap the orb to start. Microphone permission is requested on first use.',
      VoicePhase.listening =>
        'Listening… speak naturally whenever you’re ready.',
      VoicePhase.thinking => 'Thinking through your request…',
      VoicePhase.speaking => 'Speaking… tap the orb to interrupt.',
    };

    return Text(
      placeholder,
      style: baseStyle?.copyWith(
        color: Colors.white.withValues(alpha: 0.85),
      ),
    );
  }
}

class _VoiceGradientPanelPainter extends CustomPainter {
  _VoiceGradientPanelPainter({
    required this.seconds,
    required this.phase,
    required this.intensity,
    required this.primary,
    required this.primaryContainer,
    required this.frozen,
  }) : super(repaint: seconds);

  final ValueListenable<double> seconds;
  final VoicePhase phase;
  final double intensity;
  final Color primary;
  final Color primaryContainer;
  final bool frozen;

  static const Color _cyan = Color(0xFF38BDF8);
  static const Color _violet = Color(0xFF8B5CF6);
  static const Color _magenta = Color(0xFFEC4899);

  static final Float32List _grain = _buildGrain(550);

  static Float32List _buildGrain(int count) {
    final out = Float32List(count * 3);
    var seed = 0x517CC1B7;
    for (var i = 0; i < count; i++) {
      seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      out[i * 3] = seed / 0x7FFFFFFF;
      seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      out[i * 3 + 1] = seed / 0x7FFFFFFF;
      seed = (seed * 1664525 + 1013904223) & 0x7FFFFFFF;
      out[i * 3 + 2] = 0.03 + 0.05 * (seed / 0x7FFFFFFF);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = frozen ? 0.0 : seconds.value;
    final speaking =
        phase == VoicePhase.speaking || phase == VoicePhase.thinking;
    final speed = speaking ? 0.95 : 0.55;

    // Base rich gradient container fill.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = speaking ? const Color(0xFF211F24) : primaryContainer,
    );

    void drawField(Offset anchor, double radius, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.45),
            color.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: anchor, radius: radius));
      canvas.drawCircle(anchor, radius, paint);
    }

    final dx1 = math.sin(t * speed) * size.width * 0.08;
    final dy1 = math.cos(t * speed * 0.8) * size.height * 0.06;
    final dx2 = math.cos(t * speed * 0.7) * size.width * 0.09;
    final dy2 = math.sin(t * speed * 0.9) * size.height * 0.07;

    if (speaking) {
      // Speaking state: warm magenta-pink + violet + deep purple + cyan hint.
      drawField(
        Offset(size.width * 0.12 + dx1, size.height * 0.12 + dy1),
        size.longestSide * 0.52,
        primaryContainer,
        0.88,
      );
      drawField(
        Offset(size.width * 0.88 - dx2, size.height * 0.36 + dy2),
        size.longestSide * 0.50,
        _magenta,
        0.72,
      );
      drawField(
        Offset(size.width * 0.28 + dx2, size.height * 0.78 - dy1),
        size.longestSide * 0.48,
        _violet,
        0.80,
      );
      drawField(
        Offset(size.width * 0.82 - dx1, size.height * 0.92 - dy2),
        size.longestSide * 0.40,
        _cyan,
        0.40,
      );
    } else {
      // Listening / Idle state: cool blue-cyan + violet + primary + magenta hint.
      drawField(
        Offset(size.width * 0.10 + dx1, size.height * 0.10 + dy1),
        size.longestSide * 0.54,
        primary,
        0.92,
      );
      drawField(
        Offset(size.width * 0.88 - dx2, size.height * 0.28 + dy2),
        size.longestSide * 0.50,
        _violet,
        0.78,
      );
      drawField(
        Offset(size.width * 0.24 + dx2, size.height * 0.72 - dy1),
        size.longestSide * 0.48,
        _cyan,
        0.85,
      );
      drawField(
        Offset(size.width * 0.84 - dx1, size.height * 0.90 - dy2),
        size.longestSide * 0.42,
        _magenta,
        0.45,
      );
    }

    // Subtle vertical scrim so white live captions always pass 4.5:1 contrast.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.45),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.24),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Subtle atmospheric grain texture matching the call-screen reference.
    final grainPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < _grain.length; i += 3) {
      grainPaint.color = Colors.white.withValues(alpha: _grain[i + 2]);
      canvas.drawRect(
        Rect.fromLTWH(
          _grain[i] * size.width,
          _grain[i + 1] * size.height,
          1.2,
          1.2,
        ),
        grainPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_VoiceGradientPanelPainter old) =>
      old.phase != phase ||
      old.intensity != intensity ||
      old.primary != primary ||
      old.primaryContainer != primaryContainer ||
      old.frozen != frozen;
}

class _VoiceMorphBlobPainter extends CustomPainter {
  _VoiceMorphBlobPainter({
    required this.seconds,
    required this.phase,
    required this.intensity,
    required this.frozen,
  }) : super(repaint: seconds);

  final ValueListenable<double> seconds;
  final VoicePhase phase;
  final double intensity;
  final bool frozen;

  static const Color _cyan = Color(0xFF38BDF8);
  static const Color _violet = Color(0xFF8B5CF6);
  static const Color _magenta = Color(0xFFEC4899);

  Path _organicBlob(Offset center, double baseRadius, double t, double amp) {
    const steps = 48;
    final path = Path();
    for (var i = 0; i < steps; i++) {
      final a = (i / steps) * math.pi * 2;
      final wobble = 1.0 +
          amp *
              (0.55 * math.sin(a * 3 + t * 2.1) +
                  0.30 * math.cos(a * 4 - t * 1.7) +
                  0.15 * math.sin(a * 5 + t * 3.1));
      final r = baseRadius * wobble;
      final pt = Offset(
        center.dx + math.cos(a) * r,
        center.dy + math.sin(a) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = frozen ? 0.0 : seconds.value;
    final center = Offset(size.width / 2, size.height / 2);
    final speaking =
        phase == VoicePhase.speaking || phase == VoicePhase.thinking;
    final pulse =
        1.0 + (0.04 + 0.06 * intensity) * math.sin(t * (speaking ? 3.2 : 2.0));
    final outerR = size.shortestSide * 0.40 * pulse;
    final innerR = size.shortestSide * 0.27 * pulse;
    final amp = 0.04 + 0.07 * intensity;

    final outerBlob = _organicBlob(center, outerR, t, amp);
    final innerBlob = _organicBlob(center, innerR, t + 1.4, amp * 0.85);

    final outerColors = speaking
        ? const [_magenta, _violet, _cyan]
        : const [_cyan, _violet, _magenta];

    // Soft outer halo.
    canvas.drawPath(
      outerBlob,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: outerColors,
        ).createShader(Rect.fromCircle(center: center, radius: outerR * 1.2))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Inner luminous core.
    canvas.drawPath(
      innerBlob,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.46)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  @override
  bool shouldRepaint(_VoiceMorphBlobPainter old) =>
      old.phase != phase || old.intensity != intensity || old.frozen != frozen;
}

/// Connects the voice loop to speech recognition, the chat pipeline and text
/// to speech through the existing providers.
class _ProviderVoiceIo implements VoiceIo {
  _ProviderVoiceIo(this._ref);

  final WidgetRef _ref;

  @override
  Future<String> listen(void Function(String partial) onPartial) async {
    final done = Completer<String>();
    var last = '';
    final subscription = _ref.listenManual<bool>(
      sttProvider.select((s) => s.isListening),
      (previous, listening) {
        if (previous == true && !listening && !done.isCompleted) {
          done.complete(last);
        }
      },
    );
    try {
      await _ref.read(sttProvider.notifier).startListening((words) {
        last = words;
        onPartial(words);
      });
      if (!_ref.read(sttProvider).isListening && !done.isCompleted) {
        done.complete('');
      }
      return await done.future
          .timeout(const Duration(seconds: 45), onTimeout: () => last);
    } finally {
      subscription.close();
    }
  }

  @override
  Future<String?> ask(String text) async {
    await _ref.read(chatProvider.notifier).sendMessage(text);
    final messages = _ref.read(chatProvider).messages;
    if (messages.isEmpty) return null;
    final last = messages.last;
    if (last.role != 'assistant' ||
        last.content.startsWith('⚠️') ||
        last.content.startsWith('🌡️')) {
      return null;
    }
    return last.content;
  }

  @override
  Future<void> speak(String text) async {
    final id = 'voice-${DateTime.now().microsecondsSinceEpoch}';
    await _ref.read(ttsProvider.notifier).speak(text, id);
    if (_ref.read(ttsProvider) == null) return;
    final done = Completer<void>();
    final subscription = _ref.listenManual<String?>(ttsProvider, (_, state) {
      if (state == null && !done.isCompleted) done.complete();
    });
    try {
      await done.future.timeout(const Duration(minutes: 5), onTimeout: () {});
    } finally {
      subscription.close();
    }
  }

  @override
  Future<void> stopAll() async {
    await _ref.read(sttProvider.notifier).stopListening();
    await _ref.read(ttsProvider.notifier).stop();
  }
}
