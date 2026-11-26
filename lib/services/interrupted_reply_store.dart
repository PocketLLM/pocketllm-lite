import '../features/chat/domain/models/chat_message.dart';
import '../features/chat/domain/models/chat_session.dart';
import 'storage_service.dart';

/// Keeps what an on-device model has written so far, so a crash, an
/// out-of-memory kill or a forced stop in the middle of a reply does not lose
/// it.
///
/// While a reply is being generated the partial text is saved every few
/// seconds. When the reply ends normally the record is cleared. If the app
/// starts and a record is still there, the reply was cut off: the partial text
/// is added to the chat with a note, so the person can see it and regenerate.
class InterruptedReplyStore {
  InterruptedReplyStore(this._storage, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const settingKey = 'pending_generation';

  /// The note added below a recovered reply.
  static const interruptedNote =
      'This reply was cut off when the app stopped. What was written so far is '
      'above. Tap Redo to generate it again.';

  final StorageService _storage;
  final DateTime Function() _clock;
  DateTime? _lastSaved;

  /// Saves the partial reply, at most once every [minInterval].
  Future<void> save({
    required String sessionId,
    required String partial,
    String thinking = '',
    Duration minInterval = const Duration(seconds: 2),
    bool force = false,
  }) async {
    final now = _clock();
    final last = _lastSaved;
    if (!force && last != null && now.difference(last) < minInterval) return;
    _lastSaved = now;
    await _storage.saveSetting(settingKey, {
      'sessionId': sessionId,
      'partial': partial,
      'thinking': thinking,
      'savedAt': now.toIso8601String(),
    });
  }

  /// The reply finished or was cancelled on purpose.
  Future<void> clear() async {
    _lastSaved = null;
    await _storage.deleteSetting(settingKey);
  }

  /// If a reply was cut off, adds its partial text to its chat and returns the
  /// chat title. Returns null when nothing needs recovering.
  Future<String?> recover() async {
    final raw = _storage.getSetting(settingKey);
    if (raw is! Map) return null;
    final sessionId = raw['sessionId'];
    final partial = raw['partial'];
    if (sessionId is! String || partial is! String) {
      await clear();
      return null;
    }
    final session = _storage.getChatSession(sessionId);
    final thinking = raw['thinking'] is String ? raw['thinking'] as String : '';
    if (session == null ||
        (partial.trim().isEmpty && thinking.trim().isEmpty)) {
      await clear();
      return null;
    }
    final body = partial.trim().isEmpty ? '' : '${partial.trim()}\n\n';
    final recovered = ChatMessage(
      role: 'assistant',
      content: '$body⚠️ $interruptedNote',
      timestamp: _clock(),
      thinkingContent: thinking.trim().isEmpty ? null : thinking,
    );
    await _storage.saveChatSession(
      ChatSession(
        id: session.id,
        title: session.title,
        model: session.model,
        messages: [...session.messages, recovered],
        createdAt: session.createdAt,
        systemPrompt: session.systemPrompt,
        systemPromptId: session.systemPromptId,
        temperature: session.temperature,
        topP: session.topP,
        topK: session.topK,
      ),
      log: false,
    );
    await clear();
    return session.title;
  }
}
