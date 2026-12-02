import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/providers.dart';
import '../core/widgets/ml_kit_consent.dart';

/// One local Stable Diffusion checkpoint or diffusion GGUF/Safetensors file
/// discovered in the app's `image_models` directory.
class LocalImageModel {
  final String id;
  final String name;
  final String filePath;
  final int sizeBytes;
  final String? taesdPath;

  const LocalImageModel({
    required this.id,
    required this.name,
    required this.filePath,
    required this.sizeBytes,
    this.taesdPath,
  });

  double get sizeGb => sizeBytes / (1024 * 1024 * 1024);
}

class ImageStudioProgress {
  final double? fraction;
  final String status;
  const ImageStudioProgress({required this.status, this.fraction});
}

class GeneratedImageOutput {
  final String filePath;
  final int width;
  final int height;
  final int seed;
  final Duration elapsed;

  const GeneratedImageOutput({
    required this.filePath,
    required this.width,
    required this.height,
    required this.seed,
    required this.elapsed,
  });
}

class BackgroundRemovalResult {
  final String filePath;
  final int width;
  final int height;

  const BackgroundRemovalResult({
    required this.filePath,
    required this.width,
    required this.height,
  });
}

class ImageStudioError implements Exception {
  final String message;
  const ImageStudioError(this.message);

  @override
  String toString() => message;
}

/// Abstraction over `llamadart`'s [ImageGenerationEngine] so generation logic
/// and memory handoff can be tested without loading a native diffusion model.
abstract class ImageGenerationRunner {
  Future<ImageGenerationCapabilities> checkRuntime();
  Future<GeneratedImageOutput> generate({
    required LocalImageModel model,
    required String prompt,
    required String negativePrompt,
    required int width,
    required int height,
    required int steps,
    required double guidanceScale,
    int? seed,
    required Directory outputDirectory,
    void Function(ImageStudioProgress progress)? onProgress,
  });
  void cancel();
}

class LlamadartImageGenerationRunner implements ImageGenerationRunner {
  ImageGenerationTask? _activeTask;

  @override
  Future<ImageGenerationCapabilities> checkRuntime() {
    return ImageGenerationEngine.checkRuntime();
  }

  @override
  Future<GeneratedImageOutput> generate({
    required LocalImageModel model,
    required String prompt,
    required String negativePrompt,
    required int width,
    required int height,
    required int steps,
    required double guidanceScale,
    int? seed,
    required Directory outputDirectory,
    void Function(ImageStudioProgress progress)? onProgress,
  }) async {
    onProgress?.call(
      const ImageStudioProgress(
        status: 'Loading Stable Diffusion model…',
        fraction: 0.05,
      ),
    );
    final sdModel = ImageGenerationModel(
      ModelSource.path(model.filePath),
      components: [
        if (model.taesdPath != null)
          ImageModelComponent(
            ModelSource.path(model.taesdPath!),
            role: ImageModelRole.taesd,
          ),
      ],
    );
    final engine = await ImageGenerationEngine.load(sdModel);
    try {
      final task = await engine.generate(
        ImageGenerationRequest(
          prompt: prompt,
          negativePrompt: negativePrompt,
          width: width,
          height: height,
          steps: steps,
          guidanceScale: guidanceScale,
          seed: seed,
        ),
      );
      _activeTask = task;
      final sub = task.events.listen((event) {
        if (event is ImageGenerationProgressEvent) {
          final frac = event.steps > 0
              ? (event.step / event.steps).clamp(0.0, 1.0)
              : null;
          onProgress?.call(
            ImageStudioProgress(
              status: event.steps > 0
                  ? 'Sampling step ${event.step}/${event.steps}…'
                  : 'Decoding image…',
              fraction: frac,
            ),
          );
        }
      });
      try {
        final result = await task.result;
        final image = result.images.first;
        final pngBytes = image.toPng();
        if (!await outputDirectory.exists()) {
          await outputDirectory.create(recursive: true);
        }
        final outFile = File(
          p.join(
            outputDirectory.path,
            'gen_${DateTime.now().millisecondsSinceEpoch}.png',
          ),
        );
        await outFile.writeAsBytes(pngBytes, flush: true);
        return GeneratedImageOutput(
          filePath: outFile.path,
          width: image.width,
          height: image.height,
          seed: result.seed,
          elapsed: result.elapsed,
        );
      } finally {
        await sub.cancel();
        _activeTask = null;
      }
    } finally {
      await engine.dispose();
    }
  }

