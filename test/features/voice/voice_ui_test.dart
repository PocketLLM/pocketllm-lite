import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/model_browser/presentation/widgets/company_logo_badge.dart';
import 'package:pocketllm_lite/features/profile/presentation/providers/profile_provider.dart';
import 'package:pocketllm_lite/features/voice/voice_recordings_screen.dart';

void main() {
  group('VoiceRecordingsScreen', () {
    testWidgets('renders All Recordings, Coming Soon badge, and CTA',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: VoiceRecordingsScreen(),
        ),
      );
      expect(find.text('All Recordings'), findsOneWidget);
      expect(find.text('Coming Soon'), findsOneWidget);
      expect(find.text('Start Recording'), findsOneWidget);

      await tester.tap(find.text('Start Recording'));
      await tester.pumpAndSettle();
      expect(find.text('On-device Voice Cloning'), findsOneWidget);
    });
  });

  group('CompanyLogoBadge', () {
    testWidgets('renders official brand marks in light and dark modes',
        (tester) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness, useMaterial3: true),
            home: const Scaffold(
              body: Wrap(
                children: [
                  CompanyLogoBadge(modelName: 'Qwen3 0.6B'),
                  CompanyLogoBadge(modelName: 'Gemma 3 1B'),
                  CompanyLogoBadge(modelName: 'Llama 3.2 1B'),
                  CompanyLogoBadge(modelName: 'Phi-4 mini'),
                  CompanyLogoBadge(modelName: 'SmolLM2 360M'),
                  CompanyLogoBadge(modelName: 'Whisper Tiny'),
                  CompanyLogoBadge(modelName: 'DeepSeek R1'),
                  CompanyLogoBadge(modelName: 'Mistral 7B'),
                ],
              ),
            ),
          ),
        );
        expect(find.byType(CompanyLogoBadge), findsNWidgets(8));
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('ProfileState', () {
    test('copyWith preserves and updates avatarSvg', () {
      const initial = ProfileState(
        name: 'A',
        bio: 'B',
        avatarColor: 0xFF6750A4,
        avatarSvg: '<svg>1</svg>',
      );
      final updated = initial.copyWith(avatarSvg: '<svg>2</svg>');
      expect(updated.avatarSvg, '<svg>2</svg>');
      expect(updated.name, 'A');
    });
  });
}
