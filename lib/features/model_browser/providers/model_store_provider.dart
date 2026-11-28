import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/providers.dart';
import '../../../services/gguf_starter_catalog.dart';
import '../../../services/llama_cpp_inference_service.dart';
import '../../../services/model_bundle_validator.dart';
import '../../../services/model_storage_service.dart';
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
    try {
      final name = p.basename(entity.path);
      if (name.startsWith('.')) continue;
      if (entity is Directory) {
        final inspection = await const ModelBundleValidator().inspect(entity);
        if (inspection.isRunnable) {
          ids.add(name);
        } else if (inspection.format == LocalModelFormat.gguf) {
          final files = await entity
              .list(recursive: true, followLinks: false)
              .where((item) => item is File)
              .cast<File>()
              .where((file) => !ModelBundleValidator.isArchiveJunk(
                  p.relative(file.path, from: entity.path)))
              .toList();
          if (pickPrimaryGguf(files) != null) {
            ids.add(name);
          }
        }
      } else if (entity is File &&
          name.toLowerCase().endsWith('.gguf') &&
          !name.toLowerCase().contains('mmproj')) {
        ids.add(p.basenameWithoutExtension(name));
      }
    } catch (_) {
      // Skip unreadable entries rather than breaking installed model detection.
    }
  }
  return ids;
});
