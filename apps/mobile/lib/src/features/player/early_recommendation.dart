/// 何时触发「视频即将播完」推荐小窗的纯判定。
///
/// 仅在启用、播放就绪且剩余时长落入 `[0, leadSeconds]` 窗口内触发一次；
/// 过短的视频（总时长不足提前量的两倍）不弹，避免刚起播就遮挡画面。
bool shouldShowEarlyRecommendation({
  required Duration duration,
  required Duration position,
  required int leadSeconds,
  required bool enabled,
  required bool ready,
  required bool loading,
  required bool error,
  required bool completed,
  required bool pipActive,
  required bool triggered,
}) {
  if (!enabled || !ready || loading || error || completed || pipActive ||
      triggered) {
    return false;
  }
  final lead = Duration(seconds: leadSeconds);
  if (duration <= Duration.zero || duration <= lead * 2) return false;
  final remaining = duration - position;
  return remaining > Duration.zero && remaining <= lead;
}

/// 用户回拖离开片尾窗口后重置触发标记，允许下次进入窗口时再次提示。
bool shouldResetEarlyRecommendation({
  required Duration duration,
  required Duration position,
  required int leadSeconds,
  required bool visible,
}) {
  if (!visible) return false;
  final lead = Duration(seconds: leadSeconds);
  return (duration - position) > lead + const Duration(seconds: 2);
}
