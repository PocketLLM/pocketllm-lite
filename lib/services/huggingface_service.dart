import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../features/model_browser/domain/hf_model.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';

class HuggingFaceService {
  final NetworkGateway _network;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _hfTokenKey = 'hf_access_token';

  HuggingFaceService({NetworkGateway? network})
      : _network = network ?? NetworkGateway();

  Future<void> setToken(String token) async {
    await _secureStorage.write(key: _hfTokenKey, value: token);
  }

  Future<String?> getToken() async {
    return await _secureStorage.read(key: _hfTokenKey);
  }

  Future<void> removeToken() async {
    await _secureStorage.delete(key: _hfTokenKey);
  }

  Map<String, String> _buildHeaders(String? token) {
    if (token != null && token.isNotEmpty) {
      return {'Authorization': 'Bearer $token'};
    }
    return {};
  }

  Future<List<HFModel>> searchModels({
    String query = '',
    int limit = 40,
    String sort = 'downloads', // downloads, likes, lastModified
    String? library = 'gguf',
    String? filter,
    String? author,
  }) async {
    final token = await getToken();

    // Build URL query parameters
    final Map<String, String> queryParams = {
      'sort': sort,
      'direction': '-1',
      'limit': limit.toString(),
    };
    if (library != null && library.isNotEmpty && library != 'all') {
      queryParams['library'] = library;
    }
    if (filter != null && filter.isNotEmpty) {
      queryParams['filter'] = filter;
    }
    if (author != null && author.isNotEmpty) {
      queryParams['author'] = author;
    }
    if (query.isNotEmpty) {
      queryParams['search'] = query;
    }

    final uri = Uri.https('huggingface.co', '/api/models', queryParams);

    final response = await _network.get(
      uri,
      purpose: ConnectionPurpose.modelSearch,
      trigger: 'huggingface_model_search',
      infoSent: 'Search query and optional authorization token',
      headers: _buildHeaders(token),
    );

    if (response.statusCode == 200) {
      final List<dynamic> jsonList = jsonDecode(response.body);
      return jsonList.map((json) => HFModel.fromJson(json)).toList();
    } else {
      throw Exception(
        'Failed to search HuggingFace models: ${response.statusCode}',
      );
    }
  }

  Future<HFModel> getModelDetails(String modelId) async {
    final token = await getToken();
    final uri = Uri.https('huggingface.co', '/api/models/$modelId');

    final response = await _network.get(
      uri,
      purpose: ConnectionPurpose.modelSearch,
      trigger: 'huggingface_model_details',
      infoSent: 'Model identifier and optional authorization token',
      headers: _buildHeaders(token),
    );

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);

      // Also fetch README.md for description
      String? description;
      try {
        final readmeResponse = await _network.get(
          Uri.parse('https://huggingface.co/$modelId/resolve/main/README.md'),
          purpose: ConnectionPurpose.modelSearch,
          trigger: 'huggingface_model_readme',
          infoSent: 'Model identifier and optional authorization token',
          headers: _buildHeaders(token),
        );
        if (readmeResponse.statusCode == 200) {
          description = readmeResponse.body;
        }
      } catch (_) {
        // Ignore failure to fetch readme
      }

