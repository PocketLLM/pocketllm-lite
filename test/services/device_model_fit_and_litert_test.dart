import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/widgets/model_fit_dialog.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';
import 'package:pocketllm_lite/services/device_model_fit_service.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/huggingface_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';

void main() {
  group('LiteRT-LM variant compatibility & HF filtering', () {
    test('detects browser WebGPU, Intel desktop, and uncompiled NPU bundles',
        () {
      expect(
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(
          '/models/gemma-4-E2B-it-web.litertlm',
        ),
        contains('WebGPU'),
      );
      expect(
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(
          'gemma-4-E2B-it_intel_LNL.litertlm',
        ),
        contains('Intel'),
      );
      expect(
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(
          'gemma-4-E2B-it_NPU_Uncompiled.litertlm',
        ),
        contains('uncompiled'),
      );
      expect(
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(
          'gemma-4-E2B-it.litertlm',
        ),
        isNull,
      );
    });

    test('HuggingFaceService filters non-mobile bundles and matches device SoC',
        () {
      expect(
        HuggingFaceService.isIncompatibleMobileLiteRtFile(
          'gemma-4-E2B-it-web.litertlm',
        ),
        isTrue,
      );
      expect(
        HuggingFaceService.isIncompatibleMobileLiteRtFile(
          'gemma-4-E2B-it.litertlm',
        ),
        isFalse,
      );
      expect(
        HuggingFaceService.isSocSpecificLiteRtFile(
          'gemma-4-E2B-it_Google_Tensor_G5.litertlm',
        ),
        isTrue,
      );
      expect(
        HuggingFaceService.matchesDeviceSoc(
          'gemma-4-E2B-it_Google_Tensor_G5.litertlm',
          'Tensor G5',
        ),
        isTrue,
      );
      expect(
        HuggingFaceService.matchesDeviceSoc(
          'gemma-4-E2B-it_Google_Tensor_G6.litertlm',
          'Tensor G5',
        ),
        isFalse,
      );
    });
  });

  group('DeviceModelFitService dynamic RAM & processor evaluation', () {
    const service = DeviceModelFitService();

    const budgetPhone = DeviceHardwareProfile(
      totalRamGB: 3.5,
      availableRamGB: 1.8,
      cpuArchitecture: 'arm64-v8a',
      cpuCores: 4,
      hasGpuAcceleration: null,
      availableStorageGB: 16,
      thermalState: 'none',
      socModel: 'Helio G85',
    );

    const flagshipPhone = DeviceHardwareProfile(
      totalRamGB: 12.0,
      availableRamGB: 7.2,
      cpuArchitecture: 'arm64-v8a',
      cpuCores: 8,
      hasGpuAcceleration: true,
      availableStorageGB: 128,
      thermalState: 'none',
      socModel: 'Tensor G5',
    );

    test('blocks oversized models and suggests lighter models for budget phone',
        () {
      final result = service.evaluate(
        profile: budgetPhone,
        modelName: 'Llama 3 8B Q4_K_M',
        modelBytes: (4.8 * 1024 * 1024 * 1024).round(),
      );

      expect(result.decision, ModelFitDecision.block);
      expect(result.isBlocked, isTrue);
      expect(result.deviceSummary, contains('Helio G85'));
      expect(result.suggestions, isNotEmpty);
      // Every suggested model on a 3.5 GB phone must be under 1.2 GB.
      for (final s in result.suggestions) {
        expect(s.sizeBytes, lessThan((1.2 * 1024 * 1024 * 1024).round()));
      }
    });

    test('dynamically suggests larger capable models on 12 GB flagship', () {
      final budgetPicks = service.suggestModelsForDevice(profile: budgetPhone);
      final flagshipPicks =
          service.suggestModelsForDevice(profile: flagshipPhone);

      expect(budgetPicks, isNotEmpty);
      expect(flagshipPicks, isNotEmpty);
      // Dynamic: flagship top pick should be larger than budget phone's top pick.
      expect(flagshipPicks.first.sizeBytes,
          greaterThan(budgetPicks.first.sizeBytes));
    });

    test('prioritizes safe already-installed models for one-tap switching', () {
      const installed = [
        LLMModel(
          id: 'qwen3-1.7b-q4_k_m',
          name: 'Qwen3 1.7B',
          backend: InferenceBackend.local,
          sizeBytes: 1107409472,
          isDownloaded: true,
        ),
      ];
      final result = service.evaluate(
        profile: flagshipPhone,
        modelName: 'Huge 30B Model',
        modelBytes: (18 * 1024 * 1024 * 1024).round(),
        installedModels: installed,
      );

      expect(result.isBlocked, isTrue);
      expect(result.suggestions.first.isInstalled, isTrue);
      expect(result.suggestions.first.id, 'qwen3-1.7b-q4_k_m');
    });

    test('blocks browser -web.litertlm bundle even on flagship RAM', () {
      final result = service.evaluate(
        profile: flagshipPhone,
        modelName: 'gemma-4-E2B-it-web',
        filePath: '/data/models/gemma-4-E2B-it-web.litertlm',
        modelBytes: (2.1 * 1024 * 1024 * 1024).round(),
      );

      expect(result.decision, ModelFitDecision.block);
      expect(result.headline, contains('Incompatible'));
      expect(result.explanation, contains('WebGPU'));
    });

    test('never falsely blocks 360M/500M/1.7B models when availMem is low', () {
      const lowAvailFlagship = DeviceHardwareProfile(
        totalRamGB: 12.0,
        availableRamGB: 1.2, // Android page cache / loaded model footprint
        cpuArchitecture: 'arm64-v8a',
        cpuCores: 8,
        hasGpuAcceleration: true,
        availableStorageGB: 80,
        thermalState: 'none',
        socModel: 'Tensor G5',
      );

      final small360 = service.evaluate(
        profile: lowAvailFlagship,
        modelName: 'SmolLM2 360M Instruct',
        modelBytes: 270590560,
      );
      final vlm500 = service.evaluate(
        profile: lowAvailFlagship,
        modelName: 'SmolVLM 500M',
        modelBytes: 436806912,
        projectorBytes: 108783360,
      );
      final qwen17b = service.evaluate(
        profile: lowAvailFlagship,
        modelName: 'Qwen3 1.7B',
        modelBytes: 1107409472,
      );
      final loadedAgain = service.evaluate(
        profile: lowAvailFlagship,
        modelName: 'Qwen3 1.7B',
        modelBytes: 1107409472,
        isAlreadyLoaded: true,
      );

      expect(small360.decision, ModelFitDecision.safe);
      expect(vlm500.decision, ModelFitDecision.safe);
      expect(qwen17b.decision, ModelFitDecision.safe);
      expect(loadedAgain.decision, ModelFitDecision.safe);
    });
  });

  group('Liquid Glass dialog widgets', () {
    testWidgets('showGlassConfirmDialog renders GlassDialog and returns bool',
        (tester) async {
      bool? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmed = await showGlassConfirmDialog(
                    context: context,
                    title: 'Delete Model?',
                    message: 'Removes this file.',
                    confirmLabel: 'Delete',
                    destructive: true,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(GlassDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Delete Model?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
    });

    testWidgets('showModelFitDialog displays hardware summary & suggestions',
        (tester) async {
      ModelFitDialogAction? picked;
      const assessment = ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: 'Huge 14B',
        headline: 'Model Too Large for This Device',
        explanation: 'Needs ~10 GB RAM; device has 4 GB free.',
        deviceSummary: '6.0 GB RAM · 3.1 GB free · Snapdragon · 8-core',
        suggestions: [
          DynamicModelSuggestion(
            id: 'qwen3-1.7b-q4_k_m',
            name: 'Qwen3 1.7B',
            sizeBytes: 1107409472,
            formatLabel: 'Installed',
            fitNote: 'Ready on device',
            isInstalled: true,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  picked = await showModelFitDialog(
                    context: context,
                    assessment: assessment,
                  );
                },
                child: const Text('Check'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();

      expect(find.byType(GlassDialog), findsOneWidget);
      expect(find.text('Model Too Large for This Device'), findsOneWidget);
      expect(find.text('Qwen3 1.7B'), findsOneWidget);

      await tester.tap(find.text('Qwen3 1.7B'));
      await tester.pumpAndSettle();

      expect(picked, isA<ModelFitPickSuggestion>());
      expect((picked! as ModelFitPickSuggestion).suggestion.id,
          'qwen3-1.7b-q4_k_m');
    });
  });
}
