import 'dart:async';

import 'package:flutter/foundation.dart';

/// What the voice conversation is doing right now.
enum VoicePhase { idle, listening, thinking, speaking }

/// The platform pieces a voice conversation needs. The real implementation
/// uses speech recognition, the chat pipeline and text to speech; tests use
/// fakes.
abstract class VoiceIo {
  /// Listens until the speaker pauses. Returns the recognized words, or an
  /// empty string when nothing was heard. [onPartial] receives live text.
  Future<String> listen(void Function(String partial) onPartial);

  /// Sends [text] to the model and returns the full reply, or null when the
  /// reply failed or was cancelled.
  Future<String?> ask(String text);

  /// Reads [text] aloud. Completes when speech ends or is interrupted.
  Future<void> speak(String text);

  /// Stops listening and speaking immediately.
  Future<void> stopAll();
}

/// A hands-free conversation: listen, think, speak, listen again.
///
/// Tapping while the assistant speaks ([interrupt]) cuts it off and goes
/// straight back to listening, which is the "barge-in" people expect from a
/// voice assistant.
class VoiceSession extends ChangeNotifier {
  VoiceSession(this._io, {this.maxSilentTurns = 3});

  final VoiceIo _io;

  /// Listening ends the conversation after this many silent turns in a row, so
  /// a forgotten session does not keep the microphone open.
  final int maxSilentTurns;

  VoicePhase _phase = VoicePhase.idle;
  String _heard = '';
  String _reply = '';
  String? _problem;
  int _generation = 0;

  VoicePhase get phase => _phase;

  /// What the person is saying, live.
  String get heard => _heard;

  /// The last full reply.
  String get reply => _reply;

  /// A short message when the last turn failed, otherwise null.
  String? get problem => _problem;

  bool get isActive => _phase != VoicePhase.idle;

  /// Starts the loop. Does nothing if it is already running.
  Future<void> start() async {
    if (isActive) return;
    final run = ++_generation;
    var silent = 0;
    _problem = null;
    while (run == _generation) {
      _setPhase(VoicePhase.listening);
      _heard = '';
      final words = (await _io.listen((partial) {
        if (run != _generation) return;
        _heard = partial;
        notifyListeners();
      }))
          .trim();
      if (run != _generation) return;

      if (words.isEmpty) {
        silent++;
        if (silent >= maxSilentTurns) break;
        continue;
      }
      silent = 0;
      _heard = words;

      _setPhase(VoicePhase.thinking);
      final answer = await _io.ask(words);
      if (run != _generation) return;
      if (answer == null || answer.trim().isEmpty) {
        _problem = 'The model did not answer. Try again.';
        continue;
      }
      _problem = null;
      _reply = answer.trim();

      _setPhase(VoicePhase.speaking);
      await _io.speak(_reply);
      if (run != _generation) return;
    }
    if (run == _generation) _setPhase(VoicePhase.idle);
  }

  /// Cuts off the assistant mid-sentence and listens again.
  Future<void> interrupt() async {
    if (_phase != VoicePhase.speaking) return;
    // The loop is waiting inside speak(); stopping speech lets it continue to
    // the next listening turn.
    await _io.stopAll();
  }

  /// Ends the conversation.
  Future<void> stop() async {
    _generation++;
    await _io.stopAll();
    _setPhase(VoicePhase.idle);
  }

  void _setPhase(VoicePhase phase) {
    if (_phase == phase) return;
    _phase = phase;
    notifyListeners();
  }
}
