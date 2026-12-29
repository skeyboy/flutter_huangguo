import 'dart:math';

import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

/// 为刷短剧首屏挑选随机推荐页。
///
/// [probe] 是已拿到的第 1 页（启动预取缓存或实时拉取），其 `pages` 决定随机范围：
/// - 只有 1 页（或随机到第 1 页）时直接使用 [probe]，不再发请求；
/// - 随机页请求失败或返回空列表（分页收缩、越界页、回退接口无该页）时回退到
///   [probe]，绝不能把空页写入首屏，否则会直接进入「暂无数据」空态。
Future<Paged<VideoCard>> pickSwipeFirstPage({
  required Paged<VideoCard> probe,
  required Future<Paged<VideoCard>> Function(int page) fetchPage,
  Random? random,
}) async {
  final pages = probe.pages > 0 ? probe.pages : 1;
  if (pages <= 1) return probe;
  final start = 1 + (random ?? Random()).nextInt(pages);
  if (start == 1) return probe;
  try {
    final candidate = await fetchPage(start);
    if (candidate.items.isNotEmpty) return candidate;
  } catch (_) {
    // 随机页失败：回退到已获取的探测页
  }
  return probe;
}
