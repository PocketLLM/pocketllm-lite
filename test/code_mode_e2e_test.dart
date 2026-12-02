import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pocketllm_lite/core/widgets/context_window_packer.dart';
import 'package:pocketllm_lite/features/chat/domain/models/tool_call_record.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/tool_calls_timeline.dart';
import 'package:pocketllm_lite/features/code/domain/code_models.dart';
import 'package:pocketllm_lite/features/code/presentation/screens/code_docs_screen.dart';
import 'package:pocketllm_lite/features/code/presentation/widgets/device_setup_sheet.dart';
import 'package:pocketllm_lite/features/code/presentation/widgets/pairing_confirm_dialog.dart';
import 'package:pocketllm_lite/features/code/presentation/widgets/permission_mode_sheet.dart';
import 'package:pocketllm_lite/features/code/services/ansi_terminal_buffer.dart';
import 'package:pocketllm_lite/features/code/services/bridge_client.dart';
import 'package:pocketllm_lite/features/code/services/bridge_pairing_service.dart';
import 'package:pocketllm_lite/features/code/services/code_bridge_tools.dart';
import 'package:pocketllm_lite/features/code/services/command_safety_guard.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';
import 'package:pocketllm_lite/services/tool_permission_store.dart';

/// Deterministic multi-round LLM stub that exercises Blorple's real
/// GenerationPipeline + ToolCallingService + live Go bridge loop and asserts
/// that real shell/file outputs from the bridge are delivered back to the model.
class _FakeCodingModelService implements InferenceService {
  int round = 0;
  final List<List<ChatRequestMessage>> observedHistory = [];

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    observedHistory.add(List.of(request.messages));
    round++;

    if (round == 1) {
      yield const ChatToken(
        text:
            '{"tool":"workspace_write","arguments":{"path":"greeting.txt","content":"BLORPLE_REAL_BRIDGE_OUTPUT_42\\n"}}',
      );
      return;
    }

    if (round == 2) {
      yield const ChatToken(
        text:
            '{"tool":"shell_exec","arguments":{"command":"cat greeting.txt","title":"Read greeting file"}}',
      );
      return;
    }

    if (round == 3) {
      yield const ChatToken(
        text: '{"tool":"surface_artifact","arguments":{"path":"greeting.txt"}}',
      );
      return;
    }

    // Round 4: verify the real stdout from the bridge arrived in our message history!
    final allText = request.messages.map((m) => m.content).join('\n');
    final sawBridgeStdout = allText.contains('BLORPLE_REAL_BRIDGE_OUTPUT_42');
    yield ChatToken(
      text: sawBridgeStdout
          ? 'VERIFIED_FROM_TERMINAL: BLORPLE_REAL_BRIDGE_OUTPUT_42'
          : 'MISSING_BRIDGE_OUTPUT',
    );
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [];

  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics(
        promptTokens: 10,
        completionTokens: 10,
        totalTime: Duration(milliseconds: 20),
        tokensPerSecond: 50,
      );

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}

  @override
  Future<void> unloadModel(String modelId) async {}

  @override
  Future<List<LLMModel>> listModels() async => const [];
}

Future<int> _findFreePort() async {
  final srv = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = srv.port;
  await srv.close();
  return port;
}

