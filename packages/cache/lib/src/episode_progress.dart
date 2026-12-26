/// 单集播放进度：在 [PlayProgress] 的集数/位置基础上补充单调合并所需元信息，
/// 为后续跨端同步预留字段而不改变现有本机存储语义。
class EpisodeProgress {
  const EpisodeProgress({
    required this.videoId,
    required this.episode,
    required this.position,
    this.updatedAt,
    this.deviceId,
    this.revision,
    this.placeholder = false,
    this.reset = false,
  });

  final String videoId;
  final int episode;
  final Duration position;
  final DateTime? updatedAt;
  final String? deviceId;
  final int? revision;

  /// 起播瞬间的 0 占位，不得冲掉同集已有真实进度。
  final bool placeholder;

  /// 用户显式「从头播放」，允许覆盖单调取大规则。
  final bool reset;

  int get positionMs => position.inMilliseconds;

  EpisodeProgress copyWith({
    Duration? position,
    DateTime? updatedAt,
    String? deviceId,
    int? revision,
    bool? placeholder,
    bool? reset,
  }) =>
      EpisodeProgress(
        videoId: videoId,
        episode: episode,
        position: position ?? this.position,
        updatedAt: updatedAt ?? this.updatedAt,
        deviceId: deviceId ?? this.deviceId,
        revision: revision ?? this.revision,
        placeholder: placeholder ?? this.placeholder,
        reset: reset ?? this.reset,
      );
}

/// 单调合并两条进度（同作品同集）：
/// - [reset] 显式覆盖（合并后清除标记，后续正常推进仍按取大规则）；
/// - 起播 [placeholder] 不覆盖真实进度；
/// - 同集取更靠前（更大）的位置，应对多端乱序上报；
/// - 不同作品或不同集直接返回 [incoming]，由按集独立存储承载，不被同集规则拖住。
EpisodeProgress mergeEpisodeProgress(
  EpisodeProgress current,
  EpisodeProgress incoming,
) {
  if (current.videoId != incoming.videoId ||
      current.episode != incoming.episode) {
    return incoming;
  }
  if (incoming.reset) return incoming.copyWith(reset: false);
  if (incoming.placeholder) {
    return current.placeholder ? incoming : current;
  }
  if (current.placeholder) return incoming.copyWith(reset: false);
  final winner =
      incoming.position >= current.position ? incoming : current;
  return winner.copyWith(reset: false);
}
