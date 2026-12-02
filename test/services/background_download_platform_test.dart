import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/background_download_platform.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pocketllm_lite/downloads');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('asks for notifications before queueing a download', () async {
    final events = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      events.add(call.method);
      return null;
    });
    final platform = MethodChannelBackgroundDownloadPlatform(
      askForNotifications: () async => events.add('ask'),
    );

    await platform.enqueue(
      id: 'model',
      url: 'https://example.com/model.gguf',
      path: '/tmp/model.gguf.part',
      expectedSize: 10,
      title: 'Downloading model',
    );

    expect(events, ['ask', 'enqueue']);
  });

  test('a failed permission prompt still queues the download', () async {
    final events = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      events.add(call.method);
      return null;
    });

    // The default prompt has no permission plugin in tests and must not throw.
    await MethodChannelBackgroundDownloadPlatform().enqueue(
      id: 'model',
      url: 'https://example.com/model.gguf',
      path: '/tmp/model.gguf.part',
      expectedSize: 10,
      title: 'Downloading model',
    );

    expect(events, ['enqueue']);
  });
}
