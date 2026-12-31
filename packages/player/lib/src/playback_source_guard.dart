/// 同源起播判定：避免同 URL 重复 `open` 导致重拉流与切集闪烁。
///
/// 独立成文件，便于在不初始化 media_kit 原生引擎的情况下单测。

/// 允许复用已打开源时的起播位置误差阈值。
const Duration kSourceResumeTolerance = Duration(seconds: 3);

/// 判定本次 `play` 能否复用已打开的媒体源：
/// - 当前 URL 与 [incomingUrl] 完全一致（空 URL 不视为已打开源）；
/// - 当前媒体无错误（[hasError] 为 false）；
/// - [startAt] 为空，或与 [currentPosition] 的差不超过 3 秒。
///
/// 不同 URL 或存在错误时必须重新 `open`。
bool shouldReuseOpenedSource({
  required String currentUrl,
  required String incomingUrl,
  Duration? startAt,
  Duration currentPosition = Duration.zero,
  bool hasError = false,
}) {
  if (hasError) return false;
  if (currentUrl.isEmpty || currentUrl != incomingUrl) return false;
  if (startAt == null) return true;
  return (startAt - currentPosition).abs() <= kSourceResumeTolerance;
}
