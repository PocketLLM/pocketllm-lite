import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../services/model_bundle_validator.dart';
import '../../../services/model_storage_service.dart';
import '../../../services/gguf_starter_catalog.dart';
import '../domain/model_store_model.dart';

/// The curated GGUF models first (they need no catalog server), then the
/// Cactus catalog. A Cactus catalog outage no longer empties the store.
final modelStoreCatalogProvider =
    FutureProvider<List<ModelStoreModel>>((ref) async {
  var remote = const <ModelStoreModel>[];
  try {
    remote = await ref.watch(modelStoreServiceProvider).fetchCatalog();
  } catch (_) {
    // The curated list below still works without the remote catalog.
  }
  return [...ggufStarterStoreModels(), ...remote];
});

final installedStoreModelIdsProvider = FutureProvider<Set<String>>((ref) async {
  final root = await ModelStorageService.instance.getModelDirectory();
  final ids = <String>{};
  await for (final entity in root.list(followLinks: false)) {
    if (entity is! Directory ||
        entity.uri.pathSegments
            .where((part) => part.isNotEmpty)
            .last
            .startsWith(
              '.',
            )) {
      continue;
    }
    final inspection = await const ModelBundleValidator().inspect(entity);
    final valid =
        inspection.isRunnable || inspection.format == LocalModelFormat.gguf;
    if (valid) {
      ids.add(entity.uri.pathSegments.where((e) => e.isNotEmpty).last);
    }
  }
  return ids;
});
