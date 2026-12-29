import 'package:get_it/get_it.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'detail_providers.g.dart';

/// 详情
@riverpod
Future<VideoDetail> videoDetail(Ref ref, String id) async {
  return GetIt.I<HuangguoRepository>().detail(id);
}

/// 图文详情（与视频详情统一走 Riverpod，支持 invalidate 刷新）
@riverpod
Future<PostDetail> postDetail(Ref ref, String id) async {
  return GetIt.I<HuangguoRepository>().postDetail(id);
}

/// 播放信息（riverpod 状态，供播放器页面消费）
@riverpod
Future<PlaybackInfo> playbackInfo(Ref ref, String id, int ep) async {
  return GetIt.I<HuangguoRepository>().playback(id, ep);
}

/// 详情页「相关推荐」首屏（12 条）
@riverpod
Future<List<VideoCard>> relatedVideos(Ref ref, String id) async {
  final paged = await GetIt.I<HuangguoRepository>().related(id, 1, size: 12);
  return paged.items.where((v) => v.id != id).toList();
}
