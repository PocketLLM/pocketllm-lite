/// Keeps a prompt inside the model's context window.
///
/// The on-device model has a fixed window (2048 tokens by default). A long chat
/// plus a document excerpt can be larger than that. Rather than let the runtime
/// fail or silently cut the middle, the oldest turns are left out and the
/// system prompt and the latest message are always kept.
class ContextFitResult<T> {
  const ContextFitResult(this.kept, this.droppedCount);

  /// Turns to send, oldest first.
  final List<T> kept;

  /// How many of the oldest turns did not fit.
  final int droppedCount;

  bool get trimmed => droppedCount > 0;
}

/// A cheap token estimate used when the runtime cannot count exactly. It leans
/// high (3 characters per token) so a trimmed prompt errs towards fitting.
int estimateTokens(String text) => (text.length / 3).ceil() + 4;

/// Chooses the newest turns of [turns] whose total cost fits in [budget].
///
/// The newest turn is always kept, even when it alone is over budget, because
/// dropping the question being asked would be worse than a long prompt.
ContextFitResult<T> fitToContext<T>(
  List<T> turns, {
  required int budget,
  required int Function(T turn) cost,
}) {
  if (turns.isEmpty) return ContextFitResult<T>(const [], 0);
  final kept = <T>[turns.last];
  var used = cost(turns.last);
  for (var i = turns.length - 2; i >= 0; i--) {
    final next = cost(turns[i]);
    if (used + next > budget) break;
    used += next;
    kept.add(turns[i]);
  }
  final ordered = kept.reversed.toList(growable: false);
  return ContextFitResult<T>(ordered, turns.length - ordered.length);
}
