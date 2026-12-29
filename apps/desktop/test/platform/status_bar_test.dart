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
}