  @override
  void cancel() {
    _activeTask?.cancel();
  }
}

/// Platform channel bridge for Android ML Kit Subject Segmentation.
abstract class BackgroundRemovalPlatform {
  Future<Map<String, dynamic>> removeBackground({
    required String inputPath,
    required String outputPath,
  });
}

class MethodChannelBackgroundRemovalPlatform
    implements BackgroundRemovalPlatform {
  static const _channel = MethodChannel('pocketllm_lite/bg_remove');

  @override
  Future<Map<String, dynamic>> removeBackground({
    required String inputPath,
    required String outputPath,
  }) async {
    await requireMlKitConsent();
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'removeBackground',
      {'path': inputPath, 'outputPath': outputPath},
    );
    return raw ?? const {};
  }
}

/// Coordinates on-device image generation (`llamadart` stable-diffusion.cpp)
/// and on-device background removal (ML Kit Subject Segmentation).
///
/// Always unloads any resident chat LLM before loading a Stable Diffusion model
/// so memory stays within safe mobile bounds.
class ImageStudioService {
  final ImageGenerationRunner _runner;
  final BackgroundRemovalPlatform _bgPlatform;
  final Future<void> Function()? _unloadActiveLlm;
  final Future<Directory> Function() _documentsDirectory;
  final bool Function() _isBgRemovalSupported;

  ImageStudioService({
    ImageGenerationRunner? runner,
    BackgroundRemovalPlatform? bgPlatform,
    Future<void> Function()? unloadActiveLlm,
    Future<Directory> Function()? documentsDirectory,
    bool Function()? isBgRemovalSupported,
  })  : _runner = runner ?? LlamadartImageGenerationRunner(),
        _bgPlatform = bgPlatform ?? MethodChannelBackgroundRemovalPlatform(),
        _unloadActiveLlm = unloadActiveLlm,
        _documentsDirectory =
            documentsDirectory ?? getApplicationDocumentsDirectory,
        _isBgRemovalSupported =
            isBgRemovalSupported ?? (() => Platform.isAndroid);

  bool get isBackgroundRemovalSupported => _isBgRemovalSupported();

