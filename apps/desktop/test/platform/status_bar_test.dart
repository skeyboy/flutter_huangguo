import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_desktop/src/platform/status_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('hg_desktop/status_bar');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  Future<void> emitFromNative(String method) async {
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
      (_) {},
    );
  }

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    DesktopStatusBar.setHandlers();
  });

  test('updatePlaybackState 向原生菜单栏上报播放状态', () async {
    await DesktopStatusBar.updatePlaybackState(active: true, playing: true);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'updatePlaybackState');
    expect(calls.single.arguments, <String, Object?>{
      'active': true,
      'playing': true,
    });
  });

  test('原生菜单操作分发到对应播放回调', () async {
    var toggles = 0;
    var previous = 0;
    var next = 0;
    DesktopStatusBar.setHandlers(
      onTogglePlay: () => toggles++,
      onPrevious: () => previous++,
      onNext: () => next++,
    );

    await emitFromNative('togglePlay');
    await emitFromNative('previousEpisode');
    await emitFromNative('nextEpisode');
    await Future<void>.delayed(Duration.zero);

    expect(toggles, 1);
    expect(previous, 1);
    expect(next, 1);
  });

  test('取消回调后原生菜单操作不再触发', () async {
    var toggles = 0;
    DesktopStatusBar.setHandlers(onTogglePlay: () => toggles++);
    DesktopStatusBar.setHandlers();

    await emitFromNative('togglePlay');
    await Future<void>.delayed(Duration.zero);

    expect(toggles, 0);
  });

  test('多实例注册：菜单栏操作只分发给最新注册的回调', () async {
    DesktopStatusBar.clear();
    var oldToggles = 0;
    var newToggles = 0;
    DesktopStatusBar.registerHandlers(onTogglePlay: () => oldToggles++);
    final newToken = DesktopStatusBar.registerHandlers(
      onTogglePlay: () => newToggles++,
      onNext: () => newToggles++,
    );

    await emitFromNative('togglePlay');
    await emitFromNative('nextEpisode');
    await Future<void>.delayed(Duration.zero);

    expect(oldToggles, 0);
    expect(newToggles, 2);
    DesktopStatusBar.unregisterHandlers(newToken);
    DesktopStatusBar.clear();
  });

  test('旧页面按 token 注销不会清掉新页面 handler', () async {
    DesktopStatusBar.clear();
    var oldToggles = 0;
    var newToggles = 0;
    final oldToken = DesktopStatusBar.registerHandlers(
      onTogglePlay: () => oldToggles++,
    );
    DesktopStatusBar.registerHandlers(onTogglePlay: () => newToggles++);

    DesktopStatusBar.unregisterHandlers(oldToken);
    await emitFromNative('togglePlay');
    await Future<void>.delayed(Duration.zero);

    expect(oldToggles, 0);
    expect(newToggles, 1);
    DesktopStatusBar.clear();
  });

  test('新页面先注销时自动回退到仍存活的旧页面', () async {
    DesktopStatusBar.clear();
    var oldToggles = 0;
    var newToggles = 0;
    DesktopStatusBar.registerHandlers(onTogglePlay: () => oldToggles++);
    final newToken = DesktopStatusBar.registerHandlers(
      onTogglePlay: () => newToggles++,
    );

    DesktopStatusBar.unregisterHandlers(newToken);
    await emitFromNative('togglePlay');
    await Future<void>.delayed(Duration.zero);

    expect(newToggles, 0);
    expect(oldToggles, 1);
    DesktopStatusBar.clear();
  });

  test('旧调用 setHandlers() 全 null 不清除新页面回调，最后注销后清空', () async {
    DesktopStatusBar.clear();
    var oldToggles = 0;
    var newToggles = 0;
    DesktopStatusBar.setHandlers(onTogglePlay: () => oldToggles++);
    DesktopStatusBar.setHandlers(onTogglePlay: () => newToggles++);

    // 模拟旧页面 dispose：无条件 setHandlers() 不应清掉新页面。
    DesktopStatusBar.setHandlers();
    await emitFromNative('togglePlay');
    await Future<void>.delayed(Duration.zero);
    expect(newToggles, 1);
    expect(oldToggles, 0);

    DesktopStatusBar.setHandlers();
    await emitFromNative('togglePlay');
    await Future<void>.delayed(Duration.zero);
    expect(newToggles, 1);
    DesktopStatusBar.clear();
  });

  test('clear 强制清空所有注册', () async {
    DesktopStatusBar.clear();
    var toggles = 0;
    DesktopStatusBar.registerHandlers(onTogglePlay: () => toggles++);
    DesktopStatusBar.clear();

    await emitFromNative('togglePlay');
    await Future<void>.delayed(Duration.zero);

    expect(toggles, 0);
  });
}
