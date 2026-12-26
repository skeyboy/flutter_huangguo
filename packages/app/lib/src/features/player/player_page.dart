import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_player/hg_player.dart';

import '../../services/media_prefetch_service.dart';
import '../../services/pip_service.dart';
import '../../utils/system_ui.dart';
import '../../widgets/common.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/interaction_bar.dart';

@RoutePage()
class PlayerPage extends StatefulWidget {
  const PlayerPage({
    super.key,
    @PathParam('id') required this.id,
    @PathParam('ep') required this.ep,
  });

  final String id;
  final int ep;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  static const Duration _autoHideDelay = Duration(seconds: 3);
  static const double _boostSpeed = 2.0;

  final PlayerService _player = GetIt.I<PlayerService>();
  final FeedPrefetcher _feed = GetIt.I<FeedPrefetcher>();
  final MediaPrefetchService _mediaPrefetch = GetIt.I<MediaPrefetchService>();
  final CacheService _cache = GetIt.I<CacheService>();
  final HgRuntimeConfig _config = GetIt.I<HgRuntimeConfig>();
  final TokenStore _store = GetIt.I<TokenStore>();

  /// 切集/切作品/退出时不再依赖全局 epoch：由 [_prefetchStillWanted] 判断
  /// 目标是否仍在当前集 ~ 后续 2 集窗口内。
  final Set<String> _nearEndPrefetch = <String>{};

  late int _ep;
  VideoDetail? _detail;
  List<int> _episodeNumbers = const [];
  PageController? _pageController;

  /// 当前持有视频纹理的选集下标；与 [_ep] 分离，滑动结束时才迁移纹理，
  /// 避免手势中途旧集闪回封面。
  int _textureIndex = 0;

  /// 持有视频纹理的选集是否已确认真实首帧。
  bool _textureFrameReady = false;
  bool _videoReady = false;
  bool _firstFrameReady = false;
  bool _loading = true;
  String? _error;
  bool _completionHandled = false;

  /// 横屏状态（false = 竖屏全屏，true = 横屏全屏）
  bool _landscape = false;

  /// 待应用的续播位置（同一集有本地进度时，起播后 seek 到该位置）
  Duration? _pendingResume;

  /// 本次播放已就绪（续播处理完成），此后才允许写入进度，避免覆盖旧进度
  bool _resumeResolved = false;

  DateTime _lastPersistAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// 键盘快捷键焦点（方向键切换横竖屏）
  final FocusNode _keyFocus = FocusNode(debugLabel: 'player');

  bool _showControls = true;
  bool _draggingSlider = false;
  bool _playing = false;
  double _speed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  /// 首帧之后的播放中缓冲状态：仅展示轻量指示器，不遮挡控制层
  bool _buffering = false;

  /// 长按临时倍速（松手恢复到页面所选 [_speed]）
  bool _speedBoost = false;

  /// 双击快进/快退的即时反馈文案（如 "+10s"）
  String? _seekHint;
  Timer? _seekHintTimer;
  Offset? _doubleTapPosition;

  Timer? _hideTimer;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<bool>? _bufferingSub;
  StreamSubscription<bool>? _pipModeSub;
  StreamSubscription<PipAction>? _pipActionSub;
  StreamSubscription<void>? _appStoppedSub;
  int _loadToken = 0;

  /// 当前是否处于桌面悬浮窗（画中画）播放态
  bool _pipActive = false;

