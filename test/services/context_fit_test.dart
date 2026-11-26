import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/context_fit.dart';

void main() {
  int cost(String s) => s.length;

  test('everything is kept when it fits', () {
    final r = fitToContext(['aa', 'bb', 'cc'], budget: 100, cost: cost);
    expect(r.kept, ['aa', 'bb', 'cc']);
    expect(r.trimmed, isFalse);
  });

  test('the oldest turns are dropped first, order is preserved', () {
    final r =
        fitToContext(['aaaa', 'bbbb', 'cccc', 'dd'], budget: 9, cost: cost);
    expect(r.kept, ['cccc', 'dd']);
    expect(r.droppedCount, 2);
  });

  test('the newest turn is kept even if it alone is over budget', () {
    final r = fitToContext(['a', 'b', 'x' * 500], budget: 10, cost: cost);
    expect(r.kept, ['x' * 500]);
    expect(r.droppedCount, 2);
  });

  test('stops at the first turn that does not fit, never skips over it', () {
    // A small old turn must not be kept while a big newer one is dropped,
    // or the conversation would have a hole in the middle.
    final r = fitToContext(['s', 'BIGBIGBIG', 'ok'], budget: 5, cost: cost);
    expect(r.kept, ['ok']);
  });

  test('empty input is fine', () {
    final r = fitToContext(<String>[], budget: 10, cost: cost);
    expect(r.kept, isEmpty);
    expect(r.droppedCount, 0);
  });

  test('estimate leans high so trimming errs towards fitting', () {
    expect(estimateTokens('x' * 300), greaterThanOrEqualTo(100));
    expect(estimateTokens(''), greaterThan(0));
  });
}
