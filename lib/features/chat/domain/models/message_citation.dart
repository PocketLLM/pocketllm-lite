import 'dart:convert';

/// A passage of an indexed document that was given to the model while it wrote
/// a reply. It is kept with the reply so the person can open the source later.
///
/// This records what was *supplied* to the model, not a guarantee that the
/// model used or quoted it, and the interface says so.
class MessageCitation {
  const MessageCitation({
    required this.filename,
    required this.excerpt,
    this.documentId,
    this.chunkId,
    this.page,
    this.section,
  });

  final String filename;
  final String excerpt;
  final String? documentId;
  final String? chunkId;
  final int? page;
  final int? section;

  /// Short label for a chip, e.g. `report.pdf, p. 3`.
  String get label {
    if (page != null) return '$filename, p. $page';
    if (section != null) return '$filename, section $section';
    return filename;
  }

  Map<String, dynamic> toJson() => {
        'filename': filename,
        'excerpt': excerpt,
        if (documentId != null) 'documentId': documentId,
        if (chunkId != null) 'chunkId': chunkId,
        if (page != null) 'page': page,
        if (section != null) 'section': section,
      };

  String encode() => jsonEncode(toJson());

  /// Returns null for anything that is not a well-formed citation, so a damaged
  /// stored value never breaks showing a chat.
  static MessageCitation? tryDecode(String source) {
    try {
      final data = jsonDecode(source);
      if (data is! Map) return null;
      final filename = data['filename'];
      final excerpt = data['excerpt'];
      if (filename is! String || excerpt is! String) return null;
      return MessageCitation(
        filename: filename,
        excerpt: excerpt,
        documentId: data['documentId'] as String?,
        chunkId: data['chunkId'] as String?,
        page: data['page'] as int?,
        section: data['section'] as int?,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is MessageCitation &&
      other.filename == filename &&
      other.excerpt == excerpt &&
      other.documentId == documentId &&
      other.chunkId == chunkId &&
      other.page == page &&
      other.section == section;

  @override
  int get hashCode =>
      Object.hash(filename, excerpt, documentId, chunkId, page, section);
}
