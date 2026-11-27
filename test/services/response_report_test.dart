import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/response_report.dart';

void main() {
  final created = DateTime.utc(2026, 11, 26, 12, 30);

  test('share text contains only what the user chose to include', () {
    final report = ResponseReport(
      reason: ResponseReportReason.harmful,
      response: 'The model said this.',
      modelName: 'qwen3-0.6b',
      createdAt: created,
      note: 'It gave unsafe advice.',
    );
    final text = report.toShareText();
    expect(text, contains('Reason: Harmful or dangerous'));
    expect(text, contains('Model: qwen3-0.6b'));
    expect(text, contains('2026-11-26T12:30:00.000Z'));
    expect(text, contains('It gave unsafe advice.'));
    expect(text, contains('The model said this.'));
    expect(text, isNot(contains('Prompt:')),
        reason: 'the prompt is only included on request');
  });

  test('the prompt is included only when provided', () {
    final report = ResponseReport(
      reason: ResponseReportReason.misleading,
      response: 'Answer',
      modelName: '',
      createdAt: created,
      prompt: 'Question',
    );
    final text = report.toShareText();
    expect(text, contains('Prompt:\nQuestion'));
    expect(text, contains('Model: unknown'));
  });

  test('the log summary never contains the response text', () {
    final report = ResponseReport(
      reason: ResponseReportReason.privacy,
      response: 'secret content that must not be logged',
      modelName: 'm',
      createdAt: created,
    );
    final summary = report.toLogSummary();
    expect(summary, isNot(contains('secret')));
    expect(summary, contains('Reveals personal information'));
  });

  test('every reason has a readable label', () {
    for (final reason in ResponseReportReason.values) {
      expect(reason.label, isNotEmpty);
    }
  });
}
