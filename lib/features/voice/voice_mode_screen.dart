import '../../design_system/design_system.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

class _VoiceModeScreenState extends ConsumerState<VoiceModeScreen> {
  late final VoiceSession _session;

  @override
  void initState() {
    super.initState();
    _session = VoiceSession(_ProviderVoiceIo(ref))..addListener(_onChange);
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _session
      ..removeListener(_onChange)
      ..stop();
    _session.dispose();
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

  double get _intensity => switch (_session.phase) {
        VoicePhase.idle => 0,
        VoicePhase.listening => 1,
        VoicePhase.thinking => 0.35,
        VoicePhase.speaking => 0.7,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sttAvailable = ref.watch(sttProvider.select((s) => s.isAvailable));
    final model = ref.watch(chatProvider.select((s) => s.selectedModel));
    final active = _session.isActive;
    final orbSize =
        (MediaQuery.sizeOf(context).width * 0.8).clamp(220.0, 340.0);

    return Scaffold(
      appBar: M3AppBar(
        title: 'Voice conversation',
        subtitle: model,
        onBack: () => context.pop(),
      ),
      body: AuroraBackground(
        strength: 0.7 + 0.5 * _intensity,
        child: SafeArea(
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
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutBack,
                      scale: 1 + _intensity * 0.04,
                      child: BloomBurst(
                        size: orbSize,
                        intensity: _intensity,
                        bloomSeconds: 1.6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                    '\u201c${_session.heard}\u201d',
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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AppIconButton(
                        icon: AppIcons.close,
                        tooltip: active ? 'End conversation' : 'Close',
                        filled: true,
                        onPressed: active
                            ? () => unawaited(_session.stop())
                            : () => context.pop(),
                      ),
                      AppIconButton(
                        icon: active ? AppIcons.stop : AppIcons.mic,
                        tooltip: active ? 'Stop listening' : 'Start talking',
                        filled: true,
                        onPressed: active
                            ? () => unawaited(_session.stop())
                            : () => unawaited(_session.start()),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
