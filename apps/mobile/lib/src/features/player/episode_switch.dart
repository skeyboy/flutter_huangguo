/// 切集上下文：区分同剧切集与跨剧切换，决定旧帧是否保留。
enum EpisodeSwitchKind { sameSeries, crossSeries }

class EpisodeSwitchContext {
  const EpisodeSwitchContext({
    required this.kind,
    required this.startedAt,
  });

  final EpisodeSwitchKind kind;
  final DateTime? startedAt;

  bool get keepPreviousFrame => kind == EpisodeSwitchKind.sameSeries;

  /// 同剧交接上限：优先保持旧帧直到新集首帧，超时才兜底恢复封面。
  /// 短剧换集起播在网络较慢时可达数秒，2s 过短会先闪封面，故放宽到 10s。
  Duration get holdTimeout => const Duration(seconds: 10);

  static const EpisodeSwitchContext coldStart = EpisodeSwitchContext(
    kind: EpisodeSwitchKind.crossSeries,
    startedAt: null,
  );
}

/// 同剧切集是否保留旧帧。
///
/// 连续快速切集（上一轮交接仍处于保持态时再次切集）也要继续保留旧帧：
/// 此时新一轮加载已把 `_textureFrameReady` 清零，但屏幕上仍是有效的上一集
/// 画面，若只看 `_textureFrameReady` 会立刻闪回封面。
bool shouldHoldPreviousFrame({
  required bool keepPreviousFrame,
  required bool videoReady,
  required bool textureFrameReady,
  required bool alreadyHolding,
  required bool hasError,
}) =>
    keepPreviousFrame &&
    !hasError &&
    ((videoReady && textureFrameReady) || alreadyHolding);

/// 依据前后作品 ID 判定切集类型（纯函数，便于单测）。
EpisodeSwitchContext decideEpisodeSwitch({
  required String currentVideoId,
  required String nextVideoId,
  DateTime? now,
}) {
  final same = currentVideoId.isNotEmpty &&
      currentVideoId == nextVideoId;
  return EpisodeSwitchContext(
    kind: same ? EpisodeSwitchKind.sameSeries : EpisodeSwitchKind.crossSeries,
    startedAt: now ?? DateTime.now(),
  );
}
