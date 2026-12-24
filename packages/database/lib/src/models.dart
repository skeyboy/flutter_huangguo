/// 个人库条目类型。
enum LibraryKind { history, collect, like, follow }

/// 个人库列表展示模型（由仓储 join 资源表生成 subtitle / title / cover）。
class LibraryItem {
  const LibraryItem({
    required this.kind,
    required this.targetId,
    required this.title,
    required this.cover,
    required this.subtitle,
    this.avatarColor,
    required this.ep,
    required this.score,
    required this.episodeCount,
    required this.updatedAt,
    required this.syncState,
    this.finished = false,
    this.category = '',
    this.tags = const [],
  });

  final LibraryKind kind;

  /// history / collect / like 为 videoId，follow 为 '$authorId'。
  final String targetId;
  final String title;
  final String cover;
  final String subtitle;
  final String? avatarColor;
  final int ep;
  final double score;
  final int episodeCount;
  final int updatedAt;

  /// 0 = pending, 1 = synced
  final int syncState;

  /// 观看历史是否已看完（其他类型固定 false）
  final bool finished;

  /// 视频所属分类（cateId 或可读分类名）
  final String category;

  /// 视频内容标签
  final List<String> tags;
}

/// 单条离线待同步写操作。
class PendingMutation {
  const PendingMutation({
    required this.id,
    required this.kind,
    required this.targetId,
    required this.op,
    required this.ep,
    required this.positionMs,
    required this.createdAt,
  });

  final int id;
  final LibraryKind kind;
  final String targetId;

  /// 'set' | 'delete'
  final String op;
  final int ep;
  final int positionMs;
  final int createdAt;
}
