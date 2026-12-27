import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/hg_player.dart';

void main() {
  testWidgets('错误后位置推进视为 libmpv 自行恢复，不触发切源', (tester) async {
    final watchdog = PlaybackErrorWatchdog(
      quietWindow: const Duration(seconds: 6),
    );
    var stalled = 0;
    watchdog.onError(Duration.zero, (_) => stalled++);

    await tester.pump(const Duration(seconds: 3));
    watchdog.onPositionAdvanced(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 10));

    expect(stalled, 0);
    expect(watchdog.armed, isFalse);
    watchdog.reset();
  });

  testWidgets('连续错误且位置无推进时只触发一次静默卡死恢复', (tester) async {
    final watchdog = PlaybackErrorWatchdog(
      quietWindow: const Duration(seconds: 6),
    );
    final reasons = <String>[];
    void onStall(String reason) => reasons.add(reason);

    watchdog.onError(Duration.zero, onStall);
    await tester.pump(const Duration(seconds: 2));
    watchdog.onError(Duration.zero, onStall);
    watchdog.onError(Duration.zero, onStall);
    await tester.pump(const Duration(seconds: 4));

    expect(reasons, hasLength(1));
    expect(reasons.single, contains('3 playback errors'));
    expect(watchdog.armed, isFalse);
    watchdog.reset();
  });

  testWidgets('reset 取消观察窗口，不再触发旧错误回调', (tester) async {
    final watchdog = PlaybackErrorWatchdog(
      quietWindow: const Duration(seconds: 6),
    );
    var stalled = 0;
    watchdog.onError(Duration.zero, (_) => stalled++);
    await tester.pump(const Duration(seconds: 2));
    watchdog.reset();
    await tester.pump(const Duration(seconds: 10));

    expect(stalled, 0);
  });
}