  Future<Directory> getImageModelsDirectory() async {
    final docs = await _documentsDirectory();
    final dir = Directory(p.join(docs.path, 'image_models'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> getGeneratedImagesDirectory() async {
    final docs = await _documentsDirectory();
    final dir = Directory(p.join(docs.path, 'generated_images'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Checks whether the opt-in `stable_diffusion` native runtime is bundled.
  Future<ImageGenerationCapabilities> checkImageGenRuntime() async {
    try {
      return await _runner.checkRuntime();
    } catch (error) {
      return ImageGenerationCapabilities(
        isSupported: false,
        unsupportedReason: error.toString(),
      );
    }
  }

  /// Discovers `.gguf` and `.safetensors` image models in `image_models/`.
  Future<List<LocalImageModel>> listImageModels() async {
    final dir = await getImageModelsDirectory();
    if (!await dir.exists()) return const [];
    final entities = dir.listSync(recursive: true).whereType<File>().toList();
    String? sharedTaesd;
    for (final file in entities) {
      final lower = p.basename(file.path).toLowerCase();
      if (lower.contains('taesd') &&
          (lower.endsWith('.safetensors') || lower.endsWith('.gguf'))) {
        sharedTaesd = file.path;
        break;
      }
    }
    final models = <LocalImageModel>[];
    for (final file in entities) {
      final lower = p.basename(file.path).toLowerCase();
      if (lower.contains('taesd') ||
          lower.contains('vae') ||
          lower.contains('clip_') ||
          lower.contains('t5xxl')) {
        continue;
      }
      if (!lower.endsWith('.gguf') && !lower.endsWith('.safetensors')) {
        continue;
      }
      final base = p.basenameWithoutExtension(file.path);
      models.add(
        LocalImageModel(
          id: base.toLowerCase(),
          name: base,
          filePath: file.path,
          sizeBytes: file.lengthSync(),
          taesdPath: sharedTaesd,
        ),
      );
    }
    models.sort((a, b) => a.name.compareTo(b.name));
    return models;
  }

  /// Imports a local SD `.gguf` or `.safetensors` file into `image_models/`.
  Future<LocalImageModel> importImageModel(String sourcePath) async {
    final src = File(sourcePath);
    if (!await src.exists()) {
      throw const ImageStudioError('Selected model file does not exist.');
    }
    final lower = p.basename(sourcePath).toLowerCase();
    if (!lower.endsWith('.gguf') && !lower.endsWith('.safetensors')) {
      throw const ImageStudioError(
        'Select a Stable Diffusion .gguf or .safetensors model file.',
      );
    }
    final dir = await getImageModelsDirectory();
    final destPath = p.join(dir.path, p.basename(sourcePath));
    final destFile = p.canonicalize(sourcePath) == p.canonicalize(destPath)
        ? src
        : await src.copy(destPath);
    final base = p.basenameWithoutExtension(destFile.path);
    return LocalImageModel(
      id: base.toLowerCase(),
      name: base,
      filePath: destFile.path,
      sizeBytes: await destFile.length(),
    );
  }

  /// Generates an image locally. Unloads any active chat LLM first to avoid OOM.
  Future<GeneratedImageOutput> generateImage({
    required LocalImageModel model,
    required String prompt,
    String negativePrompt = '',
    int width = 512,
    int height = 512,
    int steps = 4,
    double guidanceScale = 1.0,
    int? seed,
    void Function(ImageStudioProgress progress)? onProgress,
  }) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      throw const ImageStudioError('Enter an image prompt first.');
    }
    if (_unloadActiveLlm != null) {
      onProgress?.call(
        const ImageStudioProgress(
          status: 'Freeing RAM from active chat model…',
          fraction: 0.02,
        ),
      );
      await _unloadActiveLlm();
    }
    final outDir = await getGeneratedImagesDirectory();
    try {
      return await _runner.generate(
        model: model,
        prompt: trimmed,
        negativePrompt: negativePrompt.trim(),
        width: width,
        height: height,
        steps: steps,
        guidanceScale: guidanceScale,
        seed: seed,
        outputDirectory: outDir,
        onProgress: onProgress,
      );
    } on LlamaException catch (error) {
      throw ImageStudioError(error.message);
    }
  }

  void cancelGeneration() => _runner.cancel();

  /// Removes the background of [inputImagePath] on-device and saves a
  /// transparent-background PNG in `generated_images/`.
  Future<BackgroundRemovalResult> removeBackground(
      String inputImagePath) async {
    if (!_isBgRemovalSupported()) {
      throw const ImageStudioError(
        'On-device background removal is currently available on Android.',
      );
    }
    final src = File(inputImagePath);
    if (!await src.exists()) {
      throw const ImageStudioError('Selected image file could not be read.');
    }
    final outDir = await getGeneratedImagesDirectory();
    final outPath = p.join(
      outDir.path,
      'cutout_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    try {
      final res = await _bgPlatform.removeBackground(
        inputPath: src.path,
        outputPath: outPath,
      );
      final savedPath = (res['path'] as String?) ?? outPath;
      return BackgroundRemovalResult(
        filePath: savedPath,
        width: (res['width'] as num?)?.toInt() ?? 0,
        height: (res['height'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException catch (error) {
      throw ImageStudioError(
        error.message ?? 'Background removal failed on this image.',
      );
    }
  }
}

final imageStudioServiceProvider = Provider<ImageStudioService>((ref) {
  return ImageStudioService(
    unloadActiveLlm: () async {
      final factory = ref.read(inferenceServiceFactoryProvider);
      await factory.llamaCpp().unloadAll();
      await factory.cactusRuntime().unloadAll();
    },
  );
});
