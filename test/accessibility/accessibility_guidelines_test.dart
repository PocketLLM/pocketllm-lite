import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';
import 'package:pocketllm_lite/features/chat/domain/models/message_citation.dart';
import 'package:pocketllm_lite/features/chat/presentation/dialogs/tool_confirmation_dialog.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/citation_chips.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/model_picker_chip.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

/// Runs Flutter's built-in accessibility checks (tap target size, labelled
/// tap targets, text contrast) on shared components and key widgets, in both
/// light and dark themes and at a large text size. The same checks protect
/// every new screen that is added to `_surfaces`.
const _seed = Color(0xFF6750A4);

ThemeData _theme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: brightness,
      ),
    );

class _Surface {
  const _Surface(this.name, this.build);
  final String name;
  final Widget Function() build;
}

final _surfaces = <_Surface>[
  _Surface(
    'status banner and chips',
    () => const Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          AppBanner(
            kind: AppBannerKind.warning,
            icon: AppIcons.thermometer,
            message: 'Your phone is warm, replies may slow down.',
            liveRegion: true,
          ),
          SizedBox(height: 12),
          AppBanner(
            kind: AppBannerKind.error,
            icon: AppIcons.thermometer,
            message: 'Something went wrong.',
          ),
        ],
      ),
    ),
  ),
  _Surface(
    'empty state',
    () => const M3EmptyState(
      icon: Icons.chat_bubble_outline,
      title: 'No chats yet',
      description: 'Start a conversation to see it here.',
    ),
  ),
  _Surface(
    'citation chips',
    () => Builder(
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: CitationChips(
          citations: const [
            MessageCitation(
              filename: 'report.pdf',
              excerpt: 'Revenue grew.',
              page: 3,
            ),
            MessageCitation(filename: 'notes.md', excerpt: 'x', section: 2),
          ],
          textColor: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
  ),
  _Surface(
    'settings group, promo card and pill buttons',
    () => Builder(
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            AppPromoCard(
              margin: EdgeInsets.zero,
              title: 'Get a model',
              message: 'Download a checked model and chat offline.',
              actionLabel: 'Browse',
              onAction: () {},
            ),
            const SizedBox(height: 12),
            AppGroup(
              margin: EdgeInsets.zero,
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              children: [
                AppNavTile(
                  title: 'Appearance',
                  subtitle: 'Light or dark and colours',
                  icon: AppIcons.paletteOutlined,
                  onTap: () {},
                ),
                AppNavTile(
                  title: 'Privacy',
                  icon: AppIcons.shieldRounded,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppPillButton(label: 'Get started', onPressed: () {}),
            const SizedBox(height: 12),
            AppPillButton.light(label: 'Maybe later', onPressed: () {}),
          ],
        ),
      ),
    ),
  ),
  _Surface(
    'model picker',
    () => Padding(
      padding: const EdgeInsets.all(16),
      child: ModelPickerChip(
        models: [
          UnifiedModel(
            id: 'a',
            name: 'SmolLM2 360M',
            isLocal: true,
            size: 0,
            backend: 'llamacpp',
          ),
        ],
        selectedId: 'a',
        activeLoadedId: null,
        onSelected: (_) {},
        onGetModels: () {},
      ),
    ),
  ),
];

Future<void> _pump(
  WidgetTester tester,
  Widget child,
  Brightness brightness,
  double textScale,
) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: _theme(brightness),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 640),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  for (final brightness in Brightness.values) {
    for (final scale in const [1.0, 1.5]) {
      for (final surface in _surfaces) {
        testWidgets(
          '${surface.name} (${brightness.name}, text ${scale}x) meets the guidelines',
          (tester) async {
            final handle = tester.ensureSemantics();
            await _pump(tester, surface.build(), brightness, scale);
            await expectLater(
                tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(
                tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          },
        );
      }
    }
  }

  testWidgets('tool confirmation dialog meets the guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tool = ToolDefinition(
      name: 'web_search',
      description: 'Search the web',
      parameters: const {'type': 'object', 'properties': {}},
      handler: (_) async => '',
      requiresNetwork: true,
      requiresConfirmation: true,
      riskLevel: ToolRiskLevel.medium,
      networkHost: 'api.tavily.com',
      dataSent: 'The search query is sent to api.tavily.com.',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: _theme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => ToolConfirmationDialog.show(
                  context,
                  tool: tool,
                  call: const ParsedToolCall(
                    id: 'c',
                    name: 'web_search',
                    arguments: {'query': 'q'},
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
