import 'package:hg_cache/hg_cache.dart';

/// 依据本地持久化进度解析本次播放的目标集数与起播位置。
///
/// - 首次进入播放页（[allowEpisodeRedirect] = true）时，若上次观看停留在
///   另一集，则纠正到该集并续播，避免从路由默认第 1 集开始并覆盖旧进度；
/// - 用户在页内手动选集 / 滑动切集（[allowEpisodeRedirect] = false）时，
///   尊重其选择的集数，仅在恰好切回「已保存进度的那一集」时续播；
/// - 已接近片尾的进度不再续播，避免一进来就停在结尾。
({int ep, Duration? startAt}) resolvePlaybackResume({
  required int requestedEp,
  required PlayProgress? saved,
  required List<int> playableEpisodes,
  bool allowEpisodeRedirect = false,
  Duration? duration,
  PlayProgress? Function(int ep)? episodeProgressOf,
}) {
  var ep = requestedEp < 1 ? 1 : requestedEp;
  final savedEp = saved?.ep ?? 0;
  final savedMs = saved?.positionMs ?? 0;
  if (allowEpisodeRedirect &&
      savedEp > 0 &&
      savedMs > 1000 &&
      (playableEpisodes.isEmpty || playableEpisodes.contains(savedEp))) {
    ep = savedEp;
  }

  // 优先读该集独立保存的进度，保证来回滑集不会互相覆盖；回退到作品级最近进度。
  final episodeSaved = episodeProgressOf?.call(ep) ??
      (saved != null && saved.ep == ep ? saved : null);
  final episodeMs = episodeSaved?.positionMs ?? 0;

  Duration? startAt;
  if (episodeMs > 1000) {
    final target = Duration(milliseconds: episodeMs);
    final nearEnd = duration != null &&
        duration > Duration.zero &&
        target >= duration - const Duration(seconds: 2);
    if (!nearEnd) startAt = target;
  }
  return (ep: ep, startAt: startAt);
}
