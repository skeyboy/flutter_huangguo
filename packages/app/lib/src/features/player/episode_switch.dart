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

  /// 同剧交接上限：超时后允许封面兜底，避免旧帧无限停留。
  Duration get holdTimeout => const Duration(seconds: 2);

  static const EpisodeSwitchContext coldStart = EpisodeSwitchContext(
    kind: EpisodeSwitchKind.crossSeries,
    startedAt: null,
  );
}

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
