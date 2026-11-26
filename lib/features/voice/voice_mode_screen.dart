import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/m3_app_bar.dart';
import '../../core/widgets/pulso/pulso_icon.dart';
import '../../core/widgets/pulso/pulso_icon_data.g.dart';
import '../chat/presentation/providers/audio_provider.dart';
import '../chat/presentation/providers/chat_provider.dart';
import 'voice_session.dart';

/// Hands-free voice conversation: talk, hear the reply, talk again.
///
/// Speech recognition and speech output use the phone's own services. The
/// reply comes from whichever model is selected in chat, so with an on-device
/// model nothing about the conversation leaves the phone through this screen.
class VoiceModeScreen extends ConsumerStatefulWidget {
  const VoiceModeScreen({super.key});

  @override
  ConsumerState<VoiceModeScreen> createState() => _VoiceModeScreenState();
}

class _VoiceModeScreenState extends ConsumerState<VoiceModeScreen>
    with SingleTickerProviderStateMixin {
  late final VoiceSession _session;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _session = VoiceSession(_ProviderVoiceIo(ref))..addListener(_onChange);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
    final active = _session.phase == VoicePhase.listening ||
        _session.phase == VoicePhase.speaking;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (active && !reduce) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _session
      ..removeListener(_onChange)
      ..stop();
    _session.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _onOrbTap() {
    switch (_session.phase) {
      case VoicePhase.idle:
        unawaited(_session.start());
      case VoicePhase.speaking:
        unawaited(_session.interrupt());
      case VoicePhase.listening:
      case VoicePhase.thinking:
        unawaited(_session.stop());
    }
  }

  String get _label => switch (_session.phase) {
        VoicePhase.idle => 'Tap to start talking',
        VoicePhase.listening => 'Listening…',
        VoicePhase.thinking => 'Thinking…',
        VoicePhase.speaking => 'Speaking. Tap to interrupt.',
      };

  String get _icon => switch (_session.phase) {
        VoicePhase.idle => PulsoIcons.mic,
        VoicePhase.listening => PulsoIcons.mic,
        VoicePhase.thinking => PulsoIcons.sparkles,
        VoicePhase.speaking => PulsoIcons.volume2,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sttAvailable = ref.watch(sttProvider.select((s) => s.isAvailable));
    final model = ref.watch(chatProvider.select((s) => s.selectedModel));
    final active = _session.isActive;

    return Scaffold(
      appBar: M3AppBar(
        title: 'Voice conversation',
        subtitle: model,
        onBack: () => context.pop(),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              Semantics(
                button: true,
                label: _label,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: _onOrbTap,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) => Transform.scale(
                      scale: 1 + _pulse.value * 0.07,
                      child: child,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 168,
                      height: 168,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: switch (_session.phase) {
                          VoicePhase.idle => colors.surfaceContainerHigh,
                          VoicePhase.listening => colors.primaryContainer,
                          VoicePhase.thinking => colors.tertiaryContainer,
                          VoicePhase.speaking => colors.secondaryContainer,
                        },
                        border: Border.all(
                          color:
                              active ? colors.primary : colors.outlineVariant,
                          width: active ? 3 : 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: PulsoIcon(
                        _icon,
                        size: 64,
                        color: colors.onSurface,
                        loop: _session.phase == VoicePhase.thinking,
                        playOnAppear: true,
                        key: ValueKey(_icon),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Semantics(
                liveRegion: true,
                child: Text(
                  _label,
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              if (!sttAvailable && !active)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Needs microphone permission and a speech recognition '
                    'service. You will be asked the first time.',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),
              if (_session.heard.isNotEmpty)
                Text(
                  '“${_session.heard}”',
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: colors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              if (_session.problem != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _session.problem!,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: colors.error),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 12),
              Expanded(
                flex: 2,
                child: SingleChildScrollView(
                  child: Text(
                    _session.reply,
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16, top: 8),
                child: FilledButton.icon(
                  onPressed: active
                      ? () => unawaited(_session.stop())
                      : () => unawaited(_session.start()),
                  icon: PulsoIcon(
                    active ? PulsoIcons.square : PulsoIcons.mic,
                    size: 20,
                    color: colors.onPrimary,
                  ),
                  label: Text(active ? 'End conversation' : 'Start talking'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
      // Speech recognition could not start (no permission or no service).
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
    // Error notices are shown in the chat as assistant messages starting with
    // a warning sign. They are not read aloud as if they were an answer.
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
