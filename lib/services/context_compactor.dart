import 'dart:async';

import '../features/chat/domain/models/chat_message.dart';
import 'context_budget_manager.dart';

/// Outcome of a context compaction pass (inspired by Google AI Edge Gallery's
/// ContextCompactor contract).
enum CompactionStatus {
  /// Context usage was within the active threshold; no compaction ran.
  notNeeded,

  /// Older turns were summarized and replaced with a compact rolling summary.
  compacted,

  /// Summarization failed or was unavailable; fell back to dropping oldest turns.
  truncatedFallback,

  /// Context could not be compacted within the active window.
  failed,
}

/// Live compaction lifecycle event emitted to the UI ("Compacting context…",
/// then before/after token counts once settled).
class CompactionEvent {
  final bool isRunning;
  final CompactionStatus? status;
  final int tokensBefore;
  final int tokensAfter;
  final int omittedCount;
  final String? notice;

  const CompactionEvent({
    required this.isRunning,
    this.status,
    required this.tokensBefore,
    this.tokensAfter = 0,
    this.omittedCount = 0,
    this.notice,
  });

  const CompactionEvent.started({required this.tokensBefore})
      : isRunning = true,
        status = null,
        tokensAfter = tokensBefore,
        omittedCount = 0,
        notice = 'Compacting conversation context…';
}

/// Persisted checkpoint for rolling-merge compaction so subsequent compaction
/// passes only summarize new delta turns and merge them into [summary] instead
/// of re-summarizing old history from scratch.
class CompactionCheckpoint {
  final String summary;
  final int compactedMessageCount;
  final int summaryTokens;
  final DateTime updatedAt;

