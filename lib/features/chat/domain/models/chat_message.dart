import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'message_citation.dart';
import 'text_file_attachment.dart';
import 'tool_call_record.dart';

part 'chat_message.g.dart';

@HiveType(typeId: 0)
class ChatMessage {
  @HiveField(0)
  final String role; // 'user' or 'assistant'

  @HiveField(1)
  final String content;

  @HiveField(2)
  final DateTime timestamp;

  @HiveField(3)
  final List<String>? images; // Base64 strings

  @HiveField(4)
  final List<TextFileAttachment>? attachments;

  @HiveField(5)
  final String? thinkingContent;

  /// Document passages given to the model for this reply, each stored as the
  /// JSON from `MessageCitation.encode`. Null for replies that used no
  /// documents and for chats saved before this field existed.
  @HiveField(6)
  final List<String>? citations;

  /// The PixelOrb seed of the persona or agent that wrote this reply, stamped
  /// when the reply is created so old messages keep their look after the
  /// persona is renamed, switched or deleted. Null for user messages and for
  /// chats saved before this field existed.
  @HiveField(7)
  final String? avatarSeed;

  /// Tool calls executed during this assistant turn, each stored as JSON from
  /// `ToolCallRecord.encode`. Null for plain replies and older chats.
  @HiveField(8)
  final List<String>? toolCalls;

  /// True after the user edits this prompt in-place.
  @HiveField(9)
  final bool? isEdited;

  /// Generation speed in tokens per second, recorded once an assistant reply
  /// completes. Null for user messages and replies saved before this field.
  @HiveField(10)
  final double? tokensPerSecond;

  /// Retrieved snippets shown as numbered source previews for this reply.
  @HiveField(11)
  final List<Map<String, dynamic>>? ragCitations;

  /// Whether retrieval ran and returned at least one source for this reply.
  @HiveField(12)
  final bool? hasRetrievedSources;

  // Cache hashCode to avoid expensive re-calculation, especially for messages with images.
  // This is safe because the images list is made unmodifiable in the constructor.
  // ignore: prefer_final_fields
  int? _cachedHashCode;

  ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    List<String>? images,
    List<TextFileAttachment>? attachments,
    this.thinkingContent,
    List<String>? citations,
    this.avatarSeed,
    List<String>? toolCalls,
    this.isEdited,
    this.tokensPerSecond,
    List<Map<String, dynamic>>? ragCitations,
    this.hasRetrievedSources,
  })  : ragCitations = ragCitations == null
            ? null
            : List.unmodifiable(
                ragCitations.map(
                  (citation) => Map<String, dynamic>.unmodifiable(citation),
                ),
              ),
        images = images != null ? List.unmodifiable(images) : null,
        attachments =
            attachments != null ? List.unmodifiable(attachments) : null,
        citations = citations != null ? List.unmodifiable(citations) : null,
        toolCalls = toolCalls != null ? List.unmodifiable(toolCalls) : null;

  ChatMessage copyWith({
    String? role,
    String? content,
    DateTime? timestamp,
    List<String>? images,
    List<TextFileAttachment>? attachments,
    String? thinkingContent,
    List<String>? citations,
    String? avatarSeed,
    List<String>? toolCalls,
    bool? isEdited,
    double? tokensPerSecond,
    List<Map<String, dynamic>>? ragCitations,
    bool? hasRetrievedSources,
  }) {
    return ChatMessage(
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      images: images ?? this.images,
      attachments: attachments ?? this.attachments,
      thinkingContent: thinkingContent ?? this.thinkingContent,
      citations: citations ?? this.citations,
      avatarSeed: avatarSeed ?? this.avatarSeed,
      toolCalls: toolCalls ?? this.toolCalls,
      isEdited: isEdited ?? this.isEdited,
      tokensPerSecond: tokensPerSecond ?? this.tokensPerSecond,
      ragCitations: ragCitations ?? this.ragCitations,
      hasRetrievedSources: hasRetrievedSources ?? this.hasRetrievedSources,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ChatMessage &&
        other.role == role &&
        other.content == content &&
        other.timestamp == timestamp &&
        listEquals(other.images, images) &&
        listEquals(other.attachments, attachments) &&
        listEquals(other.citations, citations) &&
        listEquals(other.toolCalls, toolCalls) &&
        other.avatarSeed == avatarSeed &&
        other.thinkingContent == thinkingContent &&
        other.isEdited == isEdited &&
        other.tokensPerSecond == tokensPerSecond &&
        _sameRagCitations(other.ragCitations) &&
        other.hasRetrievedSources == hasRetrievedSources;
  }

  bool _sameRagCitations(List<Map<String, dynamic>>? other) {
    if (identical(ragCitations, other)) return true;
    if (ragCitations == null ||
        other == null ||
        ragCitations!.length != other.length) {
      return false;
    }
    for (var index = 0; index < ragCitations!.length; index++) {
      if (!mapEquals(ragCitations![index], other[index])) return false;
    }
    return true;
  }

  @override
  int get hashCode {
    _cachedHashCode ??= Object.hash(
      role,
      content,
      timestamp,
      // Use Object.hashAll for lists to generate a consistent hash code based on content
      images != null ? Object.hashAll(images!) : null,
      attachments != null ? Object.hashAll(attachments!) : null,
      thinkingContent,
      citations != null ? Object.hashAll(citations!) : null,
      toolCalls != null ? Object.hashAll(toolCalls!) : null,
      avatarSeed,
      isEdited,
      tokensPerSecond,
      ragCitations == null
          ? null
          : Object.hashAll(
              ragCitations!.map((item) {
                final entries = item.entries.toList()
                  ..sort((left, right) => left.key.compareTo(right.key));
                return Object.hashAll(
                  entries.map((entry) => Object.hash(entry.key, entry.value)),
                );
              }),
            ),
      hasRetrievedSources,
    );
    return _cachedHashCode!;
  }
}

extension ChatMessageCitations on ChatMessage {
  /// The readable citations, skipping any stored value that cannot be decoded.
  List<MessageCitation> get decodedCitations => [
        for (final raw in citations ?? const <String>[])
          if (MessageCitation.tryDecode(raw) case final c?) c,
      ];
}

extension ChatMessageToolCalls on ChatMessage {
  /// Decoded tool-call timeline entries for this message.
  List<ToolCallRecord> get decodedToolCalls => [
        for (final raw in toolCalls ?? const <String>[])
          if (ToolCallRecord.tryDecode(raw) case final r?) r,
      ];
}
