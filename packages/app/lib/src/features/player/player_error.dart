import 'dart:async';
import 'dart:math';

import 'package:hg_core/hg_core.dart';

/// 播放失败后的恢复动作（按层分级，而非单一 retryable 布尔值）。
enum RecoveryAction {
  /// 同地址重试（传输层瞬时失败）
  retrySameSource,

  /// 切换线路 / 源降级（线路或解码层不可用）
  switchSource,

  /// 重置匿名设备/身份后重试（鉴权层可恢复）
  resetIdentity,

  /// 切下一集（内容不可恢复）
  nextEpisode,

  /// 退出播放页
  exit,
}

/// 结构化的播放恢复计划。
class PlaybackRecoveryPlan {
  const PlaybackRecoveryPlan({
    required this.primary,
    this.secondary,
    this.automatic = false,
    this.backoff,
    this.category = 'unknown',
  });

  final RecoveryAction primary;
  final RecoveryAction? secondary;
  final bool automatic;
  final Duration? backoff;
  final String category;

  /// 是否存在用户可执行的恢复动作（内容不可恢复时只有换集/退出）。
  bool get actionable =>
      primary == RecoveryAction.retrySameSource ||
      primary == RecoveryAction.switchSource ||
      primary == RecoveryAction.resetIdentity;
}

final _statusCodePattern = RegExp(r'\b(?:400|401|403|404|410|5\d\d)\b');
final _decodeErrorPattern = RegExp(
  r'decode|codec|unsupported|bytevc2|h265|hevc|no video|format error',
  caseSensitive: false,
);

/// 是否值得对同一播放地址重试（保留原有语义，供简洁判断使用）。
bool isRetryablePlaybackError(Object error) {
  if (error is AuthFailure) return false;
  if (error is AppFailure) {
    final code = error.statusCode;
    if (code != null && code >= 400 && code < 500) return false;
  }
  // media_kit / Dio 的 HTTP 异常常以纯文本抛出（如 "Failed to open media:
  // HTTP 403 Forbidden"），用词边界匹配状态码，避免误伤普通数字。
  if (RegExp(r'\b(?:400|401|403|404|410)\b')
      .hasMatch(error.toString())) {
    return false;
  }
  return classifyPlaybackError(error).primary ==
      RecoveryAction.retrySameSource;
}

/// 将错误归类到分层恢复计划。
PlaybackRecoveryPlan classifyPlaybackError(Object error) {
  if (error is AuthFailure) {
    return const PlaybackRecoveryPlan(
      primary: RecoveryAction.resetIdentity,
      secondary: RecoveryAction.switchSource,
      category: 'identity',
    );
  }
  final statusCode = error is AppFailure ? error.statusCode : null;
  final text = error.toString();
  final code = statusCode ??
      int.tryParse(_statusCodePattern.firstMatch(text)?.group(0) ?? '');

  if (code == 404 || code == 410) {
    return const PlaybackRecoveryPlan(
      primary: RecoveryAction.nextEpisode,
      secondary: RecoveryAction.exit,
      category: 'content',
    );
  }
  if (code == 401 || code == 403) {
    return const PlaybackRecoveryPlan(
      primary: RecoveryAction.resetIdentity,
      secondary: RecoveryAction.switchSource,
      category: 'identity',
    );
  }
  if (code == 400) {
    return const PlaybackRecoveryPlan(
      primary: RecoveryAction.switchSource,
      secondary: RecoveryAction.nextEpisode,
      category: 'source',
    );
  }
  if (_decodeErrorPattern.hasMatch(text)) {
    return const PlaybackRecoveryPlan(
      primary: RecoveryAction.switchSource,
      secondary: RecoveryAction.nextEpisode,
      category: 'decode',
    );
  }
  if (code != null && code >= 500) {
    return PlaybackRecoveryPlan(
      primary: RecoveryAction.retrySameSource,
      secondary: RecoveryAction.switchSource,
      automatic: true,
      backoff: const Duration(seconds: 1),
      category: 'transport',
    );
  }
  if (error is TimeoutException ||
      text.contains('empty') ||
      text.contains('timeout') ||
      text.contains('connection') ||
      text.contains('failed host lookup')) {
    return PlaybackRecoveryPlan(
      primary: RecoveryAction.retrySameSource,
      secondary: RecoveryAction.switchSource,
      automatic: true,
      backoff: const Duration(seconds: 1),
      category: 'transport',
    );
  }
  return PlaybackRecoveryPlan(
    primary: RecoveryAction.retrySameSource,
    secondary: RecoveryAction.switchSource,
    category: 'unknown',
  );
}

/// 自动重试的指数退避 + 抖动 + 线路熔断状态机。
///
/// 连续失败在限流时快速重试会消耗身份信誉，故同一线路 [circuitWindow] 内
/// 失败达到 [circuitThreshold] 次即熔断，暂停自动重试，交给用户手动切换线路。
class RecoveryBackoff {
  RecoveryBackoff({
    this.base = const Duration(seconds: 1),
    this.maxAttempts = 5,
    this.circuitWindow = const Duration(seconds: 60),
    this.circuitThreshold = 3,
    Random? random,
    DateTime Function()? now,
  })  : _random = random ?? Random(),
        _now = now ?? DateTime.now;

  final Duration base;
  final int maxAttempts;
  final Duration circuitWindow;
  final int circuitThreshold;
  final Random _random;
  final DateTime Function() _now;

  final Map<String, int> _attempts = {};
  final Map<String, List<DateTime>> _recentFailures = {};
  final Map<String, DateTime> _circuitUntil = {};

  bool isCircuitOpen([String lineKey = 'default']) {
    final until = _circuitUntil[lineKey];
    return until != null && _now().isBefore(until);
  }

  /// 返回下一次自动重试应等待的时长；达到上限或熔断时返回 null。
  Duration? nextDelay([String lineKey = 'default']) {
    if (isCircuitOpen(lineKey)) return null;
    final attempt = _attempts[lineKey] ?? 0;
    if (attempt >= maxAttempts) return null;

    final now = _now();
    final recent =
        (_recentFailures[lineKey] ?? const <DateTime>[])
            .where((t) => now.difference(t) < circuitWindow)
            .toList();
    _recentFailures[lineKey] = recent;
    if (recent.length + 1 >= circuitThreshold) {
      _circuitUntil[lineKey] = now.add(circuitWindow);
      _attempts[lineKey] = attempt + 1;
      return null;
    }

    _attempts[lineKey] = attempt + 1;
    recent.add(now);
    final factor = 1 << attempt;
    final jitter = Duration(milliseconds: _random.nextInt(250));
    return base * factor + jitter;
  }

  void recordSuccess([String lineKey = 'default']) {
    _attempts.remove(lineKey);
    _recentFailures.remove(lineKey);
    _circuitUntil.remove(lineKey);
  }

  void reset() {
    _attempts.clear();
    _recentFailures.clear();
    _circuitUntil.clear();
  }
}
