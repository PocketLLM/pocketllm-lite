/// Why a user is reporting an AI response.
///
/// Google Play requires apps that generate AI content to let users report
/// harmful or offensive output from inside the app. PocketLLM never sends a
/// report anywhere by itself: the user reviews the exact text, then chooses
/// whether to share it (email, GitHub issue, chat app) or only keep it on the
/// device.
enum ResponseReportReason {
  harmful('Harmful or dangerous'),
  hateful('Hateful or harassing'),
  sexual('Sexual or explicit'),
  privacy('Reveals personal information'),
  misleading('False or misleading'),
  other('Something else');

  const ResponseReportReason(this.label);
  final String label;
}

class ResponseReport {
  final ResponseReportReason reason;
  final String note;
  final String modelName;
  final String response;
  final DateTime createdAt;

  /// Optional: the user's prompt that led to the response. Only included when
  /// the user chose to include it.
  final String? prompt;

  const ResponseReport({
    required this.reason,
    required this.response,
    required this.modelName,
    required this.createdAt,
    this.note = '',
    this.prompt,
  });

  /// The exact text the user sees and can share. Nothing else is attached:
  /// no device identifiers, no chat history, no other messages.
  String toShareText() {
    final buffer = StringBuffer()
      ..writeln('PocketLLM Lite: report of an AI response')
      ..writeln('Reason: ${reason.label}')
      ..writeln('Model: ${modelName.isEmpty ? 'unknown' : modelName}')
      ..writeln('Date: ${createdAt.toUtc().toIso8601String()}');
    if (note.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Note from the user:')
        ..writeln(note.trim());
    }
    if (prompt != null && prompt!.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Prompt:')
        ..writeln(prompt!.trim());
    }
    buffer
      ..writeln()
      ..writeln('Response:')
      ..writeln(response.trim());
    return buffer.toString();
  }

  /// A one-line, content-free summary for the local activity log.
  String toLogSummary() => 'Reported an AI response (${reason.label}, model '
      '${modelName.isEmpty ? 'unknown' : modelName}, '
      '${response.length} characters)';
}
