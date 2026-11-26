import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/services/gguf_starter_catalog.dart';

void main() {
  test('every starter entry is complete and verifiable', () {
    final ids = <String>{};
    for (final model in ggufStarterCatalog) {
      expect(ids.add(model.id), isTrue, reason: 'duplicate id ${model.id}');
      expect(model.sha256, matches(RegExp(r'^[0-9a-f]{64}$')),
          reason: '${model.id} needs a pinned SHA-256');
      expect(model.sizeBytes, greaterThan(100 * 1024 * 1024));
      expect(model.filename, endsWith('.gguf'));
      expect(model.license, isNotEmpty);
      expect(model.downloadUrl, startsWith('https://huggingface.co/'));
      expect(model.description, isNotEmpty);
    }
  });

  test('the id matches the folder the downloader installs into', () {
    // ModelStorageService.targetPathFor() derives the folder from the file
    // name; the id must match it so installed models are recognised.
    for (final model in ggufStarterCatalog) {
      final folder = p
          .basenameWithoutExtension(model.filename)
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9._-]+'), '-')
          .replaceAll(RegExp(r'-+'), '-')
          .replaceAll(RegExp(r'^-|-$'), '');
      expect(model.id, folder, reason: model.filename);
    }
  });

  test('store entries carry the exact byte size for verification', () {
    for (final entry in ggufStarterStoreModels()) {
      expect(entry.isGguf, isTrue);
      expect(entry.sizeBytes, isNotNull);
      expect(entry.sha256, isNotNull);
    }
  });

  test('only a model that was actually run is labelled as run', () {
    final verified =
        ggufStarterCatalog.where((m) => m.verifiedOnDevice).map((m) => m.id);
    expect(verified, ['qwen3-0.6b-q4_k_m']);
  });

  test('featured models come first and cover small to large', () {
    final store = ggufStarterStoreModels();
    final firstNonFeatured = store.indexWhere((m) => !m.featured);
    expect(store.take(firstNonFeatured).every((m) => m.featured), isTrue);
    expect(store.where((m) => m.featured).length, greaterThanOrEqualTo(3));
  });

  test('a vision model carries a verified projector in the same repo', () {
    final vision =
        ggufStarterCatalog.where((m) => m.companion != null).toList();
    expect(vision, isNotEmpty);
    for (final model in vision) {
      final companion = model.companion!;
      expect(companion.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(companion.sizeBytes, greaterThan(1024 * 1024));
      expect(companion.filename.toLowerCase(), startsWith('mmproj'));
      final store = model.toStoreModel();
      expect(store.hasCompanion, isTrue);
      expect(store.capabilities, contains('Vision'));
      expect(store.companionUrl, endsWith(companion.filename));
    }
  });
}
