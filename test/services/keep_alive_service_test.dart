import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/keep_alive_service.dart';

class _FakeGateway implements KeepAliveGateway {
  final List<String> calls = [];
  bool failStart = false;
  final List<KeepAliveKind> kinds = [];

  @override
  Future<void> start(String title, String text, int progress,
      {KeepAliveKind kind = KeepAliveKind.download}) async {
    if (failStart) throw PlatformException(code: 'refused');
    calls.add('start:$title|$text|$progress');
    kinds.add(kind);
  }

  @override
  Future<void> stop() async => calls.add('stop');
}

void main() {
  late _FakeGateway gateway;
  late DateTime now;
  late ProcessKeepAlive keepAlive;

  setUp(() {
    gateway = _FakeGateway();
    now = DateTime(2026, 11, 26, 12);
    keepAlive = ProcessKeepAlive(gateway: gateway, clock: () => now);
  });

  test('starts on acquire and stops when the last lease is released', () async {
    final a = await keepAlive.acquire('Download A', 'Starting');
    final b = await keepAlive.acquire('Download B', 'Starting');
    expect(keepAlive.activeLeases, 2);
    await a.release();
    expect(gateway.calls.where((c) => c == 'stop'), isEmpty,
        reason: 'one task is still running');
    await b.release();
    expect(gateway.calls.last, 'stop');
    expect(keepAlive.activeLeases, 0);
  });

  test('release is idempotent', () async {
    final lease = await keepAlive.acquire('T', 'x');
    await lease.release();
    await lease.release();
    expect(gateway.calls.where((c) => c == 'stop'), hasLength(1));
  });

  test('progress updates are throttled and deduplicated', () async {
    final lease = await keepAlive.acquire('T', 'x');
    gateway.calls.clear();
    now = now.add(const Duration(seconds: 2));

    lease.update('10%', progress: 10);
    now = now.add(const Duration(milliseconds: 200));
    lease.update('11%', progress: 11);
    await Future<void>.delayed(Duration.zero);
    expect(gateway.calls, ['start:T|10%|10'],
        reason: 'the second update came too soon');

    now = now.add(const Duration(seconds: 2));
    lease.update('12%', progress: 12);
    lease.update('12%', progress: 12);
    await Future<void>.delayed(Duration.zero);
    expect(gateway.calls.last, 'start:T|12%|12');
    expect(gateway.calls, hasLength(2),
        reason: 'an identical update is skipped');
  });

  test('a refused service never fails the protected task', () async {
    gateway.failStart = true;
    final lease = await keepAlive.acquire('T', 'x');
    lease.update('5%', progress: 5);
    await lease.release();
    expect(keepAlive.activeLeases, 0);
  });

  test('updates after release do nothing', () async {
    final lease = await keepAlive.acquire('T', 'x');
    await lease.release();
    gateway.calls.clear();
    lease.update('late', progress: 50);
    await Future<void>.delayed(Duration.zero);
    expect(gateway.calls, isEmpty);
  });

  test('a running download keeps the long service type over a short reply',
      () async {
    final reply =
        await keepAlive.acquire('Reply', 'x', kind: KeepAliveKind.reply);
    expect(gateway.kinds.last, KeepAliveKind.reply);
    final download = await keepAlive.acquire('Download', 'x');
    expect(gateway.kinds.last, KeepAliveKind.download);
    await download.release();
    await reply.release();
  });
}
