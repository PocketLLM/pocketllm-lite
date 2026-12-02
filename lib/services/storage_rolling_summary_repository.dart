import 'context_compactor.dart';
import 'generation_pipeline.dart';
import '../core/constants/app_constants.dart';
import 'storage_service.dart';

class StorageRollingSummaryRepository implements RollingSummaryRepository {
  final StorageService _storage;

  const StorageRollingSummaryRepository(this._storage);

  String _key(String conversationId) =>
      '${AppConstants.rollingSummaryPrefixKey}$conversationId';

  @override
  Future<String?> load(String conversationId) async {
    final checkpoint = await loadCheckpoint(conversationId);
    return checkpoint?.summary;
  }

  @override
  Future<void> save(String conversationId, String summary) {
    return saveCheckpoint(
      conversationId,
      CompactionCheckpoint(
        summary: summary,
        compactedMessageCount: 0,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<CompactionCheckpoint?> loadCheckpoint(String conversationId) async {
    final value = _storage.getSetting(_key(conversationId));
    return CompactionCheckpoint.fromRaw(value);
  }

  @override
  Future<void> saveCheckpoint(
    String conversationId,
    CompactionCheckpoint checkpoint,
  ) {
    return _storage.saveSetting(_key(conversationId), checkpoint.toJson());
  }
}
