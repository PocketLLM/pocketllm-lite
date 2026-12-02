import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:waveform_flutter/waveform_flutter.dart';

import '../../../../services/neural_tts_service.dart';

class TtsNotifier extends Notifier<String?> {
  final FlutterTts _flutterTts = FlutterTts();
  AudioPlayer? _neuralPlayer;
  StreamSubscription<PlayerState>? _playerSub;
  Future<void>? _initFuture;
  bool _usingNeuralVoice = false;

  /// Whether the most recent utterance played through a local neural TTS model
  /// (`llamadart` TextToSpeechEngine) rather than system `flutter_tts`.
  bool get isUsingNeuralVoice => _usingNeuralVoice;

  @override
  String? build() {
    // TTS is configured on the first utterance instead of when the chat
    // screen builds. The four setup calls below each cross the platform
    // channel, and running them while the first chat frame paints caused
    // visible skipped frames at startup.
    ref.onDispose(() {
      _flutterTts.stop();
      _playerSub?.cancel();
      _neuralPlayer?.dispose();
    });
    return null;
  }

  Future<void> _ensureInitialized() => _initFuture ??= _initTts();

  Future<void> _initTts() async {
    try {
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setCompletionHandler(() {
        state = null;
      });

      _flutterTts.setCancelHandler(() {
        state = null;
      });

      _flutterTts.setErrorHandler((msg) {
        state = null;
      });
    } catch (e) {
      debugPrint('Error initializing TTS: $e');
    }
  }

  Future<bool> _trySpeakNeural(String cleanText, String messageId) async {
    try {
      final neural = ref.read(neuralTtsServiceProvider);
      final output = await neural.synthesize(cleanText);
      if (output == null || output.wavBytes.isEmpty) return false;
      if (state != messageId) return true; // Stopped while synthesizing.

      final tmpDir = await getTemporaryDirectory();
      final wavFile = File(
        p.join(tmpDir.path,
            'neural_tts_${DateTime.now().millisecondsSinceEpoch}.wav'),
      );
      await wavFile.writeAsBytes(output.wavBytes, flush: true);

      final player = _neuralPlayer ??= AudioPlayer();
      await _playerSub?.cancel();
      _playerSub = player.playerStateStream.listen((playerState) {
        if (playerState.processingState == ProcessingState.completed) {
          if (state == messageId) state = null;
          unawaited(wavFile.delete().catchError((_) => wavFile));
        }
      });
      await player.setFilePath(wavFile.path);
      _usingNeuralVoice = true;
      await player.play();
      return true;
    } catch (e) {
      debugPrint('Neural TTS unavailable, falling back to system voice: $e');
      return false;
    }
  }

  Future<void> speak(String text, String messageId) async {
    if (state == messageId) {
      await stop();
      return;
    }

    await stop();
    state = messageId;
    // Strip markdown formatting if any to read it cleanly
    final cleanText = text.replaceAll(RegExp(r'[\*\#\`\-\_\>\+]'), '').trim();
    if (cleanText.isEmpty) {
      state = null;
      return;
    }

    if (await _trySpeakNeural(cleanText, messageId)) {
      return;
    }

    _usingNeuralVoice = false;
    await _ensureInitialized();
    if (state != messageId) return;
    await _flutterTts.speak(cleanText);
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (_) {}
    try {
      await _neuralPlayer?.stop();
    } catch (_) {}
    state = null;
  }
}

final ttsProvider = NotifierProvider<TtsNotifier, String?>(TtsNotifier.new);

class SttState {
  final bool isListening;
  final String lastWords;
  final bool isAvailable;
  final Stream<Amplitude>? amplitudeStream;

  SttState({
    this.isListening = false,
    this.lastWords = '',
    this.isAvailable = false,
    this.amplitudeStream,
  });

  SttState copyWith({
    bool? isListening,
    String? lastWords,
    bool? isAvailable,
    Stream<Amplitude>? amplitudeStream,
  }) {
    return SttState(
      isListening: isListening ?? this.isListening,
      lastWords: lastWords ?? this.lastWords,
      isAvailable: isAvailable ?? this.isAvailable,
      amplitudeStream: amplitudeStream ?? this.amplitudeStream,
    );
  }
}

class SttNotifier extends Notifier<SttState> {
  final SpeechToText _speechToText = SpeechToText();
  StreamController<Amplitude>? _amplitudeController;

  @override
  SttState build() {
    ref.onDispose(() {
      _amplitudeController?.close();
    });
    return SttState();
  }

  Future<void> _initSpeech() async {
    try {
      bool available = await _speechToText.initialize(
        onError: (val) {
          state = state.copyWith(isListening: false);
          _amplitudeController?.close();
          _amplitudeController = null;
        },
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            state = state.copyWith(isListening: false);
            _amplitudeController?.close();
            _amplitudeController = null;
          }
        },
      );
      state = state.copyWith(isAvailable: available);
    } catch (_) {
      state = state.copyWith(isAvailable: false);
    }
  }

  Future<void> startListening(void Function(String) onResult) async {
    if (state.isListening) return;

    if (!state.isAvailable) {
      await _initSpeech();
      if (!state.isAvailable) return;
    }

    await _amplitudeController?.close();
    _amplitudeController = StreamController<Amplitude>.broadcast();

    state = state.copyWith(
      isListening: true,
      lastWords: '',
      amplitudeStream: _amplitudeController!.stream,
    );

    await _speechToText.listen(
      onResult: (result) {
        state = state.copyWith(lastWords: result.recognizedWords);
        onResult(result.recognizedWords);
      },
      onSoundLevelChange: (level) {
        // level is typically in dB, normalize it for waveform_flutter
        // SpeechToText sound levels are often 0-10 or -10 to 10 depending on platform
        // We'll normalize to 0-100 range
        final normalized = ((level + 2) * 20).clamp(0.0, 100.0);
        _amplitudeController?.add(Amplitude(current: normalized, max: 100));
      },
    );
  }

  Future<void> stopListening() async {
    if (!state.isListening) return;
    await _speechToText.stop();
    await _amplitudeController?.close();
    _amplitudeController = null;
    state = state.copyWith(isListening: false, amplitudeStream: null);
  }
}

final sttProvider = NotifierProvider<SttNotifier, SttState>(SttNotifier.new);
