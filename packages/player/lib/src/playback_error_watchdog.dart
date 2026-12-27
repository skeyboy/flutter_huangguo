import 'dart:async';

/// 播放中错误看门狗。
///
/// `media_kit` 的 `Player.stream.error` 来自 libmpv 的 error 级日志，分片超时
/// 或 CDN 抖动都会发事件，但 libmpv 往往能自行重试恢复；逐条重开会打断正常播放。
/// 本类只在「出现错误后 [quietWindow] 内播放位置完全无推进」时判定为静默卡死，
/// 触发一次自动切源/恢复。
class PlaybackErrorWatchdog {
  PlaybackErrorWatchdog({
    Duration quietWindow = const Duration(seconds: 6),
  }) : _quietWindow = quietWindow;

  final Duration _quietWindow;
  Timer? _timer;
  Duration? _positionAtFirstError;
  int _errorCount = 0;

  bool get armed => _timer != null || _positionAtFirstError != null;

  /// 换源/切集/退出时重置观察窗口。
  void reset() {
    _timer?.cancel();
    _timer = null;
    _positionAtFirstError = null;
    _errorCount = 0;
  }

  /// 收到一条播放中错误；[position] 为当时的播放位置。
  void onError(Duration position, void Function(String reason) onStalled) {
    _errorCount++;
    if (_timer != null) return;
    _positionAtFirstError = position;
    _timer = Timer(_quietWindow, () {
      final stalledAt = _positionAtFirstError;
      _timer = null;
      _positionAtFirstError = null;
      final errors = _errorCount;
      _errorCount = 0;
      if (stalledAt == null) return;
      onStalled(
        '$errors playback errors with no position advance '
        '(stalled at ${stalledAt.inMilliseconds}ms)',
      );
    });
  }

  /// 播放位置推进：说明底层已自行恢复，取消观察窗口。
  void onPositionAdvanced(Duration position) {
    final baseline = _positionAtFirstError;
    if (baseline == null) return;
    if (position > baseline) reset();
  }
}