void main() {
  group('CommandSafetyGuard & 5 permission modes', () {
    const guard = CommandSafetyGuard();

    test('enforces Manual, Accept edits, Plan, Build, and Bypass all rules',
        () {
      // Manual: asks for writes & shell
      expect(
        guard
            .evaluateTool(
              toolName: 'workspace_write',
              arguments: const {'path': 'a.py', 'content': 'x'},
              mode: CodePermissionMode.manual,
            )
            .decision,
        PermissionDecision.requireApproval,
      );
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'python3 a.py'},
              mode: CodePermissionMode.manual,
            )
            .decision,
        PermissionDecision.requireApproval,
      );

      // Accept edits: auto-allows file write, still asks for shell
      expect(
        guard
            .evaluateTool(
              toolName: 'workspace_write',
              arguments: const {'path': 'a.py', 'content': 'x'},
              mode: CodePermissionMode.acceptEdits,
            )
            .decision,
        PermissionDecision.autoAllow,
      );
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'python3 a.py'},
              mode: CodePermissionMode.acceptEdits,
            )
            .decision,
        PermissionDecision.requireApproval,
      );

      // Plan: blocks writes & mutating shell, allows read-only ls/read
      expect(
        guard
            .evaluateTool(
              toolName: 'workspace_write',
              arguments: const {'path': 'a.py', 'content': 'x'},
              mode: CodePermissionMode.plan,
            )
            .decision,
        PermissionDecision.blockInPlanMode,
      );
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'ls -la'},
              mode: CodePermissionMode.plan,
            )
            .decision,
        PermissionDecision.autoAllow,
      );
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'touch mutate.txt'},
              mode: CodePermissionMode.plan,
            )
            .decision,
        PermissionDecision.blockInPlanMode,
      );

      // Build: auto-runs workspace build commands
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'pytest -q'},
              mode: CodePermissionMode.build,
            )
            .decision,
        PermissionDecision.autoAllow,
      );

      // Bypass all: auto-runs normal commands, STILL holds catastrophic wipes & sensitive Termux APIs!
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'rm -rf /'},
              mode: CodePermissionMode.bypassAll,
            )
            .decision,
        PermissionDecision.requireApproval,
      );
      expect(
        guard
            .evaluateTool(
              toolName: 'shell_exec',
              arguments: const {'command': 'termux-sms-list'},
              mode: CodePermissionMode.bypassAll,
            )
            .decision,
        PermissionDecision.requireApproval,
      );
    });
  });

  group('Pairing URI & ANSI VT100 terminal buffer', () {
    testWidgets('pairing waits until the splash screen is gone',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/splash',
        routes: [
          GoRoute(path: '/splash', builder: (_, __) => const SizedBox()),
          GoRoute(path: '/chat', builder: (_, __) => const SizedBox()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      var ready = false;
      unawaited(waitForStartup(router).then((_) => ready = true));
      await tester.pumpAndSettle();
      expect(ready, isFalse);

      router.go('/chat');
      await tester.pumpAndSettle();
      expect(ready, isTrue);
    });

    testWidgets('Back from Code mode opened by pairing returns to the chat',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/chat',
        routes: [
          GoRoute(path: '/chat', builder: (_, __) => const Text('chat page')),
          GoRoute(path: '/code', builder: (_, __) => const Text('code page')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      openCodeHome(router);
      await tester.pumpAndSettle();
      expect(find.text('code page'), findsOneWidget);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('chat page'), findsOneWidget);
    });

    test('Android keeps pairing links away from the router', () {
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(
        manifest,
        matches(
            RegExp(r'flutter_deeplinking_enabled"\s+android:value="false"')),
      );
    });

    test('parses valid blorple://pair deep links and normalizes localhost', () {
      final parsed = BridgePairingPayload.tryParseUri(
        'blorple://pair?host=localhost&port=8765&token=blrp_abc123def456789&backend=termux&name=Pixel%2010',
      );
      expect(parsed, isNotNull);
      expect(parsed!.host, '127.0.0.1');
      expect(parsed.port, 8765);
      expect(parsed.token, 'blrp_abc123def456789');
      expect(parsed.backend, ShellBackendType.termux);
      expect(parsed.name, 'Pixel 10');

      expect(
        BridgePairingPayload.tryParseUri('https://evil.example/pair?token=x'),
        isNull,
      );
      // Links may only point at a bridge on this phone.
      for (final host in [
        'evil.example',
        '192.168.1.5',
        '10.0.2.2',
        '0.0.0.0'
      ]) {
        expect(
          BridgePairingPayload.tryParseUri(
            'blorple://pair?host=$host&port=8765&token=blrp_abc123def456789',
          ),
          isNull,
          reason: host,
        );
      }
      // Missing, short or non URL-safe tokens are refused.
      for (final token in ['', 'short', 'blrp_abc123def45%3Cscript%3E']) {
        expect(
          BridgePairingPayload.tryParseUri(
              'blorple://pair?port=8765&token=$token'),
          isNull,
          reason: token,
        );
      }
    });

    test('renders ANSI colors, clear screen, and CR overwrite cleanly', () {
      final buf = AnsiTerminalBuffer();
      buf.write('\x1b[32mhello\x1b[0m world\r\nsecond');
      expect(buf.plainLines, ['hello world', 'second']);
      final spans = buf.buildLineSpans(const TextStyle(color: Colors.white));
      expect(spans.length, 2);

      buf.write('\x1b[2Jclean');
      expect(buf.plainLines, ['clean']);
    });
  });

  group('Live Go bridge end-to-end + Model Tool Loop', () {
    late Process bridgeProc;
    late Directory tempWorkspace;
    late int port;
    late String token;
    late BridgeDevice device;
    late LocalBridgeClient client;
    HttpOverrides? previousHttpOverrides;

    setUpAll(() async {
      // Allow real 127.0.0.1 loopback sockets during this live bridge E2E group.
      previousHttpOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      final exePath = Platform.isWindows
          ? 'tmp/blorple-bridge-windows-amd64.exe'
          : (File('webapp/public/bridge/blorple-bridge-linux-amd64')
                  .existsSync()
              ? 'webapp/public/bridge/blorple-bridge-linux-amd64'
              : 'tmp/blorple-bridge-linux-amd64');
      if (!File(exePath).existsSync()) {
        fail('Compiled bridge binary missing at $exePath');
      }
      tempWorkspace = await Directory.systemTemp.createTemp('blorple_e2e_');
      port = await _findFreePort();
      token = 'blrp_e2e_live_test_token_0123456789abcdef';

      bridgeProc = await Process.start(File(exePath).absolute.path, [
        '--port',
        '$port',
        '--token',
        token,
        '--workspace',
        tempWorkspace.path,
        '--backend',
        'termux',
      ]);

      client = LocalBridgeClient();
      device = BridgeDevice(
        id: 'dev_e2e',
        name: 'Termux · E2E',
        backend: ShellBackendType.termux,
        host: '127.0.0.1',
        port: port,
      );

      // Wait for loopback bridge to become healthy
      var healthy = false;
      for (var i = 0; i < 30; i++) {
        try {
          final h = await client.checkHealth(
            host: '127.0.0.1',
            port: port,
            token: token,
          );
          if (h.ok) {
            healthy = true;
            break;
          }
        } catch (_) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
      expect(healthy, isTrue, reason: 'Live Go bridge failed health check');
    });

    tearDownAll(() async {
      client.close();
      bridgeProc.kill();
      await bridgeProc.exitCode.timeout(
        const Duration(seconds: 3),
        onTimeout: () => -1,
      );
      if (tempWorkspace.existsSync()) {
        await tempWorkspace.delete(recursive: true);
      }
      HttpOverrides.global = previousHttpOverrides;
    });

    test(
        'enforces Bearer auth, isolated multi-sessions, WebSocket I/O, files, and background jobs',
        () async {
      // 1. Wrong token rejected
      await expectLater(
        () => client.checkHealth(host: '127.0.0.1', port: port, token: 'wrong'),
        throwsA(isA<BridgeException>()),
      );

      // 2. Create independent Agent & User terminals
      final agentShell = await client.createSession(
        device: device,
        token: token,
        label: 'Agent Shell',
        ownerType: 'agent',
        ownerId: 'code_1',
      );
      final userShell = await client.createSession(
        device: device,
        token: token,
        label: 'User Shell #1',
        ownerType: 'user',
      );
      expect(agentShell.id, isNot(equals(userShell.id)));
      expect(agentShell.cwd, isNot(equals(userShell.cwd)));

      // 3. Connect interactive WebSocket to User Shell and verify round-trip output
      final ws = await client.connectTerminalWebSocket(
        device: device,
        token: token,
        sessionId: userShell.id,
      );
      final outputCompleter = Completer<String>();
      final acc = StringBuffer();
      final sub = ws.listen((msg) {
        acc.write(msg.toString());
        if (acc.toString().contains('WS_LIVE_OK_99') &&
            !outputCompleter.isCompleted) {
          outputCompleter.complete(acc.toString());
        }
      });
      ws.add(jsonEncode({'type': 'input', 'data': 'echo WS_LIVE_OK_99\n'}));
      final wsOut = await outputCompleter.future.timeout(
        const Duration(seconds: 5),
      );
      expect(wsOut, contains('WS_LIVE_OK_99'));
      await sub.cancel();
      await ws.close();

      // 4. Path traversal blocked
      await expectLater(
        () => client.writeFile(
          device: device,
          token: token,
          sessionId: agentShell.id,
          path: '../../escape.txt',
          content: 'blocked',
        ),
        throwsA(
          isA<BridgeException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      // 5. Detached background job lifecycle (start -> list -> logs -> stop)
      final bg = await client.execCommand(
        device: device,
        token: token,
        sessionId: agentShell.id,
        title: 'Background sleep',
        command: 'echo BG_STARTED && sleep 15',
        background: true,
      );
      expect(bg.status, 'running');
      final jobs = await client.listJobs(device: device, token: token);
      expect(jobs.any((j) => j.id == bg.jobId && j.isRunning), isTrue);
      final stopped = await client.stopJob(
        device: device,
        token: token,
        jobId: bg.jobId,
      );
      expect(stopped.status, 'stopped');

      await client.deleteSession(
        device: device,
        token: token,
        sessionId: userShell.id,
      );
      await client.deleteSession(
        device: device,
        token: token,
        sessionId: agentShell.id,
      );
    });

    test(
        'LLM agent loop communicates end-to-end with live bridge and sees real terminal output',
        () async {
      final surfacedArtifacts = <BridgeArtifact>[];
      final execCtx = CodeBridgeExecutionContext(
        device: device,
        token: token,
        codeSessionId: 'e2e_chat',
        terminalSessionId: 'agent_e2e_chat',
        permissionMode: CodePermissionMode.build,
        onArtifact: surfacedArtifacts.add,
      );

      final toolService = ToolCallingService();
      registerCodeBridgeTools(
        service: toolService,
        client: client,
        contextProvider: () => execCtx,
      );

      final fakeModel = _FakeCodingModelService();
      final pipeline = GenerationPipeline(
        resolveInference: (_) async => fakeModel,
        toolService: toolService,
      );

      final runtimeCtx = buildCodeRuntimeContext(
        device: device,
        terminalSessionId: execCtx.terminalSessionId,
        permissionMode: execCtx.permissionMode,
      );
      expect(runtimeCtx, contains('Termux'));
      expect(runtimeCtx, contains('NEVER use sudo'));

      final result = await pipeline.complete(
        ChatRequest(
          modelId: 'fake-coder',
          messages: const [
            ChatRequestMessage(
              role: 'user',
              content: 'Create greeting.txt, cat it, and attach it.',
            ),
          ],
          systemPrompt: 'You are Blorple Code.',
        ),
        options: GenerationOptions(
          enableMemory: false,
          enableTools: true,
          allowedTools: codeBridgeToolNames,
          maxToolRounds: 6,
          runtimeContext: runtimeCtx,
          toolPolicyResolver: (_) => ToolExecutionPolicy.autoRun,
        ),
      );

      expect(result.text,
          contains('VERIFIED_FROM_TERMINAL: BLORPLE_REAL_BRIDGE_OUTPUT_42'));
      expect(result.toolResults.length, 3);
      expect(result.toolResults.every((r) => r.success), isTrue);
      expect(surfacedArtifacts.length, 1);
      expect(surfacedArtifacts.first.name, 'greeting.txt');
      expect(
        utf8.decode(surfacedArtifacts.first.bytes),
        contains('BLORPLE_REAL_BRIDGE_OUTPUT_42'),
      );
    });
  });

  testWidgets(
      'Permission Mode sheet shows 5 modes and red Bypass all warning popup',
      (tester) async {
    CodePermissionMode? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () async {
                  picked = await showPermissionModeSheet(
                    context,
                    currentMode: CodePermissionMode.manual,
                  );
                },
                child: const Text('Open modes'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open modes'));
    await tester.pumpAndSettle();

    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Accept edits'), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Build'), findsOneWidget);
    expect(find.text('Bypass all'), findsOneWidget);

    // Tapping Bypass all must open the red warning popup first!
    await tester.tap(find.text('Bypass all'));
    await tester.pumpAndSettle();

    expect(find.text('Enable Bypass all?'), findsOneWidget);
    expect(find.textContaining('dangerously skips all permission prompts'),
        findsOneWidget);

    // Confirming enables Bypass all
    await tester.tap(find.widgetWithText(FilledButton, 'Bypass all'));
    await tester.pumpAndSettle();

    expect(picked, CodePermissionMode.bypassAll);
  });

  testWidgets('CodeDocsScreen renders guide sections and setup command',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: CodeDocsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Code Mode Guide'), findsOneWidget);
    expect(find.text('What is Blorple Code?'), findsOneWidget);
    expect(find.text('Connect Termux (Android)'), findsOneWidget);
    expect(find.text(blorpleSetupCommand), findsOneWidget);
  });

  testWidgets(
      'Connect shell sheet exposes info docs button and one-line command',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Center(
                child: FilledButton(
                  onPressed: () => showConnectDeviceSheet(context, ref),
                  child: const Text('Connect'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();

    expect(find.text('Connect shell'), findsOneWidget);
    expect(find.byIcon(LucideIcons.info), findsOneWidget);
    expect(find.text(blorpleSetupCommand), findsOneWidget);
  });

  testWidgets(
      'ContextWindowPacker shows cutoff overflow and switches window presets',
      (tester) async {
    int? chosenWindow;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ContextWindowPacker(
              selectedWindow: 4096,
              onWindowChanged: (w) => chosenWindow = w,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Demo items total 5,250 tokens -> overflows 4K window with CUT OFF badge.
    expect(find.text('Context Window Packer'), findsOneWidget);
    expect(find.text('CUT OFF'), findsOneWidget);

    // Switching to 8K fits all 5,250 tokens and fires onWindowChanged(8192).
    await tester.tap(find.text('8K'));
    await tester.pumpAndSettle();
    expect(chosenWindow, 8192);
    expect(find.text('CUT OFF'), findsNothing);
    expect(find.textContaining('Everything fits'), findsOneWidget);
  });

  test('a shell card does not add a verb to a title that has one', () {
    String summary(Map<String, dynamic> args, ToolCallStatus status) =>
        ToolCallRecord.buildHumanSummary('shell_exec', args, status: status);
    const titled = {'command': 'bash a.sh', 'title': 'Run a.sh script'};
    expect(summary(titled, ToolCallStatus.awaitingConfirmation),
        'Run a.sh script?');
    expect(summary(titled, ToolCallStatus.success), 'Run a.sh script');
    expect(summary({'command': 'ls'}, ToolCallStatus.awaitingConfirmation),
        'Run ls?');
    expect(summary({'command': 'ls'}, ToolCallStatus.success), 'Ran ls');
  });

  testWidgets(
      'ToolCallsTimeline thinking step expands without RenderFlex overflow',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ToolCallsTimeline(
                thinking: List.filled(18,
                        'Checking Termux packages and deciding whether to install python cleanly.')
                    .join('\n\n'),
                records: const [
                  ToolCallRecord(
                    id: 'c1',
                    toolName: 'shell_exec',
                    humanSummary: 'Ran pkg install -y python',
                    status: ToolCallStatus.success,
                    arguments: {'command': 'pkg install -y python'},
                  ),
                ],
                live: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Expand outer timeline, then expand thinking step -> zero overflow exception!
    await tester.tap(find.textContaining('Used 1 tool'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Thought process'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
