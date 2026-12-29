import 'dart:async';

import 'interaction_bar.dart' show InteractionTarget;

/// 单条互动状态快照（点赞 / 收藏 / 评分与对应计数）。
class InteractionSnapshot {
  const InteractionSnapshot({
    required this.liked,
    required this.collected,
    required this.myScore,
    this.likeCount,
    this.collectCount,
  });

  final bool liked;
  final bool collected;
  final double myScore;
  final int? likeCount;
  final int? collectCount;
}

class InteractionEvent {
  const InteractionEvent({
    required this.target,
    required this.videoId,
    required this.snapshot,
  });

  final InteractionTarget target;
  final String videoId;
  final InteractionSnapshot snapshot;
}

/// 进程内互动状态同步中心。
///
/// 刷短剧页、播放页、详情页各自挂载独立 [InteractionBar]，但点赞/收藏/评分
/// 均以「作品」为粒度：任意一处切换后写入本中心并广播，其余页面立即跟随，
/// 避免同一个视频在刷短剧页与播放页显示相反的点赞/收藏状态与计数。
class InteractionSync {
  InteractionSync._();

  static final InteractionSync instance = InteractionSync._();

  final Map<String, InteractionSnapshot> _snapshots = {};
  final StreamController<InteractionEvent> _controller =
      StreamController<InteractionEvent>.broadcast();

  String _key(InteractionTarget target, String videoId) =>
      '${target.name}:$videoId';

  /// 当前会话内已知的最新互动状态（没有操作过时为 null）。
  InteractionSnapshot? of(InteractionTarget target, String videoId) =>
      _snapshots[_key(target, videoId)];

  Stream<InteractionEvent> get stream => _controller.stream;

  void publish(
    InteractionTarget target,
    String videoId,
    InteractionSnapshot snapshot,
  ) {
    _snapshots[_key(target, videoId)] = snapshot;
    if (!_controller.isClosed) {
      _controller.add(
        InteractionEvent(target: target, videoId: videoId, snapshot: snapshot),
      );
    }
  }

  /// 清除会话内同步状态（测试或退出登录时使用）。
  void clear() => _snapshots.clear();
}
