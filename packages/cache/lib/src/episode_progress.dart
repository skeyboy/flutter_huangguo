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

/// 统一续播目标：从本机已落盘的单集进度中选出「集数最大的有效进度」，
/// 供 mobile / desktop 两端「上次看到哪接着播」共用，不引入新持久化字段。
class EpisodeResumeTarget {
  const EpisodeResumeTarget({
    required this.ep,
    required this.position,
    this.updatedAt,
  });

  final int ep;
  final Duration position;
  final DateTime? updatedAt;

  int get positionMs => position.inMilliseconds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EpisodeResumeTarget &&
          other.ep == ep &&
          other.position == position &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(ep, position, updatedAt);

  @override
  String toString() =>
      'EpisodeResumeTarget(ep: $ep, position: $position, updatedAt: $updatedAt)';
}

/// 判定一次进度写入是否属于「用户显式重看/大幅回拖」，允许覆盖单调取大。
///
/// 阈值显式化，避免细粒度 seek 误伤已看到的高水位：
/// - 回退到本集开头 5% 以内（从头播放）；
/// - 或单次回退量达到本集时长的 50%（回看大半集）。
///
/// 正常小幅回看（如 30s / 139s ≈ 22%）不触发，仍走同集取大；
/// 时长未知（<=0）时保守处理：仅当回到开头且此前已看过 30s 以上才重置。
bool shouldResetProgress({
  required Duration previous,
  required Duration next,
  required Duration duration,
}) {
  final prevMs = previous.inMilliseconds;
  final nextMs = next.inMilliseconds;
  if (prevMs <= 0 || nextMs >= prevMs) return false;
  final rewindMs = prevMs - nextMs;
  final durMs = duration.inMilliseconds;
  if (durMs > 0) {
    if (nextMs <= (durMs * 0.05).round()) return true;
    return rewindMs >= durMs * 0.5;
  }
  return nextMs <= 10000 && prevMs >= 30000;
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
