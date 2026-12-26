import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/src/services/pip_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('hg_pip');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  Future<void> emitFromNative(String method, Object? arguments) async {
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall(method, arguments),
      ),
      (_) {},
    );
  }

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'isAvailable':
        case 'isInPip':
        case 'setPipEnabled':
        case 'enterPip':
          return true;
        default:
          return null;
      }
    });
    PipService.instance.ensureInitialized();
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('setPipEnabled 只同步启用状态与画面宽高比，不携带播放控制/按钮信息', () async {
    final ok = await PipService.instance.setPipEnabled(
      enabled: true,
      aspectWidth: 16,
      aspectHeight: 9,
    );

    expect(ok, isTrue);
    expect(calls, hasLength(1));
    final call = calls.single;
    expect(call.method, 'setPipEnabled');
    expect(call.arguments, <String, Object?>{
      'enabled': true,
      'aspectWidth': 16,
      'aspectHeight': 9,
    });
  });

  test('setPipEnabled 默认横竖屏 9:16 宽高比', () async {
    await PipService.instance.setPipEnabled(enabled: false);

    expect(calls.single.arguments, <String, Object?>{
      'enabled': false,
      'aspectWidth': 9,
      'aspectHeight': 16,
    });
  });

  test('原生进入/退出 PiP 通过 modeStream 通知并更新 inPip', () async {
    final events = <bool>[];
    final sub = PipService.instance.modeStream.listen(events.add);
    addTearDown(sub.cancel);

    await emitFromNative('onPipModeChanged', true);
    expect(PipService.instance.inPip, isTrue);
    await emitFromNative('onPipModeChanged', false);
    expect(PipService.instance.inPip, isFalse);
    await Future<void>.delayed(Duration.zero);

    expect(events, <bool>[true, false]);
  });

  test('原生 onAppStopped 触发 appStoppedStream（非 PiP 后台暂停兜底）', () async {
    final events = <void>[];
    final sub = PipService.instance.appStoppedStream.listen(events.add);
    addTearDown(sub.cancel);

    await emitFromNative('onAppStopped', null);
    await Future<void>.delayed(Duration.zero);

    expect(events, hasLength(1));
  });

  test('旧版 onPipAction 自定义按钮回调已移除，不再产生任何效果', () async {
    final modeEvents = <bool>[];
    final stoppedEvents = <void>[];
    final modeSub = PipService.instance.modeStream.listen(modeEvents.add);
    final stoppedSub = PipService.instance.appStoppedStream.listen(
      stoppedEvents.add,
    );
    addTearDown(() async {
      await modeSub.cancel();
      await stoppedSub.cancel();
    });

    for (final action in const ['pause', 'play', 'return', 'close']) {
      await emitFromNative('onPipAction', action);
    }
    await Future<void>.delayed(Duration.zero);

    expect(modeEvents, isEmpty);
    expect(stoppedEvents, isEmpty);
    expect(PipService.instance.inPip, isFalse);
  });

  test('enterPip / exitPip 透传到原生通道', () async {
    expect(await PipService.instance.enterPip(), isTrue);
    await PipService.instance.exitPip();

    expect(calls.map((c) => c.method), <String>['enterPip', 'exitPip']);
  });

  test('非 Android 平台所有调用安全空操作', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    expect(
      await PipService.instance.setPipEnabled(enabled: true),
      isFalse,
    );
    expect(await PipService.instance.enterPip(), isFalse);
    expect(await PipService.instance.isInPip(), isFalse);
    expect(await PipService.instance.isAvailable, isFalse);
    await PipService.instance.exitPip();

    expect(calls, isEmpty);
  });
}
