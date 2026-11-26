import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/launcher_action_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pocketllm_lite/launcher');

  test('parses only the known actions', () {
    expect(parseLauncherAction('new_chat'), LauncherAction.newChat);
    expect(parseLauncherAction('model_store'), LauncherAction.modelStore);
    expect(parseLauncherAction('rm_rf'), isNull);
    expect(parseLauncherAction(null), isNull);
  });

  test('takes the launch action once and survives a missing channel', () async {
    final service = LauncherActionService();
    addTearDown(service.dispose);
    // No platform implementation registered: behaves as "no action".
    expect(await service.takeInitialAction(), isNull);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      return call.method == 'takeAction' ? 'new_chat' : null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    expect(await service.takeInitialAction(), LauncherAction.newChat);
  });

  test('forwards actions that arrive while the app is open', () async {
    final service = LauncherActionService();
    addTearDown(service.dispose);
    final received = <LauncherAction>[];
    final sub = service.actions.listen(received.add);
    addTearDown(sub.cancel);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'pocketllm_lite/launcher',
      const StandardMethodCodec()
          .encodeMethodCall(const MethodCall('onAction', 'model_store')),
      (_) {},
    );
    await Future<void>.delayed(Duration.zero);
    expect(received, [LauncherAction.modelStore]);
  });
}