  const CompactionCheckpoint({
    required this.summary,
    required this.compactedMessageCount,
    this.summaryTokens = 0,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'summary': summary,
        'compactedMessageCount': compactedMessageCount,
        'summaryTokens': summaryTokens,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  static CompactionCheckpoint? fromRaw(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return CompactionCheckpoint(
        summary: raw.trim(),
        compactedMessageCount: 0,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    }
    if (raw is Map) {
      final summary = (raw['summary'] as String?)?.trim() ?? '';
      if (summary.isEmpty) return null;
      return CompactionCheckpoint(
        summary: summary,
        compactedMessageCount:
            (raw['compactedMessageCount'] as num?)?.toInt() ?? 0,
        summaryTokens: (raw['summaryTokens'] as num?)?.toInt() ?? 0,
        updatedAt: DateTime.tryParse(raw['updatedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    }
    return null;
  }
}

/// Full result returned by a [ContextCompactor].
class CompactionResult {
  final CompactionStatus status;
  final List<ChatMessage> fittedMessages;
  final String? rollingSummary;
  final int tokensBefore;
  final int tokensAfter;
  final int remainingBudget;
  final int omittedMessageCount;
  final int compactedMessageCount;
  final String? notice;

  const CompactionResult({
    required this.status,
    required this.fittedMessages,
    required this.tokensBefore,
    required this.tokensAfter,
    required this.remainingBudget,
    this.rollingSummary,
    this.omittedMessageCount = 0,
    this.compactedMessageCount = 0,
    this.notice,
  });

  bool get didCompact =>
      status == CompactionStatus.compacted ||
      status == CompactionStatus.truncatedFallback;
}

/// Input parameters for a compaction attempt.
class CompactionRequest {
  final List<ChatMessage> messages;
  final int maxContextTokens;
  final String? conversationId;
  final String? systemPrompt;
  final String? documentContext;
  final String? memoryContext;
  final String? modelId;
  final String? rollingSummary;
  final int previouslyCompactedCount;
  final int? responseReservationTokens;
  final int toolSchemaCount;
  final bool force;

  const CompactionRequest({
    required this.messages,
    required this.maxContextTokens,
    this.conversationId,
    this.systemPrompt,
    this.documentContext,
    this.memoryContext,
    this.modelId,
    this.rollingSummary,
    this.previouslyCompactedCount = 0,
    this.responseReservationTokens,
    this.toolSchemaCount = 0,
    this.force = false,
  });
}

/// Single compaction contract implemented by summarization, truncation, and
/// chained fallback compactors.
abstract class ContextCompactor {
  Future<CompactionResult> compact(
    CompactionRequest request, {
    ConversationSummarizer? summarizer,
    void Function(CompactionEvent event)? onEvent,
  });
}

/// Primary compactor: triggers when estimated prompt usage exceeds
/// [thresholdRatio] (default 75%) of the active window (or on overflow /
/// [CompactionRequest.force]), asks the model to summarize older turns into a
/// bounded rolling summary (~1000 words / 1350 tokens max, min 16 tokens), and
/// resets the history prefix with that summary.
///
/// Guarded by a per-conversation mutex so concurrent calls never race on the
/// same session summary.
class SummarizationContextCompactor implements ContextCompactor {
  static const double defaultThresholdRatio = 0.75;
  static const int maxSummaryWords = 1000;
  static const int maxSummaryTokens = 1350;
  static const int minSummaryChars = 16;

  final ContextBudgetManager _budgetManager;
  final double thresholdRatio;
  final Map<String, Future<void>> _locks = {};

  SummarizationContextCompactor({
    ContextBudgetManager? budgetManager,
    this.thresholdRatio = defaultThresholdRatio,
  }) : _budgetManager = budgetManager ?? ContextBudgetManager();

  @override
  Future<CompactionResult> compact(
    CompactionRequest request, {
    ConversationSummarizer? summarizer,
    void Function(CompactionEvent event)? onEvent,
  }) async {
    final lockKey = request.conversationId ?? '__default__';
    final previous = _locks[lockKey];
    final gate = Completer<void>();
    _locks[lockKey] = gate.future;
    if (previous != null) {
      await previous.catchError((_) {});
    }

    try {
      return await _compactLocked(request, summarizer, onEvent);
    } finally {
      gate.complete();
      if (identical(_locks[lockKey], gate.future)) {
        _locks.remove(lockKey);
      }
    }
  }

  Future<CompactionResult> _compactLocked(
    CompactionRequest request,
    ConversationSummarizer? summarizer,
    void Function(CompactionEvent event)? onEvent,
  ) async {
    // When a rolling checkpoint already covers the oldest prefix, skip those
    // turns so we never re-summarize or double-count old history.
    final hasCheckpoint = request.rollingSummary?.trim().isNotEmpty == true &&
        request.previouslyCompactedCount > 0 &&
        request.previouslyCompactedCount < request.messages.length;
    final baseCompactedCount =
        hasCheckpoint ? request.previouslyCompactedCount : 0;
    final activeMessages = hasCheckpoint
        ? request.messages.skip(baseCompactedCount).toList(growable: false)
        : request.messages;

    final totalBefore = _estimateTotalTokens(request, activeMessages);
    final initial = _budgetManager.fitContext(
      messages: activeMessages,
      maxContextTokens: request.maxContextTokens,
      systemPrompt: request.systemPrompt,
      documentContext: request.documentContext,
      memoryContext: request.memoryContext,
      modelId: request.modelId,
      rollingSummary: request.rollingSummary,
      responseReservationTokens: request.responseReservationTokens,
    );

    final thresholdTokens = (request.maxContextTokens * thresholdRatio).round();
    final needsProactiveCompaction =
        activeMessages.length >= 4 && totalBefore > thresholdTokens;
    final needsCompaction = request.force ||
        initial.omittedMessageCount > 0 ||
        needsProactiveCompaction;

    if (!needsCompaction) {
      final fitted = hasCheckpoint
          ? _prependRollingSummary(
              initial.fittedMessages,
              request.rollingSummary!.trim(),
              request.messages[baseCompactedCount - 1].timestamp,
            )
          : initial.fittedMessages;
      return CompactionResult(
        status: CompactionStatus.notNeeded,
        fittedMessages: fitted,
        rollingSummary: initial.rollingSummary,
        tokensBefore: totalBefore,
        tokensAfter: initial.totalTokensUsed,
        remainingBudget: initial.remainingBudget,
        omittedMessageCount: baseCompactedCount,
        compactedMessageCount: baseCompactedCount,
      );
    }

    if (summarizer == null) {
      throw const ContextSummaryError(
        'No conversation summarizer is configured.',
      );
    }

    // Decide which newly aged-out delta turns to fold into the rolling summary.
    final deltaCount = initial.omittedMessageCount > 0
        ? initial.omittedMessageCount
        : (activeMessages.length - 2).clamp(1, activeMessages.length - 1);
    if (deltaCount <= 0) {
      final fitted = hasCheckpoint
          ? _prependRollingSummary(
              initial.fittedMessages,
              request.rollingSummary!.trim(),
              request.messages[baseCompactedCount - 1].timestamp,
            )
          : initial.fittedMessages;
      return CompactionResult(
        status: CompactionStatus.notNeeded,
        fittedMessages: fitted,
        rollingSummary: initial.rollingSummary,
        tokensBefore: totalBefore,
        tokensAfter: initial.totalTokensUsed,
        remainingBudget: initial.remainingBudget,
        omittedMessageCount: baseCompactedCount,
        compactedMessageCount: baseCompactedCount,
      );
    }

    onEvent?.call(CompactionEvent.started(tokensBefore: totalBefore));

    final deltaOlderMessages =
        activeMessages.take(deltaCount).toList(growable: false);
    final recentMessages =
        activeMessages.skip(deltaCount).toList(growable: false);

    final rawSummary =
        (await summarizer(deltaOlderMessages, request.rollingSummary)).trim();
    if (rawSummary.length < minSummaryChars) {
      throw const ContextSummaryError(
        'The local summarizer returned an empty or too-short summary.',
      );
    }

    final boundedSummary = _capSummary(rawSummary, modelId: request.modelId);

    // Re-fit only the uncompacted recent turns with the merged rolling summary.
    final refitted = _budgetManager.fitContext(
      messages: recentMessages,
      maxContextTokens: request.maxContextTokens,
      systemPrompt: request.systemPrompt,
      documentContext: request.documentContext,
      memoryContext: request.memoryContext,
      modelId: request.modelId,
      rollingSummary: boundedSummary,
      responseReservationTokens: request.responseReservationTokens,
    );

    final withSummaryMessage = _prependRollingSummary(
      refitted.fittedMessages,
      boundedSummary,
      deltaOlderMessages.last.timestamp,
    );

    final afterTokens = refitted.totalTokensUsed;
    final newCompactedCount = baseCompactedCount + deltaCount;
    final totalOmitted = newCompactedCount + refitted.omittedMessageCount;
    final notice =
        'Compacted $deltaCount earlier turns ($totalBefore → $afterTokens tokens).';

    onEvent?.call(
      CompactionEvent(
        isRunning: false,
        status: CompactionStatus.compacted,
        tokensBefore: totalBefore,
        tokensAfter: afterTokens,
        omittedCount: totalOmitted,
        notice: notice,
      ),
    );

    return CompactionResult(
      status: CompactionStatus.compacted,
      fittedMessages: withSummaryMessage,
      rollingSummary: boundedSummary,
      tokensBefore: totalBefore,
      tokensAfter: afterTokens,
      remainingBudget: refitted.remainingBudget,
      omittedMessageCount: totalOmitted,
      compactedMessageCount: newCompactedCount,
      notice: notice,
    );
  }

  List<ChatMessage> _prependRollingSummary(
    List<ChatMessage> fitted,
    String summary,
    DateTime timestamp,
  ) {
    if (fitted.isNotEmpty &&
        fitted.first.role == 'system' &&
        fitted.first.content.startsWith('Rolling conversation summary:')) {
      return fitted;
    }
    return [
      ChatMessage(
        role: 'system',
        content: 'Rolling conversation summary:\n$summary',
        timestamp: timestamp,
      ),
      ...fitted,
    ];
  }

  int _estimateTotalTokens(
    CompactionRequest request,
    List<ChatMessage> activeMessages,
  ) {
    var total = _budgetManager.estimateTokens(
          request.systemPrompt ?? '',
          modelId: request.modelId,
        ) +
        _budgetManager.estimateTokens(
          request.documentContext ?? '',
          modelId: request.modelId,
        ) +
        _budgetManager.estimateTokens(
          request.memoryContext ?? '',
          modelId: request.modelId,
        ) +
        _budgetManager.estimateTokens(
          request.rollingSummary ?? '',
          modelId: request.modelId,
        ) +
        request.toolSchemaCount * 64;
    for (final m in activeMessages) {
      total += _budgetManager.estimateTokens(
        m.content,
        modelId: request.modelId,
      );
    }
    return total;
  }

  String _capSummary(String summary, {String? modelId}) {
    var result = summary.trim();
    final words = result.split(RegExp(r'\s+'));
    if (words.length > maxSummaryWords) {
      result = words.take(maxSummaryWords).join(' ');
    }
    while (_budgetManager.estimateTokens(result, modelId: modelId) >
            maxSummaryTokens &&
        result.length > 256) {
      result = result.substring(0, (result.length * 0.85).round()).trimRight();
    }
    return result;
  }
}

/// Fallback compactor: drops oldest messages while budgeting ~64 tokens per
/// tool schema so the newest turns and system prompt always fit.
class TruncationContextCompactor implements ContextCompactor {
  final ContextBudgetManager _budgetManager;

  TruncationContextCompactor({ContextBudgetManager? budgetManager})
      : _budgetManager = budgetManager ?? ContextBudgetManager();

  @override
  Future<CompactionResult> compact(
    CompactionRequest request, {
    ConversationSummarizer? summarizer,
    void Function(CompactionEvent event)? onEvent,
  }) async {
    final toolReserve = request.toolSchemaCount * 64;
    final effectiveWindow = (request.maxContextTokens - toolReserve)
        .clamp(256, request.maxContextTokens);

    var totalBefore = _budgetManager.estimateTokens(
          request.systemPrompt ?? '',
          modelId: request.modelId,
        ) +
        toolReserve;
    for (final m in request.messages) {
      totalBefore += _budgetManager.estimateTokens(
        m.content,
        modelId: request.modelId,
      );
    }

    final fitted = _budgetManager.fitContext(
      messages: request.messages,
      maxContextTokens: effectiveWindow,
      systemPrompt: request.systemPrompt,
      documentContext: request.documentContext,
      memoryContext: request.memoryContext,
      modelId: request.modelId,
      rollingSummary: request.rollingSummary,
      responseReservationTokens: request.responseReservationTokens,
    );

    final status = fitted.omittedMessageCount > 0
        ? CompactionStatus.truncatedFallback
        : CompactionStatus.notNeeded;
    final notice = fitted.omittedMessageCount > 0
        ? 'Trimmed ${fitted.omittedMessageCount} older turns to fit context ($totalBefore → ${fitted.totalTokensUsed} tokens).'
        : null;

    if (status == CompactionStatus.truncatedFallback) {
      onEvent?.call(
        CompactionEvent(
          isRunning: false,
          status: status,
          tokensBefore: totalBefore,
          tokensAfter: fitted.totalTokensUsed,
          omittedCount: fitted.omittedMessageCount,
          notice: notice,
        ),
      );
    }

    return CompactionResult(
      status: status,
      fittedMessages: fitted.fittedMessages,
      rollingSummary: fitted.rollingSummary,
      tokensBefore: totalBefore,
      tokensAfter: fitted.totalTokensUsed,
      remainingBudget: fitted.remainingBudget,
      omittedMessageCount: fitted.omittedMessageCount,
      notice: notice,
    );
  }
}

/// Runs [primary] (summarization at ~75%) and falls back cleanly to [fallback]
/// (oldest-turn truncation) on any summarization error.
class ChainedContextCompactor implements ContextCompactor {
  final ContextCompactor primary;
  final ContextCompactor fallback;

  ChainedContextCompactor({
    ContextCompactor? primary,
    ContextCompactor? fallback,
    ContextBudgetManager? budgetManager,
  })  : primary = primary ??
            SummarizationContextCompactor(budgetManager: budgetManager),
        fallback = fallback ??
            TruncationContextCompactor(budgetManager: budgetManager);

  @override
  Future<CompactionResult> compact(
    CompactionRequest request, {
    ConversationSummarizer? summarizer,
    void Function(CompactionEvent event)? onEvent,
  }) async {
    try {
      return await primary.compact(
        request,
        summarizer: summarizer,
        onEvent: onEvent,
      );
    } on ContextWindowError {
      rethrow;
    } catch (_) {
      return fallback.compact(
        request,
        summarizer: null,
        onEvent: onEvent,
      );
    }
  }
}