      final baseModel = HFModel.fromJson(json);
      return HFModel(
        id: baseModel.id,
        author: baseModel.author,
        name: baseModel.name,
        downloads: baseModel.downloads,
        likes: baseModel.likes,
        tags: baseModel.tags,
        lastModified: baseModel.lastModified,
        pipelineTag: baseModel.pipelineTag,
        isGated: baseModel.isGated,
        description: description,
        license: baseModel.license,
        licenseUrl: baseModel.licenseUrl,
      );
    } else {
      throw Exception('Failed to get model details: ${response.statusCode}');
    }
  }

  /// Returns true when a `.litertlm` filename targets browser WebGPU, desktop
  /// Intel NPUs, or raw uncompiled NPU archives that cannot run on mobile.
  static bool isIncompatibleMobileLiteRtFile(String filename) {
    final lower = filename.split('/').last.toLowerCase();
    if (!lower.endsWith('.litertlm')) return false;
    return RegExp(r'[-_]web\.litertlm$').hasMatch(lower) ||
        lower.contains('_intel_') ||
        lower.contains('-intel-') ||
        lower.contains('npu_uncompiled') ||
        lower.contains('npu-uncompiled');
  }

  /// Returns true when a `.litertlm` filename is compiled for a specific SoC
  /// NPU (e.g. `Google_Tensor_G5`, `Qualcomm_QCS8275`, `MediaTek`, `Exynos`).
  static bool isSocSpecificLiteRtFile(String filename) {
    final lower = filename.split('/').last.toLowerCase();
    if (!lower.endsWith('.litertlm')) return false;
    return RegExp(
      r'(google[_-]tensor|qualcomm|qcs\d+|sm8\d{3}|mediatek|dimensity|exynos|snapdragon)',
      caseSensitive: false,
    ).hasMatch(lower);
  }

  /// Checks whether a SoC-specific `.litertlm` filename matches the device's
  /// reported [socModel] (for example `Tensor G5` matching `Google_Tensor_G5`).
  static bool matchesDeviceSoc(String filename, String? socModel) {
    if (socModel == null || socModel.trim().isEmpty) return false;
    final cleanSoc = socModel
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
    if (cleanSoc.isEmpty) return false;
    final cleanFile = filename
        .split('/')
        .last
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
    final tokens = cleanSoc
        .split(' ')
        .where((t) => t.length >= 2 && t != 'google' && t != 'qualcomm')
        .toList();
    if (tokens.isEmpty) return false;
    return tokens.every(cleanFile.contains);
  }

  Future<List<HFModelFile>> getModelFiles(
    String modelId, {
    String? deviceSocModel,
  }) async {
    final token = await getToken();
    final uri = Uri.https(
      'huggingface.co',
      '/api/models/$modelId/tree/main',
      const {'expand': 'true', 'recursive': 'true'},
    );

    final response = await _network.get(
      uri,
      purpose: ConnectionPurpose.modelSearch,
      trigger: 'huggingface_model_files',
      infoSent: 'Model identifier and optional authorization token',
      headers: _buildHeaders(token),
    );

    if (response.statusCode == 200) {
      final List<dynamic> jsonList = jsonDecode(response.body);
      final nonFirstShardPattern = RegExp(
        r'-0*(?:[2-9]|[1-9]\d+)-of-\d+\.gguf$',
        caseSensitive: false,
      );

      // Keep standalone runnable .gguf, .litertlm, and SD .safetensors weights:
      // - Exclude vision projectors (mmproj*.gguf) so users never accidentally
      //   download a projector as their primary chat model.
      // - Exclude secondary split shards (-00002-of-0000N.gguf) which cannot
      //   be loaded standalone.
      // - Exclude WebGPU/desktop/uncompiled .litertlm bundles that fail on
      //   Android's native LiteRT-LM runtime.
      var files = jsonList
          .where((item) {
            if (item is! Map) return false;
            if (item['type'] != 'file') return false;
            final path = item['path']?.toString() ?? '';
            final lower = path.toLowerCase();
            final isGguf = lower.endsWith('.gguf');
            final isLiteRtLm = lower.endsWith('.litertlm');
            final isSafetensors = lower.endsWith('.safetensors');
            if (!isGguf && !isLiteRtLm && !isSafetensors) return false;
            final basename = lower.split('/').last;
            if (isGguf) {
              if (basename.contains('mmproj')) return false;
              if (nonFirstShardPattern.hasMatch(basename)) return false;
            }
            if (isLiteRtLm && isIncompatibleMobileLiteRtFile(basename)) {
              return false;
            }
            if (isSafetensors) {
              // Only include single-file checkpoints (skip multi-shard LLM
              // safetensors and text-encoder/VAE subfolders).
              if (lower.contains('/') ||
                  basename.contains('-of-') ||
                  basename.startsWith('model-0') ||
                  basename.contains('vae') ||
                  basename.contains('clip') ||
                  basename.contains('t5xxl')) {
                return false;
              }
            }
            return true;
          })
          .map((item) =>
              HFModelFile.fromJson(Map<String, dynamic>.from(item), modelId))
          .toList();

      // If universal mobile .litertlm files exist, hide NPU bundles compiled
      // for other chips so users never pick a mismatched SoC variant by mistake.
      final hasUniversalLiteRt = files.any(
        (f) =>
            f.filename.toLowerCase().endsWith('.litertlm') &&
            !isSocSpecificLiteRtFile(f.filename),
      );
      if (hasUniversalLiteRt) {
        files = files
            .where((f) =>
                !f.filename.toLowerCase().endsWith('.litertlm') ||
                !isSocSpecificLiteRtFile(f.filename) ||
                matchesDeviceSoc(f.filename, deviceSocModel))
            .toList();
      }

      // Prefer universal mobile LiteRT-LM and mobile-friendly Q4_K_M / Q4_K_S
      // first, then sort by size.
      int rank(HFModelFile f) {
        final lower = f.filename.split('/').last.toLowerCase();
        if (lower.endsWith('.litertlm')) {
          final isGpuOnly =
              lower.contains('-gpu.litertlm') || lower.contains('_gpu.litertlm');
          final isSoc = isSocSpecificLiteRtFile(lower);
          if (!isGpuOnly && !isSoc) return 0; // Universal mobile CPU+GPU
          if (isGpuOnly) return 1;
          if (isSoc && matchesDeviceSoc(lower, deviceSocModel)) return 2;
          return 3;
        }
        final t = f.type.toUpperCase();
        if (t == 'Q4_K_M') return 0;
        if (t == 'Q4_K_S' || t == 'IQ4_XS' || t == 'IQ4_NL') return 1;
        if (t == 'Q4_0' || t == 'Q5_K_M') return 2;
        if (t == 'Q8_0') return 3;
        return 4;
      }

      files.sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        if (r != 0) return r;
        return a.sizeBytes.compareTo(b.sizeBytes);
      });
      return files;
    } else {
      throw Exception('Failed to get model files: ${response.statusCode}');
    }
  }
}