  /// 悬浮窗中点了「关闭播放」：回到应用后退出播放页
  bool _closePlaybackOnPipExit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ep = widget.ep;
    _player.init();
    unawaited(AppSystemUi.applyRotationPreference(_store.followPhoneRotation));
    _enterImmersiveMode();
    _completedSub = _player.completedStream.listen(_onCompleted);
    _playingSub = _player.playingStream.listen(_onPlayingChanged);
    _positionSub = _player.positionStream.listen(_onPositionChanged);
    _durationSub = _player.durationStream.listen(_onDurationChanged);
    _bufferingSub = _player.bufferingStream.listen(_onBufferingChanged);
    PipService.instance.ensureInitialized();
    _pipModeSub = PipService.instance.modeStream.listen(_onPipModeChanged);
    _pipActionSub = PipService.instance.actionStream.listen(_onPipAction);
    _appStoppedSub = PipService.instance.appStoppedStream.listen((_) {
      _onAppStopped();
    });
    unawaited(_syncPipState());
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    if (_landscape == landscape) return;
    setState(() {
      _landscape = landscape;
      // 横竖屏切换时先展示一次控制层（播放中由 _bumpControls 在 3 秒后自动收起），
      // 避免旋转后面对无任何控件的全屏画面不知如何操作。
      _showControls = true;
    });
    unawaited(_syncPlaybackSystemUi());
    _bumpControls();
  }

  @override
  void didUpdateWidget(covariant PlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      // 同一页面被复用到另一部剧：先保存旧剧进度，再清空旧详情并重新加载
      _persistProgress(force: true, videoId: oldWidget.id);
      _loadToken++;
      _nearEndPrefetch.clear();
      _detail = null;
      _episodeNumbers = const [];
      _pageController?.dispose();
      _pageController = null;
      _ep = widget.ep;
      _textureIndex = 0;
      _textureFrameReady = false;
      _error = null;
      _loading = true;
      _pendingResume = null;
      _resumeResolved = false;
      _firstFrameReady = false;
      _position = Duration.zero;
      _duration = Duration.zero;
      _showControls = true;
      _load();
    } else if (oldWidget.ep != widget.ep && widget.ep != _ep) {
      _switchEpisode(widget.ep);
    }
  }

  // ---------------------------------------------------------------------------
  // 数据加载与播放
  // ---------------------------------------------------------------------------

  Future<({PlaybackInfo? info, Object? error, StackTrace? stack})> _tryPlayback(
    String id,
    int ep,
  ) async {
    try {
      return (info: await _feed.playbackFor(id, ep), error: null, stack: null);
    } catch (e, st) {
      return (info: null, error: e, stack: st);
    }
  }

  Future<void> _load({bool forceDetail = false}) async {
    final token = ++_loadToken;
    _cancelAutoHide();
    _cancelSeekHint();
    if (_speedBoost) {
      _speedBoost = false;
      unawaited(_player.setSpeed(_speed));
    }
    _pendingResume = null;
    _resumeResolved = false;
    _videoReady = false;
    _firstFrameReady = false;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _showControls = true;
      _buffering = false;
      _seekHint = null;
    });
    unawaited(_syncPlaybackSystemUi());
    try {
      // 详情与播放地址互不依赖，并行获取：冷启动进入播放页少等一次 RTT；
      // 若详情纠正了当前集数，再按修正后的集数重新取地址。
      var wantedEp = _ep;
      var playbackTask = _tryPlayback(widget.id, wantedEp);
      var detail = _detail;
      if (detail == null || forceDetail) {
        detail = await _feed.detailFor(widget.id);
        if (!mounted || token != _loadToken) return;
        _detail = detail;
        final uid = detail.authorId;
        if (uid != null && uid > 0 && (detail.authorAvatar ?? '').isEmpty) {
          unawaited(_loadAuthorAvatar(uid, token));
        }
        _rebuildEpisodeNumbers();
        if (_episodeNumbers.isNotEmpty && !_episodeNumbers.contains(_ep)) {
          _ep = _episodeNumbers.first;
        }
        // 详情就绪后再创建 PageController，用 initialPage 无动画定位到当前集
        _pageController ??= PageController(initialPage: _pageIndexFor(_ep));
        // 首次进入该集即写入本地观看历史（幂等 upsert，不阻塞播放）
        _recordLocalHistory(widget.id, _ep, 0);
        if (mounted) setState(() {});
      }
      if (_ep != wantedEp) {
        wantedEp = _ep;
        playbackTask = _tryPlayback(widget.id, wantedEp);
      }
      // 预取后续 1~2 集（同作品选集列表）；媒体缓存仅 Wi-Fi 下写入
      _prefetchUpcomingEpisodes();
      final playback = await playbackTask;
      if (!mounted || token != _loadToken) return;
      if (playback.error != null) {
        Error.throwWithStackTrace(playback.error!, playback.stack!);
      }
      final info = playback.info!;
      if (info.url.isEmpty) {
        throw StateError('Playback url is empty');
      }
      // 读取本地观看进度：同一集才续播（位置 > 1 秒）
      final saved = _cache.progressOf(widget.id);
      if (saved != null && saved.ep == _ep && saved.positionMs > 1000) {
        _pendingResume = Duration(milliseconds: saved.positionMs);
      }
      setState(() {
        _loading = false;
        _error = null;
        _position = Duration.zero;
        _duration = Duration.zero;
      });
      await _startPlay(info.url, token);
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      _cancelAutoHide();
      setState(() {
        _loading = false;
        _error = e.toString();
        _showControls = true;
      });
      unawaited(_syncPlaybackSystemUi());
    }
  }

  Future<void> _startPlay(String url, int token) async {
    if (!mounted || token != _loadToken) return;
    try {
      await _player.init();
      if (!mounted || token != _loadToken) return;
      // Wi-Fi 下经本地 HLS 缓存代理取流（命中预取分片），失败/非 Wi-Fi 回退直连
      final playUrl = await _mediaPrefetch.playbackUrl(url);
      if (!mounted || token != _loadToken) return;
      await _player.play(playUrl);
      if (!mounted || token != _loadToken) return;
      _completionHandled = false;
      if (mounted) setState(() => _videoReady = true);
      // 换源后重新应用页面上选择的倍速
      await _player.setSpeed(_speedBoost ? _boostSpeed : _speed);
      // 应用本地续播进度（等待时长可用后 seek）
      await _applyPendingResume(token);
      unawaited(_syncPipState());
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      _cancelAutoHide();
      setState(() {
        _loading = false;
        _error = e.toString();
        _showControls = true;
      });
      unawaited(_syncPlaybackSystemUi());
    }
  }

  void _retry() {
    _load(forceDetail: _detail == null);
  }

  /// 详情接口只返回 author.id/name，头像从 /api/users/{uid} 异步补齐。
  Future<void> _loadAuthorAvatar(int uid, int token) async {
    try {
      final profile = await _feed.authorFor('$uid');
      final avatar = profile.avatar?.trim() ?? '';
      if (!mounted || token != _loadToken || avatar.isEmpty) return;
      final detail = _detail;
      if (detail == null || detail.authorId != uid) return;
      setState(() => _detail = detail.copyWith(authorAvatar: avatar));
    } catch (_) {
      // 头像失败不影响作者主页入口
    }
  }

  /// 由详情构建可播放的集数列表（优先 episodes 的 epNum，其次 1..episodeCount）
  void _rebuildEpisodeNumbers() {
    final episodes = _detail?.episodes ?? const <EpisodeItem>[];
    if (episodes.isNotEmpty) {
      final playable = episodes
          .where((e) => !e.locked)
          .map((e) => e.epNum)
          .toList();
      if (playable.isNotEmpty) {
        _episodeNumbers = playable;
        return;
      }
    }
    final total = _detail?.episodeCount ?? 0;
    _episodeNumbers = total > 0
        ? List<int>.generate(total, (i) => i + 1)
        : const [];
    _textureIndex = _pageIndexFor(_ep);
    _textureFrameReady = _firstFrameReady;
  }

  int _pageIndexFor(int ep) {
    final index = _episodeNumbers.indexOf(ep);
    return index >= 0 ? index : 0;
  }

  /// PageView 上下滑动切集
  void _onPageChanged(int index) {
    if (index < 0 || index >= _episodeNumbers.length) return;
    final ep = _episodeNumbers[index];
    if (ep == _ep) return;
    _switchEpisode(ep, fromPageView: true);
  }

  /// 切到指定集并重新加载播放地址
  void _switchEpisode(int epNum, {bool fromPageView = false}) {
    if (epNum < 1) return;
    if (_episodeNumbers.isNotEmpty && !_episodeNumbers.contains(epNum)) return;
    if (epNum == _ep && _error == null) return;
    // 切换前保存当前集进度
    _persistProgress(force: true);
    _loadToken++;
    _cancelAutoHide();
    _cancelSeekHint();
    if (_speedBoost) {
      _speedBoost = false;
      unawaited(_player.setSpeed(_speed));
    }
    _pendingResume = null;
    _resumeResolved = false;
    _videoReady = false;
    _firstFrameReady = false;
    setState(() {
      _ep = epNum;
      _loading = true;
      _error = null;
      _showControls = true;
      _position = Duration.zero;
      _duration = Duration.zero;
      _buffering = false;
      _seekHint = null;
    });
    unawaited(_syncPlaybackSystemUi());
    // 非 PageView 手势触发的切集（自动连播 / 按钮 / 选集）同步滑动 PageView
    if (!fromPageView) {
      final controller = _pageController;
      if (controller != null && controller.hasClients) {
        controller.animateToPage(
          _pageIndexFor(epNum),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    }
    _load();
  }

  int? _adjacentEpisode(int delta) {
    if (_episodeNumbers.isEmpty) return null;
    final index = _episodeNumbers.indexOf(_ep);
    if (index < 0) return null;
    final target = index + delta;
    if (target < 0 || target >= _episodeNumbers.length) return null;
    return _episodeNumbers[target];
  }

  /// 预取后续 1~2 集（同一作品的选集列表）：
  /// 详情互动计数/评论首页/作者/播放地址/封面始终预取；视频媒体仅 Wi-Fi 下
  /// 由 [MediaPrefetchService] 写入本地缓存。
  ///
  /// 取消条件用 [_prefetchStillWanted] 而非全局 epoch：切到下一集后，原本
  /// 预取的「下一集」仍在窗口内，不会被切集动作中断。
  void _prefetchUpcomingEpisodes({int basePriority = 1}) {
    final videoId = widget.id;
    final cover = _detail?.cover ?? '';
    for (final delta in const [1, 2]) {
      final ep = _adjacentEpisode(delta);
      if (ep == null) continue;
      final priority = basePriority + delta - 1;
      unawaited(
        _mediaPrefetch.prefetchVideo(
          videoId: videoId,
          ep: ep,
          coverUrl: cover,
          resolveCover: _config.resolveCover,
          priority: priority,
          shouldContinue: () => _prefetchStillWanted(videoId, ep),
        ),
      );
    }
  }

  /// 该集是否仍在预取窗口内（同一作品且为当前集或后续 1~2 集）。
  bool _prefetchStillWanted(String videoId, int ep) {
    if (!mounted || videoId != widget.id) return false;
    if (ep == _ep) return true;
    return ep == _adjacentEpisode(1) || ep == _adjacentEpisode(2);
  }

  /// 片尾前 5 秒触发一次后续 1~2 集的预加载。
  void _maybePrefetchNearEnd(Duration pos) {
    if (!mounted || _loading || _error != null || !_videoReady) return;
    final dur = _duration;
    if (dur <= Duration.zero || pos <= Duration.zero) return;
    final remaining = dur - pos;
    if (remaining > const Duration(seconds: 5) || remaining <= Duration.zero) {
      return;
    }
    final key = '${widget.id}:$_ep';
    if (!_nearEndPrefetch.add(key)) return;
    if (_nearEndPrefetch.length > 16) {
      _nearEndPrefetch.remove(_nearEndPrefetch.first);
    }
    _prefetchUpcomingEpisodes(basePriority: 0);
  }

  void _onCompleted(bool completed) {
    if (!completed || !mounted) return;
    if (!_videoReady || _loading || _error != null || _completionHandled) {
      return;
    }
    _completionHandled = true;
    // 立即把「已看完」落盘，避免切集/自动连播前进度回调覆盖状态
    _recordLocalHistory(
      widget.id,
      _ep,
      _duration.inMilliseconds,
      finished: true,
    );
    if (!_store.autoPlayNext) {
      // 自动连播已关闭：停在末尾并展示控制层
      _cancelAutoHide();
      _setControlsVisible(true);
      return;
    }
    final next = _adjacentEpisode(1);
    if (next != null) {
      _switchEpisode(next);
    } else {
      // 没有下一集：停留在最后，展示控制层让用户重播/选集
      _cancelAutoHide();
      _setControlsVisible(true);
    }
  }

  // ---------------------------------------------------------------------------
  // 播放状态与控制层显隐
  // ---------------------------------------------------------------------------

  void _onPlayingChanged(bool playing) {
    if (!mounted) return;
    if (_playing != playing) {
      setState(() => _playing = playing);
    }
    if (playing) {
      if (_showControls) _scheduleAutoHide();
    } else {
      _cancelAutoHide();
      _persistProgress(force: true);
      if (!_showControls) {
        _setControlsVisible(true);
      }
    }
    unawaited(_syncPipState());
  }

  void _onBufferingChanged(bool buffering) {
    if (!mounted || _buffering == buffering) return;
    setState(() => _buffering = buffering);
  }

  void _onPositionChanged(Duration position) {
    // 拖拽期间忽略播放器回传，避免进度条被旧位置反复拉回而难以精确定位。
    if (_draggingSlider) return;
    _position = position;
    // 片尾前 5 秒触发一次后续 1~2 集预加载（不受进度保存节流影响）
    _maybePrefetchNearEnd(position);
    _persistProgress();
    if (mounted && _showControls) {
      setState(() {});
    }
  }

  // ---------------------------------------------------------------------------
  // 播放进度：记录与续播
  // ---------------------------------------------------------------------------

  /// 节流写入当前观看进度（同一作品只保留最近一集与位置）
  void _persistProgress({bool force = false, String? videoId, int? ep}) {
    if (!_resumeResolved) return;
    final pos = _position;
    if (pos <= Duration.zero) return;
    if (!force) {
      final now = DateTime.now();
      if (now.difference(_lastPersistAt) < const Duration(seconds: 2)) {
        return;
      }
      _lastPersistAt = now;
    }
    final id = videoId ?? widget.id;
    final currentEp = ep ?? _ep;
    unawaited(_cache.saveProgress(id, currentEp, pos.inMilliseconds));
    _recordLocalHistory(
      id,
      currentEp,
      pos.inMilliseconds,
      finished: _completionHandled ? true : false,
    );
  }

  /// 观看历史写入本地 SQLite（fire-and-forget，绝不阻塞播放）
  void _recordLocalHistory(
    String videoId,
    int ep,
    int positionMs, {
    bool? finished,
  }) {
    final detail = _detail;
    unawaited(() async {
      try {
        await GetIt.I<LocalLibraryRepository>().recordHistory(
          videoId: videoId,
          ep: ep < 1 ? 1 : ep,
          positionMs: positionMs,
          title: detail?.title,
          cover: detail?.cover,
          score: detail?.score,
          episodeCount: detail?.episodeCount,
          categoryName: detail?.cateId,
          authorId: detail?.authorId,
          authorName: detail?.authorName,
          authorAvatar: detail?.authorAvatar,
          tags: detail?.tags,
          finished: finished,
        );
      } catch (_) {}
    }());
  }

  /// 应用续播位置：等待时长可用（最多 3 秒）后 seek；上次在片尾附近则从头播放
  Future<void> _applyPendingResume(int token) async {
    final target = _pendingResume;
    if (target == null) {
      if (mounted && token == _loadToken) _resumeResolved = true;
      return;
    }
    Duration? duration;
    for (var i = 0; i < 30; i++) {
      final d = _player.duration;
      if (d > Duration.zero) {
        duration = d;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!mounted || token != _loadToken) return;
    }
    if (!mounted || token != _loadToken) return;
    if (_pendingResume == null) return;
    _pendingResume = null;
    final nearEnd =
        duration != null && target >= duration - const Duration(seconds: 2);
    try {
      await _player.seek(nearEnd ? Duration.zero : target);
    } catch (_) {
      // 起播初期 seek 失败时忽略，从头播放
    }
    if (!mounted || token != _loadToken) return;
    _resumeResolved = true;
    if (!nearEnd) {
      setState(() => _position = target);
    }
  }

  void _onDurationChanged(Duration duration) {
    _duration = duration;
    if (mounted && _showControls) {
      setState(() {});
    }
  }

  /// 由 [HgVideoView] 在当前媒体真实首帧渲染完成后回调。
  void _onVideoFirstFrame() {
    if (!mounted || _firstFrameReady) return;
    setState(() {
      _firstFrameReady = true;
      _textureFrameReady = true;
    });
  }

  void _scheduleAutoHide() {
    _cancelAutoHide();
    if (!_playing || _loading || _error != null || !_showControls) return;
    _hideTimer = Timer(_autoHideDelay, () {
      if (!mounted || !_playing || _draggingSlider) return;
      _setControlsVisible(false);
    });
  }

  void _cancelAutoHide() {
    _hideTimer?.cancel();
    _hideTimer = null;
  }

  /// 控制按钮操作后重置自动隐藏计时
  void _bumpControls() {
    if (!_showControls) return;
    _scheduleAutoHide();
  }

  void _setControlsVisible(bool visible) {
    if (!mounted) return;
    if (_showControls != visible) {
      setState(() => _showControls = visible);
    }
    unawaited(_syncPlaybackSystemUi());
  }

  Future<void> _syncPlaybackSystemUi() => AppSystemUi.applyPlaybackOrientation(
    _landscape,
    controlsVisible: _showControls,
  );

  Future<void> _togglePlay() async {
    if (_player.isPlaying) {
      await _player.pause();
    } else {
      final d = _player.duration;
      final p = _player.position;
      if (d > Duration.zero && p >= d - const Duration(milliseconds: 500)) {
        await _player.seek(Duration.zero);
      }
      await _player.playOrPause();
    }
    _bumpControls();
  }

  /// 单击：切换控制层显隐（可见时收起，隐藏时唤出并重置自动隐藏）。
  /// 播放/暂停交给控制层内的中央按钮与底部按钮，避免与显隐语义冲突。
  void _onScreenTap() {
    if (_showControls) {
      _cancelAutoHide();
      _setControlsVisible(false);
    } else {
      _setControlsVisible(true);
      _bumpControls();
    }
  }

  /// 双击：画面左半区快退 10 秒、右半区快进 10 秒（与长按倍速、刷剧页约定一致）。
  void _onDoubleTap() {
    if (_error != null || _loading || !_firstFrameReady || _draggingSlider) {
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final dx = _doubleTapPosition?.dx ?? width / 2;
    final seconds = dx < width / 2 ? -10 : 10;
    unawaited(HapticFeedback.selectionClick());
    _seekBy(seconds);
    _showSeekHint(seconds);
  }

  void _showSeekHint(int seconds) {
    _seekHintTimer?.cancel();
    final label = seconds > 0 ? '+${seconds}s' : '${seconds}s';
    if (mounted) setState(() => _seekHint = label);
    _seekHintTimer = Timer(const Duration(milliseconds: 700), () {
      _seekHintTimer = null;
      if (mounted && _seekHint != null) {
        setState(() => _seekHint = null);
      }
    });
  }

  void _cancelSeekHint() {
    _seekHintTimer?.cancel();
    _seekHintTimer = null;
  }

  /// 长按临时倍速（与刷剧页手势一致），松手恢复页面所选 [_speed]。
  void _onLongPressStart(LongPressStartDetails details) {
    if (_error != null || _loading || _speedBoost) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _speedBoost = true);
    unawaited(_player.setSpeed(_boostSpeed));
    _bumpControls();
  }

  void _endSpeedBoost() {
    if (!_speedBoost) return;
    if (mounted) {
      setState(() => _speedBoost = false);
    } else {
      _speedBoost = false;
    }
    unawaited(_player.setSpeed(_speed));
    _bumpControls();
  }

  void _seekBy(int seconds) {
    if (_draggingSlider) return;
    final current = _player.position;
    final total = _player.duration;
    var target = current + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (total > Duration.zero && target > total) target = total;
    unawaited(_player.seek(target));
    if (mounted) {
      setState(() => _position = target);
    }
    _persistProgress(force: true);
    _bumpControls();
  }

  void _onSliderChangeStart(double valueMs) {
    _draggingSlider = true;
    _cancelAutoHide();
    if (mounted) {
      setState(() => _position = Duration(milliseconds: valueMs.round()));
    }
  }

  void _onSliderChanged(double valueMs) {
    if (mounted) {
      final target = Duration(milliseconds: valueMs.round());
      setState(() => _position = target);
    }
  }

  Future<void> _onSliderChangeEnd(double valueMs) async {
    final target = Duration(milliseconds: valueMs.round());
    if (mounted) {
      setState(() => _position = target);
    }
    try {
      // seek 必须有超时与错误兜底：若底层卡住，_draggingSlider 会永久为 true，
      // 之后所有位置回调都被丢弃，进度条与画面长期停在拖动值。
      await _player.seek(target).timeout(const Duration(seconds: 2));
    } on TimeoutException {
      _syncPositionFromPlayer();
    } catch (_) {
      _syncPositionFromPlayer();
    } finally {
      _draggingSlider = false;
    }
    if (!mounted) return;
    _persistProgress(force: true);
    _bumpControls();
  }

  void _syncPositionFromPlayer() {
    if (!mounted) return;
    setState(() => _position = _player.position);
  }

  void _setSpeed(double speed) {
    setState(() {
      _speed = speed;
      _speedBoost = false;
    });
    unawaited(_player.setSpeed(speed));
    _bumpControls();
  }

  void _enterImmersiveMode() {
    unawaited(_syncPlaybackSystemUi());
  }

  void _restoreSystemUi() {
    AppSystemUi.restoreEdgeToEdge(
      portrait: !_landscape,
      controlsVisible: _showControls,
    );
  }

  // ---------------------------------------------------------------------------
  // 后台悬浮窗（Android PiP）
  // ---------------------------------------------------------------------------

  /// 同步「设置开关 + 正在播放 + 首帧已出」到原生层，控制自动进入 PiP，
  /// 并刷新悬浮窗按钮图标（暂停/继续）与画面宽高比。
  Future<void> _syncPipState() async {
    if (!mounted) return;
    final eligible =
        _store.backgroundPip &&
        _videoReady &&
        _playing &&
        _error == null &&
        !_closePlaybackOnPipExit;
    await PipService.instance.setPipEnabled(
      enabled: eligible,
      playing: _playing,
      aspectWidth: _landscape ? 16 : 9,
      aspectHeight: _landscape ? 9 : 16,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (!mounted) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (_closePlaybackOnPipExit) {
          _closePlaybackOnPipExit = false;
          _persistProgress(force: true);
          unawaited(_player.pause());
          context.router.maybePop();
          return;
        }
        unawaited(_syncPipState());
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _persistProgress(force: true);
        if (_pipActive || PipService.instance.inPip) return;
        if (_store.backgroundPip && _videoReady && _playing && _error == null) {
          // 兜底：原生 onUserLeaveHint / autoEnterEnabled 尚未完成时主动进入
          unawaited(_enterBackgroundPip());
        } else {
          // 未开启悬浮窗播放：切后台暂停，避免后台继续出声
          unawaited(_player.pause());
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _enterBackgroundPip() async {
    if (!mounted || _pipActive || !_store.backgroundPip) return;
    if (!_videoReady || !_playing || _error != null) return;
    await PipService.instance.enterPip();
  }

  void _onPipModeChanged(bool active) {
    if (!mounted || _pipActive == active) return;
    setState(() => _pipActive = active);
    if (!active && _closePlaybackOnPipExit) {
      _closePlaybackOnPipExit = false;
      _persistProgress(force: true);
      unawaited(_player.pause());
      context.router.maybePop();
      return;
    }
    if (active) {
      _cancelAutoHide();
    } else {
      _bumpControls();
    }
    unawaited(_syncPipState());
  }

  Future<void> _onPipAction(PipAction action) async {
    if (!mounted) return;
    switch (action) {
      case PipAction.pause:
        await _player.pause();
      case PipAction.play:
        if (_videoReady && _error == null) {
          await _player.resume();
        }
      case PipAction.returnToApp:
        // 「回到应用继续播放」：若悬浮窗内暂停过则恢复播放
        if (_videoReady && _error == null && !_player.isPlaying) {
          await _player.resume();
        }
        await PipService.instance.exitPip();
      case PipAction.close:
        _closePlayback();
    }
    unawaited(_syncPipState());
  }

  void _closePlayback() {
    _persistProgress(force: true);
    unawaited(_player.pause());
    if (_pipActive || PipService.instance.inPip) {
      _closePlaybackOnPipExit = true;
      unawaited(PipService.instance.exitPip());
    } else if (mounted) {
      context.router.maybePop();
    }
  }

  void _onAppStopped() {
    if (!mounted || _pipActive || PipService.instance.inPip) return;
    _persistProgress(force: true);
    unawaited(_player.pause());
    unawaited(_syncPipState());
  }

  // ---------------------------------------------------------------------------
  // 横竖屏切换
  // ---------------------------------------------------------------------------

  Future<void> _toggleOrientation() => _applyOrientation(!_landscape);

  Future<void> _applyOrientation(bool landscape) async {
    if (!_store.followPhoneRotation) return;
    if (_landscape == landscape) return;
    _cancelAutoHide();
    setState(() {
      _landscape = landscape;
      // 横竖屏切换时先展示一次控制层（播放中由 _bumpControls 在 3 秒后自动收起），
      // 避免旋转后面对无任何控件的全屏画面不知如何操作。
      _showControls = true;
    });
    unawaited(_syncPlaybackSystemUi());
    if (landscape) {
      await AppSystemUi.lockLandscape();
    } else {
      await AppSystemUi.lockPortrait();
    }
    if (!mounted) return;
    await _syncPlaybackSystemUi();
    if (!mounted) return;
    unawaited(_syncPipState());
    _bumpControls();
  }

  /// 返回操作：横屏时先退回竖屏，再次返回才离开播放页
  void _handleBack() {
    if (_landscape) {
      unawaited(_applyOrientation(false));
    } else {
      context.router.maybePop();
    }
  }

  /// 键盘快捷键：方向键（← → ↑ ↓）切换横竖屏
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (!_store.followPhoneRotation) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final isArrow =
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown;
    if (!isArrow) return KeyEventResult.ignored;
    unawaited(_toggleOrientation());
    return KeyEventResult.handled;
  }

  // ---------------------------------------------------------------------------
  // 选集
  // ---------------------------------------------------------------------------

  Future<void> _openEpisodeSheet() async {
    _bumpControls();
    final episodes = _detail?.episodes ?? const <EpisodeItem>[];
    final total = episodes.isNotEmpty
        ? episodes.length
        : (_detail?.episodeCount ?? 0);
    if (total <= 0) return;
    final items = episodes.isNotEmpty
        ? episodes
        : List<EpisodeItem>.generate(total, (i) => EpisodeItem(epNum: i + 1));
    _cancelAutoHide();
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF16171A),
      isScrollControlled: true,
      builder: (sheetContext) {
        final t = Translations.of(sheetContext);
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.55,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.detail.episodes,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: GridView.builder(
                      shrinkWrap: true,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            childAspectRatio: 1.8,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final ep = items[i];
                        final selected = ep.epNum == _ep;
                        final locked = ep.locked;
                        return Material(
                          color: selected
                              ? const Color(0xFFFF4A3D)
                              : const Color(0xFF24272E),
                          borderRadius: BorderRadius.circular(10),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: locked
                                ? null
                                : () =>
                                      Navigator.of(sheetContext).pop(ep.epNum),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (locked) ...[
                                    const Icon(
                                      Icons.lock,
                                      size: 12,
                                      color: Colors.white38,
                                    ),
                                    const SizedBox(width: 2),
                                  ],
                                  Text(
                                    '${ep.epNum}',
                                    style: TextStyle(
                                      color: locked
                                          ? Colors.white38
                                          : Colors.white,
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    // 弹层关闭后把焦点还给页面，保证方向键快捷键继续可用
    _keyFocus.requestFocus();
    if (picked != null && picked != _ep) {
      _switchEpisode(picked);
    } else {
      _bumpControls();
    }
  }

  /// 评论弹窗：打开期间暂停控制栏自动隐藏，关闭后恢复键盘焦点
  Future<void> _openCommentSheet() async {
    _cancelAutoHide();
    await showCommentSheet(context, videoId: widget.id, ep: _ep);
    if (!mounted) return;
    _keyFocus.requestFocus();
    _bumpControls();
  }

  /// 右侧竖向互动栏：与视频同位移，随上下滑动切换；位于右侧靠边、中心略偏下。
  Widget _buildInteractionOverlay() {
    final detail = _detail;
    if (detail == null) return const SizedBox.shrink();
    return Positioned(
      left: 0,
      right: 14,
      top: 0,
      bottom: 110,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(top: 64),
          child: InteractionBar(
            key: ValueKey('${widget.id}-$_ep'),
            videoId: widget.id,
            ep: _ep,
            initialLiked: _detailBool(const ['liked', 'is_liked']),
            initialCollected: _detailBool(const ['collected', 'is_collected']),
            likeCount: detail.like,
            collectCount: detail.collect,
            commentCount: detail.commentCount,
            authorId: detail.authorId,
            authorName: detail.authorName,
            authorAvatar: detail.authorAvatar,
            title: detail.title,
            cover: detail.cover,
            score: detail.score,
            episodeCount: detail.episodeCount,
            categoryName: detail.cateId,
            tags: detail.tags,
            dark: true,
            compact: true,
            vertical: true,
            showRating: false,
            onAction: _bumpControls,
            onCommentTap: () => unawaited(_openCommentSheet()),
          ),
        ),
      ),
    );
  }

  bool _detailBool(List<String> keys) {
    final detail = _detail;
    if (detail == null) return false;
    final json = detail.toJson();
    final state = json['interaction'] is Map
        ? Map<String, dynamic>.from(json['interaction'] as Map)
        : json;
    for (final key in keys) {
      final v = state[key];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String && (v == '1' || v.toLowerCase() == 'true')) return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    // 悬浮窗模式只保留视频画面，控制由系统 PiP 窗口按钮提供
    final showChrome = !_pipActive;
    final gesturesEnabled =
        showChrome && _error == null && !_loading && _firstFrameReady;

    return PopScope(
      canPop: !_landscape,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _landscape) _handleBack();
      },
      child: Focus(
        focusNode: _keyFocus,
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: gesturesEnabled ? _onScreenTap : null,
            onDoubleTapDown: gesturesEnabled
                ? (details) => _doubleTapPosition = details.localPosition
                : null,
            onDoubleTap: gesturesEnabled ? _onDoubleTap : null,
            onLongPressStart: gesturesEnabled ? _onLongPressStart : null,
            onLongPressEnd: gesturesEnabled ? (_) => _endSpeedBoost() : null,
            onLongPressCancel: gesturesEnabled ? _endSpeedBoost : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 视频画面与播放器控制层均绑定在每个选集 item 内，随
                // PageView 滑动按需创建/销毁，封面状态不再由全局浮层控制。
                if (_pageController != null && _episodeNumbers.isNotEmpty)
                  NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollEndNotification) {
                        final target = _pageIndexFor(_ep);
                        if (_textureIndex != target) {
                          setState(() {
                            _textureIndex = target;
                            _textureFrameReady = _firstFrameReady;
                          });
                        }
                      }
                      return false;
                    },
                    child: PageView.builder(
                      controller: _pageController,
                      scrollDirection: Axis.vertical,
                      onPageChanged: _onPageChanged,
                      itemCount: _episodeNumbers.length,
                      itemBuilder: (context, index) => _buildEpisodePage(index),
                    ),
                  )
                else
                  // 详情未加载完成时的封面 poster
                  CoverImage(
                    url: _config.resolveCover(_detail?.cover ?? ''),
                    fit: BoxFit.cover,
                    useOldImageOnUrlChange: false,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 每一集 item：封面、视频画面与控制层随列表滑动动态绑定。
  /// 当前集真实首帧已渲染并进入播放后移除封面，改用纯黑底色避免
  /// contain 留边/透明区域持续看到封面；其余选集页仍保留封面供滑动过渡。
  Widget _buildEpisodePage(int index) {
    final t = Translations.of(context);
    // 悬浮窗模式只保留视频画面，控制由系统 PiP 窗口按钮提供
    final showChrome = !_pipActive;
    final isCurrent = index == _pageIndexFor(_ep);
    final isTextureItem = index == _textureIndex;
    final showCover =
        !isTextureItem ||
        !(_videoReady && !_loading && _error == null && _textureFrameReady);
    final totalMs = _duration.inMilliseconds;
    final posMs = _position.inMilliseconds
        .clamp(0, totalMs > 0 ? totalMs : 0)
        .toDouble();
    final sliderMax = totalMs > 0 ? totalMs.toDouble() : 1.0;
    final prevEp = _adjacentEpisode(-1);
    final nextEp = _adjacentEpisode(1);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (MediaQuery.sizeOf(context).width * dpr)
        .clamp(360.0, 1080.0)
        .toInt();

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: showCover
              ? CoverImage(
                  url: _config.resolveCover(_detail?.cover ?? ''),
                  fit: BoxFit.cover,
                  memCacheWidth: cacheWidth,
                  useOldImageOnUrlChange: false,
                )
              : const ColoredBox(color: Colors.black),
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0x33000000),
                ],
                stops: [0.0, 0.35, 1.0],
              ),
            ),
          ),
        ),
        // 视频播放画面与持有纹理的 item 绑定：切集/滑动时随 item 动态创建与释放
        if (isTextureItem)
          IgnorePointer(
            child: HgVideoView(
              service: _player,
              fit: BoxFit.contain,
              mediaKey: _textureIndex,
              onFirstFrame: _onVideoFirstFrame,
            ),
          ),
        if (isCurrent && showChrome && _error != null)
          _buildErrorOverlay(t)
        else if (isCurrent && showChrome && (_loading || !_firstFrameReady))
          const Center(child: CircularProgressIndicator(color: Colors.white)),
        // 首帧之后的播放中缓冲：只展示轻量指示器，控制层仍可交互
        if (isCurrent &&
            showChrome &&
            _error == null &&
            !_loading &&
            _firstFrameReady &&
            _buffering)
          const IgnorePointer(
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        if (isCurrent && showChrome && _firstFrameReady && _detail != null)
          _buildInteractionOverlay(),
        // 控制层可见时的中央播放/暂停按钮：单击语义改为显隐控制层后，
        // 用户仍需要明确的暂停/播放入口。
        if (isCurrent &&
            showChrome &&
            _error == null &&
            !_loading &&
            _firstFrameReady &&
            !_buffering &&
            !_speedBoost &&
            _showControls)
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(_togglePlay()),
              child: Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Color(0x66000000),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
          ),
        if (isCurrent &&
            showChrome &&
            _error == null &&
            !_loading &&
            _firstFrameReady &&
            _speedBoost)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x99000000),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.fast_forward_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${t.player.speed} ${_boostSpeed.toStringAsFixed(1)}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (isCurrent &&
            showChrome &&
            _error == null &&
            !_loading &&
            _firstFrameReady &&
            _showControls) ...[
          _buildTopBar(context, t),
          _buildBottomBar(
            context,
            t,
            prevEp: prevEp,
            nextEp: nextEp,
            posMs: posMs,
            sliderMax: sliderMax,
            hasDuration: totalMs > 0,
          ),
        ],
        // 双击快进/快退的即时反馈
        if (isCurrent && showChrome && _seekHint != null)
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x99000000),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(
                      _seekHint!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTopBar(BuildContext context, Translations t) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 12),
            child: Row(
              children: [
                IconButton(
                  color: Colors.white,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _handleBack,
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _detail?.title ?? widget.id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '第 $_ep 集',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorOverlay(Translations t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.white54),
            const SizedBox(height: 12),
            Text(
              _error ?? t.common.error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _retry, child: Text(t.player.retry)),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    Translations t, {
    required int? prevEp,
    required int? nextEp,
    required double posMs,
    required double sliderMax,
    required bool hasDuration,
  }) {
    const timeStyle = TextStyle(color: Colors.white, fontSize: 12);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.black87, Colors.transparent],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, _landscape ? 14 : 20, 12, 4),
            child: _buildBottomBarContent(
              context,
              t,
              prevEp: prevEp,
              nextEp: nextEp,
              posMs: posMs,
              sliderMax: sliderMax,
              hasDuration: hasDuration,
              timeStyle: timeStyle,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBarContent(
    BuildContext context,
    Translations t, {
    required int? prevEp,
    required int? nextEp,
    required double posMs,
    required double sliderMax,
    required bool hasDuration,
    required TextStyle timeStyle,
  }) {
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 2,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
      ),
      child: Slider(
        value: hasDuration ? posMs.clamp(0.0, sliderMax).toDouble() : 0,
        max: sliderMax,
        activeColor: const Color(0xFFFF4A3D),
        inactiveColor: Colors.white24,
        // 扩大可触控范围并保持连续值；拖拽期间完全由本地位置驱动，松手精确 seek。
        padding: const EdgeInsets.symmetric(horizontal: 8),
        onChangeStart: hasDuration ? _onSliderChangeStart : null,
        onChanged: hasDuration ? _onSliderChanged : null,
        onChangeEnd: hasDuration ? _onSliderChangeEnd : null,
      ),
    );
    final prevBtn = IconButton(
      color: Colors.white,
      disabledColor: Colors.white24,
      tooltip: t.player.prev,
      icon: const Icon(Icons.skip_previous),
      onPressed: prevEp == null ? null : () => _switchEpisode(prevEp),
    );
    final nextBtn = IconButton(
      color: Colors.white,
      disabledColor: Colors.white24,
      tooltip: t.player.next,
      icon: const Icon(Icons.skip_next),
      onPressed: nextEp == null ? null : () => _switchEpisode(nextEp),
    );
    final rewindBtn = IconButton(
      color: Colors.white,
      icon: const Icon(Icons.replay_10),
      onPressed: () => _seekBy(-10),
    );
    final forwardBtn = IconButton(
      color: Colors.white,
      icon: const Icon(Icons.forward_10),
      onPressed: () => _seekBy(10),
    );
    final episodesBtn = TextButton.icon(
      onPressed: _openEpisodeSheet,
      style: TextButton.styleFrom(foregroundColor: Colors.white),
      icon: const Icon(Icons.playlist_play),
      label: Text(t.detail.episodes),
    );
    final speedBtn = PopupMenuButton<double>(
      tooltip: t.player.speed,
      color: const Color(0xFF1C1F24),
      initialValue: _speed,
      onSelected: _setSpeed,
      itemBuilder: (context) => HgApiConfig.playbackSpeeds
          .map(
            (s) => PopupMenuItem<double>(
              value: s,
              child: Text(
                '${s}x',
                style: TextStyle(
                  color: s == _speed ? Colors.white : Colors.white70,
                ),
              ),
            ),
          )
          .toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.speed, color: Colors.white, size: 18),
            const SizedBox(width: 4),
            Text(
              '${_speed}x',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
        ),
      ),
    );
    if (_landscape) {
      // 横屏：单行紧凑控制栏，减少对画面的遮挡
      return Row(
        children: [
          rewindBtn,
          forwardBtn,
          prevBtn,
          nextBtn,
          episodesBtn,
          Text(_formatDuration(_position), style: timeStyle),
          Expanded(child: slider),
          Text(_formatDuration(_duration), style: timeStyle),
          const SizedBox(width: 4),
          speedBtn,
        ],
      );
    }

    // 竖屏：进度条 + 功能按钮两行
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(_formatDuration(_position), style: timeStyle),
            Expanded(child: slider),
            Text(_formatDuration(_duration), style: timeStyle),
          ],
        ),
        Row(
          children: [
            rewindBtn,
            forwardBtn,
            prevBtn,
            nextBtn,
            episodesBtn,
            const Spacer(),
            speedBtn,
          ],
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    final total = d.inSeconds;
    if (total < 0) return '0:00';
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    final sec = s.toString().padLeft(2, '0');
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:$sec';
    }
    return '$m:$sec';
  }

  @override
  void dispose() {
    _loadToken++;
    _nearEndPrefetch.clear();
    _cancelAutoHide();
    _cancelSeekHint();
    // 退出前落盘当前观看进度，并恢复屏幕方向策略
    _persistProgress(force: true);
    _completedSub?.cancel();
    _playingSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _bufferingSub?.cancel();
    _pipModeSub?.cancel();
    _pipActionSub?.cancel();
    _appStoppedSub?.cancel();
    if (_speedBoost) {
      _speedBoost = false;
      unawaited(_player.setSpeed(_speed));
    }
    WidgetsBinding.instance.removeObserver(this);
    unawaited(
      PipService.instance.setPipEnabled(enabled: false, playing: false),
    );
    if (PipService.instance.inPip) {
      unawaited(PipService.instance.exitPip());
    }
    _pageController?.dispose();
    _player.pause();
    unawaited(AppSystemUi.applyRotationPreference(_store.followPhoneRotation));
    _restoreSystemUi();
    _keyFocus.dispose();
    super.dispose();
  }
}
