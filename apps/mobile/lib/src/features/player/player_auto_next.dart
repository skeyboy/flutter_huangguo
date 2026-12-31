import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:hg_l10n/hg_l10n.dart';

/// 片尾处理分支：仅「自动连播开启且存在下一集」进入倒计时，其余停留片尾引导。
enum CompletionOutcome { autoNext, endGuidance }

CompletionOutcome decideCompletionOutcome({
  required bool autoPlayNext,
  required bool hasNext,
}) =>
    autoPlayNext && hasNext
        ? CompletionOutcome.autoNext
        : CompletionOutcome.endGuidance;

/// 红果式「即将播放下一集」倒计时控制器。
///
/// 默认 3 秒，分 3 步刷新剩余秒数；倒计时结束只回调一次 [start] 的
/// `onFire`。任何切集 / 取消 / 退出页面的路径都应调用 [cancel]，避免
/// 计时器泄漏或在离开当前集后误切集。倒计时时长可注入，便于测试缩短等待。
class AutoNextController extends ChangeNotifier {
  AutoNextController({Duration countdown = const Duration(seconds: 3)})
      : assert(countdown > Duration.zero),
        _step = Duration(
          microseconds: countdown.inMicroseconds ~/ 3 > 0
              ? countdown.inMicroseconds ~/ 3
              : countdown.inMicroseconds,
        ),
        _remaining = 3;

  final Duration _step;
  Timer? _timer;
  int _remaining;
  bool _active = false;
  bool _disposed = false;
  void Function()? _onFire;

  bool get active => _active;

  /// 当前显示的剩余秒数（3 → 2 → 1）。
  int get remaining => _remaining;

  /// 启动倒计时；重复调用会先取消上一轮，保证同一时间只有一条连播链。
  void start(void Function() onFire) {
    if (_disposed) return;
    cancel();
    _onFire = onFire;
    _remaining = 3;
    _active = true;
    notifyListeners();
    _timer = Timer.periodic(_step, (_) {
      if (_disposed || !_active) return;
      _remaining--;
      if (_remaining <= 0) {
        _finish();
      } else {
        notifyListeners();
      }
    });
  }

  /// 取消本次连播（不修改全局自动连播偏好）。
  void cancel() {
    _timer?.cancel();
    _timer = null;
    _onFire = null;
    if (_active) {
      _active = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _finish() {
    _timer?.cancel();
    _timer = null;
    final callback = _onFire;
    _onFire = null;
    _active = false;
    if (!_disposed) notifyListeners();
    callback?.call();
  }

  @override
  void dispose() {
    cancel();
    _disposed = true;
    super.dispose();
  }
}

/// 片尾「即将播放下一集」轻量浮层：倒计时 + 立即播放 + 取消连播。
class AutoNextCountdownBar extends StatelessWidget {
  const AutoNextCountdownBar({
    super.key,
    required this.t,
    required this.remaining,
    required this.onPlayNow,
    required this.onCancel,
    this.landscape = false,
  });

  static const Key bannerKey = Key('player-auto-next-banner');
  static const Key countdownKey = Key('player-auto-next-countdown');
  static const Key playNowKey = Key('player-auto-next-now');
  static const Key cancelKey = Key('player-auto-next-cancel');

  final Translations t;
  final int remaining;
  final VoidCallback onPlayNow;
  final VoidCallback onCancel;
  final bool landscape;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: DecoratedBox(
          key: bannerKey,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.84),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: landscape ? 14 : 12,
              vertical: 8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.player.nextCountdown,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$remaining s',
                      key: countdownKey,
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.icon(
                      key: playNowKey,
                      onPressed: onPlayNow,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: Text(
                        t.player.playNextNow,
                        style: const TextStyle(fontSize: 12),
                      ),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      key: cancelKey,
                      onPressed: onCancel,
                      child: Text(
                        t.player.cancelAutoNext,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 片尾引导按钮：自动连播关闭 / 取消本次连播 / 无下一集时展示。
///
/// 有下一集时走 [onNext]（切集），无下一集时走 [onReplay]（从头重播）。
class PlayerEndGuidanceBar extends StatelessWidget {
  const PlayerEndGuidanceBar({
    super.key,
    required this.t,
    required this.hasNext,
    required this.onNext,
    required this.onReplay,
  });

  static const Key guidanceKey = Key('player-end-guidance');
  static const Key nextKey = Key('player-end-next');
  static const Key replayKey = Key('player-end-replay');

  final Translations t;
  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: DecoratedBox(
        key: guidanceKey,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: hasNext
            ? FilledButton.icon(
                key: nextKey,
                onPressed: onNext,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: Text(
                  '${t.player.next} · ${t.player.playNextNow}',
                  style: const TextStyle(fontSize: 12),
                ),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                ),
              )
            : FilledButton.icon(
                key: replayKey,
                onPressed: onReplay,
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: Text(
                  t.common.retry,
                  style: const TextStyle(fontSize: 12),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.surfaceContainerHighest,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 34),
                ),
              ),
      ),
    );
  }
}
