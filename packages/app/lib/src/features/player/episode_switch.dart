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
