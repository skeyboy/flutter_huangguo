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
import 'episode_drawer.dart';
import 'player_widgets.dart';
import 'short_drama_page_physics.dart';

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

/// 横屏画面上下滑调节的目标
enum _AdjustMode { none, brightness, volume }

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  static const Duration _autoHideDelay = Duration(seconds: 3);

  /// 长按倍速的固定倍率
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
  bool _buffering = false;
  String? _error;
  bool _completionHandled = false;

  /// 横屏状态（false = 竖屏刷短剧布局，true = 横屏剧集播放布局）
  bool _landscape = false;
  bool _orientationInitialized = false;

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

  /// 锁屏：屏蔽所有手势与控制栏，仅保留单击唤出「点击解锁」
  bool _locked = false;
  bool _unlockHint = false;
  Timer? _unlockHintTimer;

  /// 长按 2× 倍速进行中
  bool _boostActive = false;

  /// 亮度（1 = 原始亮度，通过黑色遮罩降暗，不改系统设置）与音量（0~1）
  double _brightness = 1.0;
  double _volume = 1.0;
  _AdjustMode _adjustMode = _AdjustMode.none;
  Timer? _adjustHideTimer;

  /// 双击快进/快退反馈
  Offset? _lastTapPos;
  bool? _seekFlashLeft;
  int _seekFlashSeconds = 10;
  int _seekFlashNonce = 0;
  Timer? _seekFlashTimer;

  /// 横屏整屏横向拖动 seek（横滑超过阈值才激活，防误触）
  bool _seekDragArmed = false;
  bool _seekDragActive = false;
  double _seekDragStartMs = 0;
  double _seekDragDelta = 0;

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

  bool get _gesturesEnabled =>
      !_pipActive && _error == null && !_loading && _firstFrameReady;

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
    // 只在首次进入或方向真正变化时应用一次「展示控制层 + 启动自动隐藏计时」，
    // 避免旋转/依赖变化（如主题、媒体查询刷新）后控制层行为不一致。
    if (_orientationInitialized && _landscape == landscape) return;
    _orientationInitialized = true;
    _cancelAutoHide();
    setState(() {
      _landscape = landscape;
      // 横屏进入不再默认隐藏：先展示一次控制层（播放中由 _bumpControls 在
      // 3 秒后自动收起），避免旋转后面对无任何控件的全屏画面不知如何操作。
      _showControls = true;
      _locked = false;
      _unlockHint = false;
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
      _locked = false;
      _boostActive = false;
      _seekFlashLeft = null;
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

  /// 结束长按倍速并恢复页面所选倍速
  void _cancelBoost() {
    if (!_boostActive) return;
    _boostActive = false;
    unawaited(_player.setSpeed(_speed));
  }

  Future<void> _load({bool forceDetail = false}) async {
    final token = ++_loadToken;
    _cancelAutoHide();
    _cancelSeekFlash();
    _cancelBoost();
    _pendingResume = null;
    _resumeResolved = false;
    _videoReady = false;
    _firstFrameReady = false;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _buffering = false;
      _showControls = true;
      _seekFlashLeft = null;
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
      await _player.setSpeed(_boostActive ? _boostSpeed : _speed);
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
    _cancelSeekFlash();
    _cancelBoost();
    _pendingResume = null;
    _resumeResolved = false;
    _videoReady = false;
    _firstFrameReady = false;
    setState(() {
      _ep = epNum;
      _loading = true;
      _error = null;
      _buffering = false;
      _showControls = true;
      _position = Duration.zero;
      _duration = Duration.zero;
      _seekFlashLeft = null;
    });
    unawaited(_syncPlaybackSystemUi());
    unawaited(HapticFeedback.mediumImpact());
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
      if (!_locked) _setControlsVisible(true);
      return;
    }
    final next = _adjacentEpisode(1);
    if (next != null) {
      _switchEpisode(next);
    } else {
      // 没有下一集：停留在最后，展示控制层让用户重播/选集
      _cancelAutoHide();
      if (!_locked) _setControlsVisible(true);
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
      if (_showControls && !_locked) _scheduleAutoHide();
    } else {
      _cancelAutoHide();
      _persistProgress(force: true);
      if (!_showControls && !_locked) {
        _setControlsVisible(true);
      }
    }
    unawaited(_syncPipState());
  }

  void _onBufferingChanged(bool buffering) {
    if (!mounted || _buffering == buffering) return;
    setState(() => _buffering = buffering);
    if (buffering) {
      _cancelAutoHide();
    } else {
      _bumpControls();
    }
  }

  void _onPositionChanged(Duration position) {
    // 拖拽期间（进度条 / 整屏横滑）忽略播放器回传，避免进度被旧位置拉回。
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
    if (_locked ||
        _boostActive ||
        _draggingSlider ||
        _seekDragActive ||
        _adjustMode != _AdjustMode.none ||
        _buffering) {
      return;
    }
    _hideTimer = Timer(_autoHideDelay, () {
      if (!mounted || !_playing || _draggingSlider || _locked) return;
      if (_boostActive ||
          _seekDragActive ||
          _adjustMode != _AdjustMode.none ||
          _buffering) {
        return;
      }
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
    if (visible) _bumpControls();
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

  // ---------------------------------------------------------------------------
  // 统一手势层：单击 = 控制层显隐，双击 = ±10s，长按 = 2× 倍速，
  // 横屏额外支持横滑 seek / 左半屏亮度 / 右半屏音量
  // ---------------------------------------------------------------------------

  void _onTapDown(TapDownDetails details) {
    _lastTapPos = details.localPosition;
  }

  /// 单击：切换控制层显隐（可见时收起，隐藏时唤出并重置自动隐藏）。
  /// 播放/暂停交给控制层内的播放按钮，避免与显隐语义冲突。
  void _onScreenTap() {
    if (_loading || _error != null || !_firstFrameReady) return;
    if (_locked) {
      _toggleUnlockHint();
      return;
    }
    if (_showControls) {
      _cancelAutoHide();
      _setControlsVisible(false);
    } else {
      _setControlsVisible(true);
    }
  }

  void _toggleUnlockHint() {
    _unlockHintTimer?.cancel();
    setState(() => _unlockHint = !_unlockHint);
    if (_unlockHint) {
      _unlockHintTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _unlockHint = false);
      });
    }
  }

  void _unlock() {
    _unlockHintTimer?.cancel();
    setState(() {
      _locked = false;
      _unlockHint = false;
      _showControls = true;
    });
    unawaited(_syncPlaybackSystemUi());
    _bumpControls();
  }

  void _lockScreen() {
    _cancelAutoHide();
    unawaited(HapticFeedback.selectionClick());
    _unlockHintTimer?.cancel();
    setState(() {
      _locked = true;
      _showControls = false;
      _unlockHint = false;
    });
    unawaited(_syncPlaybackSystemUi());
  }

  /// 双击：画面左半区快退 10 秒、右半区快进 10 秒；连续双击同侧累加秒数。
  void _onDoubleTap() {
    if (_locked ||
        _error != null ||
        _loading ||
        !_firstFrameReady ||
        _draggingSlider) {
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final dx = _lastTapPos?.dx ?? width / 2;
    final left = dx < width / 2;
    final sameSide =
        _seekFlashLeft == left && (_seekFlashTimer?.isActive ?? false);
    final seconds = sameSide ? _seekFlashSeconds + 10 : 10;
    _seekFlashTimer?.cancel();
    _seekFlashLeft = left;
    _seekFlashSeconds = seconds;
    _seekFlashNonce++;
    _seekFlashTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() => _seekFlashLeft = null);
    });
    unawaited(HapticFeedback.lightImpact());
    _seekBy(left ? -10 : 10);
    if (mounted) setState(() {});
  }

  void _cancelSeekFlash() {
    _seekFlashTimer?.cancel();
    _seekFlashTimer = null;
  }

  /// 长按：临时 2× 倍速，松手恢复页面所选 [_speed]。
  void _onLongPressStart(LongPressStartDetails details) {
    if (_locked || _error != null || _loading || !_videoReady) return;
    if (_boostActive) return;
    _cancelAutoHide();
    unawaited(HapticFeedback.lightImpact());
    setState(() => _boostActive = true);
    unawaited(_player.setSpeed(_boostSpeed));
  }

  void _onLongPressEnd([LongPressEndDetails? _]) {
    if (!_boostActive) return;
    setState(() => _boostActive = false);
    unawaited(_player.setSpeed(_speed));
    if (mounted) _bumpControls();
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

  // ---- 横屏全屏横向拖动 seek ----

  void _onSeekDragStart(DragStartDetails details) {
    if (_locked ||
        !_landscape ||
        _loading ||
        _error != null ||
        !_firstFrameReady) {
      return;
    }
    _seekDragArmed = true;
    _seekDragActive = false;
    _seekDragDelta = 0;
    _seekDragStartMs = _position.inMilliseconds.toDouble();
  }

  void _onSeekDragUpdate(DragUpdateDetails details) {
    if (!_seekDragArmed) return;
    _seekDragDelta += details.delta.dx;
    if (!_seekDragActive) {
      // 横滑超过 24dp 才触发，避免竖向调节时的横向抖动误 seek
      if (_seekDragDelta.abs() < 24) return;
      _seekDragActive = true;
      _draggingSlider = true;
      _cancelAutoHide();
    }
    final totalMs = _duration.inMilliseconds;
    if (totalMs <= 0) return;
    final width = MediaQuery.sizeOf(context).width;
    if (width <= 0) return;
    final target = (_seekDragStartMs + _seekDragDelta / width * totalMs).clamp(
      0.0,
      totalMs.toDouble(),
    );
    setState(() => _position = Duration(milliseconds: target.round()));
  }

  Future<void> _onSeekDragEnd([DragEndDetails? _]) async {
    if (!_seekDragArmed) return;
    _seekDragArmed = false;
    if (!_seekDragActive) return;
    _seekDragActive = false;
    final target = _position;
    try {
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

  void _onSeekDragCancel() {
    _seekDragArmed = false;
    if (!_seekDragActive) return;
    _seekDragActive = false;
    _draggingSlider = false;
    // 取消的拖动不 seek，恢复为播放器当前位置
    _syncPositionFromPlayer();
  }

  // ---- 横屏左半屏亮度 / 右半屏音量 ----

  void _onVerticalDragStart(DragStartDetails details) {
    if (_locked ||
        !_landscape ||
        _loading ||
        _error != null ||
        !_firstFrameReady) {
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final isLeft = details.localPosition.dx < width / 2;
    _adjustHideTimer?.cancel();
    _cancelAutoHide();
    setState(() {
      _adjustMode = isLeft ? _AdjustMode.brightness : _AdjustMode.volume;
    });
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_adjustMode == _AdjustMode.none) return;
    final height = MediaQuery.sizeOf(context).height;
    if (height <= 0) return;
    final delta = -details.delta.dy / (height * 0.7);
    if (_adjustMode == _AdjustMode.brightness) {
      final next = (_brightness + delta).clamp(0.08, 1.0);
      setState(() => _brightness = next);
    } else {
      final next = (_volume + delta).clamp(0.0, 1.0);
      setState(() => _volume = next);
      unawaited(_player.setVolume(next));
    }
  }

  void _onVerticalDragEnd([DragEndDetails? _]) {
    if (_adjustMode == _AdjustMode.none) return;
    _adjustHideTimer?.cancel();
    _adjustHideTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _adjustMode = _AdjustMode.none);
      _bumpControls();
    });
  }

  // ---- 进度条（竖屏细进度条 / 横屏滑块）共用 ----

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
      _boostActive = false;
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
    _seekFlashLeft = null;
    _adjustHideTimer?.cancel();
    setState(() {
      _landscape = landscape;
      // 旋转过渡与首次进入一致：先展示控制层（播放中 3 秒后自动收起）
      _showControls = true;
      _locked = false;
      _unlockHint = false;
      _adjustMode = _AdjustMode.none;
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
  // 选集 / 评论
  // ---------------------------------------------------------------------------

  Future<void> _openEpisodeDrawer() async {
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
    final currentIndex = _episodeNumbers.indexOf(_ep);
    final watched = <int>{
      if (currentIndex > 0) ..._episodeNumbers.take(currentIndex),
    };
    final picked = await showEpisodeDrawer(
      context,
      items: items,
      currentEp: _ep,
      landscape: _landscape,
      watched: watched,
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

  void _onMoreSelected(String value) {
    switch (value) {
      case 'comment':
        unawaited(_openCommentSheet());
      case 'portrait':
        unawaited(_applyOrientation(false));
    }
    _bumpControls();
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
    final t = Translations.of(context);
    // 悬浮窗模式只保留视频画面，控制由系统 PiP 窗口按钮提供
    final showChrome = !_pipActive;
    final gesturesEnabled = showChrome && _gesturesEnabled;
    final topPad = MediaQuery.paddingOf(context).top;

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
          body: Stack(
            fit: StackFit.expand,
            children: [
              // 亮度遮罩：左半屏上下滑时压低画面亮度，不改系统亮度设置
              if (_brightness < 1.0)
                IgnorePointer(
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: ((1 - _brightness) * 0.75).clamp(0.0, 0.75),
                    ),
                  ),
                ),
              // 统一手势层：包在 PageView 外层，与纵向翻页同场竞技；
              // 单击 / 双击 / 长按在横竖屏两种布局间共用同一套语义。
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: gesturesEnabled ? _onTapDown : null,
                onTap: gesturesEnabled ? _onScreenTap : null,
                onDoubleTap: gesturesEnabled ? _onDoubleTap : null,
                onLongPressStart: gesturesEnabled ? _onLongPressStart : null,
                onLongPressEnd: gesturesEnabled ? _onLongPressEnd : null,
                onLongPressCancel: gesturesEnabled ? _onLongPressEnd : null,
                // 横屏：整屏横滑 seek（超过 24dp 生效）
                onHorizontalDragStart: gesturesEnabled && _landscape
                    ? _onSeekDragStart
                    : null,
                onHorizontalDragUpdate: gesturesEnabled && _landscape
                    ? _onSeekDragUpdate
                    : null,
                onHorizontalDragEnd: gesturesEnabled && _landscape
                    ? _onSeekDragEnd
                    : null,
                onHorizontalDragCancel: gesturesEnabled && _landscape
                    ? _onSeekDragCancel
                    : null,
                // 横屏：左半屏上下滑亮度、右半屏上下滑音量
                onVerticalDragStart: gesturesEnabled && _landscape
                    ? _onVerticalDragStart
                    : null,
                onVerticalDragUpdate: gesturesEnabled && _landscape
                    ? _onVerticalDragUpdate
                    : null,
                onVerticalDragEnd: gesturesEnabled && _landscape
                    ? _onVerticalDragEnd
                    : null,
                onVerticalDragCancel: gesturesEnabled && _landscape
                    ? _onVerticalDragEnd
                    : null,
                child: _buildStage(context, t),
              ),
              // 缓冲 / 首帧 loading：不拦截手势与控制层交互
              if (showChrome &&
                  _error == null &&
                  (_loading || !_firstFrameReady || _buffering))
                const IgnorePointer(
                  child: Center(
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white70,
                        ),
                      ),
                    ),
                  ),
                ),
              // 双击快进/快退半屏反馈
              if (showChrome)
                Positioned.fill(
                  child: SeekFlash(
                    left: _locked ? null : _seekFlashLeft,
                    seconds: _seekFlashSeconds,
                    nonce: _seekFlashNonce,
                  ),
                ),
              // 长按 2× 倍速胶囊（顶部居中）
              if (showChrome)
                Positioned(
                  left: 0,
                  right: 0,
                  top: topPad + 14,
                  child: Center(
                    child: BoostCapsule(
                      visible: _boostActive,
                      speed: _boostSpeed,
                      label: t.feed.longPressSpeed,
                    ),
                  ),
                ),
              // 亮度 / 音量调节浮层
              if (showChrome)
                Align(
                  alignment: const Alignment(0, -0.2),
                  child: VerticalAdjustIndicator(
                    visible: _adjustMode != _AdjustMode.none,
                    icon: _adjustMode == _AdjustMode.volume
                        ? Icons.volume_up_rounded
                        : Icons.brightness_6_rounded,
                    label: _adjustMode == _AdjustMode.volume
                        ? t.player.volume
                        : t.player.brightness,
                    value: _adjustMode == _AdjustMode.volume
                        ? _volume
                        : _brightness,
                  ),
                ),
              // 控制层（双模式共用同一显隐状态；隐藏后整体 IgnorePointer）
              if (showChrome && !_locked)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !_showControls,
                    child: AnimatedOpacity(
                      opacity: _showControls ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: AnimatedSlide(
                        offset: _showControls
                            ? Offset.zero
                            : const Offset(0, 0.012),
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        child: _landscape
                            ? _buildLandscapeChrome(context, t)
                            : _buildPortraitChrome(context, t),
                      ),
                    ),
                  ),
                ),
              // 锁屏态：仅保留单击唤出的「点击解锁」提示
              if (showChrome && _locked)
                Positioned(
                  left: 16,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: UnlockHintPill(
                      visible: _unlockHint,
                      label: t.player.unlock,
                      onTap: _unlock,
                    ),
                  ),
                ),
              if (showChrome && _error != null)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black54,
                    child: _buildErrorOverlay(t),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStage(BuildContext context, Translations t) {
    if (_pageController == null || _episodeNumbers.isEmpty) {
      // 详情未加载完成时的封面 poster
      return CoverImage(
        url: _config.resolveCover(_detail?.cover ?? ''),
        fit: BoxFit.cover,
        useOldImageOnUrlChange: false,
      );
    }
    return NotificationListener<ScrollNotification>(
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
        // 横屏使用剧集控制栏布局、锁屏时禁用翻页；
        // 竖屏刷短剧：位移超过 25% 屏高或松手速度 > 800px/s 才切集
        physics: _landscape || _locked
            ? const NeverScrollableScrollPhysics()
            : const ShortDramaPagePhysics(parent: PageScrollPhysics()),
        onPageChanged: _onPageChanged,
        itemCount: _episodeNumbers.length,
        itemBuilder: (context, index) => _buildEpisodePage(index),
      ),
    );
  }

  /// 每一集 item 只承载画面：封面占位 + 持有纹理的 [HgVideoView]。
  /// 滑动切集时离屏页按 1.0→0.95 缩放（切集过渡）。
  /// 控制层全部提升到页面级浮层，滑动过程中保持稳定不随 item 位移。
  Widget _buildEpisodePage(int index) {
    final isTextureItem = index == _textureIndex;
    final hasFrame =
        _videoReady && !_loading && _error == null && _textureFrameReady;
    final showCover = !isTextureItem || !hasFrame;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (MediaQuery.sizeOf(context).width * dpr)
        .clamp(360.0, 1080.0)
        .toInt();

    final page = Stack(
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
        // 视频播放画面与持有纹理的 item 绑定：切集/滑动时随 item 动态创建与释放
        if (isTextureItem)
          IgnorePointer(
            child: HgVideoView(
              service: _player,
              fit: _landscape ? BoxFit.contain : BoxFit.cover,
              mediaKey: _textureIndex,
              onFirstFrame: _onVideoFirstFrame,
            ),
          ),
      ],
    );

    final controller = _pageController;
    if (controller == null) return page;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        double delta = 0;
        if (controller.positions.isNotEmpty) {
          final position = controller.positions.first;
          final pagePos =
              controller.page ??
              (position.viewportDimension > 0
                  ? position.pixels / position.viewportDimension
                  : index.toDouble());
          delta = (pagePos - index).abs().clamp(0.0, 1.0);
        }
        return Transform.scale(scale: 1 - 0.05 * delta, child: child);
      },
      child: page,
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

  // ---------------------------------------------------------------------------
  // 竖屏 · 刷短剧模式
  // ---------------------------------------------------------------------------

  Widget _buildPortraitChrome(BuildContext context, Translations t) {
    final detail = _detail;
    final accent = Theme.of(context).colorScheme.primary;
    final pad = MediaQuery.paddingOf(context);
    final total = _episodeNumbers.isNotEmpty
        ? _episodeNumbers.length
        : (_detail?.episodeCount ?? 0);
    final currentIndex = _episodeNumbers.indexOf(_ep);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 顶部轻压暗
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              height: pad.top + 96,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.5),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // 返回
        Positioned(
          left: 8,
          top: pad.top + 4,
          child: PlayerGlassButton(
            icon: Icons.arrow_back_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: _handleBack,
          ),
        ),
        // 底部信息区渐变遮罩（transparent → 0.55，高 180dp）
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        // 中央播放/暂停（控制层可见时）：单击只切显隐，暂停入口由它承担
        if (detail != null && !_buffering)
          Center(
            child: PlayerPlayPauseButton(
              playing: _playing,
              size: 60,
              onTap: () => unawaited(_togglePlay()),
            ),
          ),
        // 右侧竖向互动栏（点赞 / 收藏 / 评论 / 选集 + 作者入口）
        if (detail != null)
          Positioned(
            right: 8,
            top: pad.top + 56,
            bottom: pad.bottom + 136,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: InteractionBar(
                  key: ValueKey('${widget.id}-$_ep'),
                  videoId: widget.id,
                  ep: _ep,
                  initialLiked: _detailBool(const ['liked', 'is_liked']),
                  initialCollected: _detailBool(const [
                    'collected',
                    'is_collected',
                  ]),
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
                  onEpisodeTap: () => unawaited(_openEpisodeDrawer()),
                ),
              ),
            ),
          ),
        // 底部信息区：集数 + 标题 + 剧集进度点
        if (detail != null)
          Positioned(
            left: 16,
            right: 92,
            bottom: pad.bottom + 36,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t.myList.episodePrefix} $_ep ${t.myList.episodeSuffix} · ${detail.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    shadows: [Shadow(offset: Offset(0, 1), blurRadius: 3)],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (total > 0)
                      EpisodeDots(
                        index: currentIndex >= 0 ? currentIndex : 0,
                        total: total,
                        color: accent,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      total > 0 ? '$_ep/$total' : '$_ep',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        // 贴底细进度条（热区 32dp，避让手势条）
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: EdgeInsets.only(bottom: pad.bottom),
            child: ThinProgressBar(
              position: _position,
              duration: _duration,
              activeColor: accent,
              onSeekStart: _onSliderChangeStart,
              onSeekPreview: _onSliderChanged,
              onSeekEnd: _onSliderChangeEnd,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 横屏 · 剧集播放模式
  // ---------------------------------------------------------------------------

  Widget _buildLandscapeChrome(BuildContext context, Translations t) {
    final detail = _detail;
    final accent = Theme.of(context).colorScheme.primary;
    const timeStyle = TextStyle(
      color: Colors.white,
      fontSize: 12,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: 12),
      child: Stack(
        children: [
          // 顶部栏：返回 + 标题 · 集数 + 退出横屏
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      PlayerGlassButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                        onTap: _handleBack,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${detail?.title ?? ''} · ${t.myList.episodePrefix} $_ep ${t.myList.episodeSuffix}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            shadows: [
                              Shadow(offset: Offset(0, 1), blurRadius: 3),
                            ],
                          ),
                        ),
                      ),
                      if (_store.followPhoneRotation)
                        PlayerGlassButton(
                          icon: Icons.fullscreen_exit_rounded,
                          tooltip: t.player.portrait,
                          onTap: () => unawaited(_applyOrientation(false)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 底部控制栏：进度条在上、按钮行在下（拇指易达区集中在左半屏与中部）
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.72),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 46,
                            child: Text(
                              formatPlayerClock(_position),
                              style: timeStyle,
                            ),
                          ),
                          Expanded(
                            child: PlayerSeekSlider(
                              position: _position,
                              duration: _duration,
                              activeColor: accent,
                              onSeekStart: _onSliderChangeStart,
                              onSeekPreview: _onSliderChanged,
                              onSeekEnd: _onSliderChangeEnd,
                            ),
                          ),
                          SizedBox(
                            width: 46,
                            child: Text(
                              formatPlayerClock(_duration),
                              textAlign: TextAlign.right,
                              style: timeStyle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 48,
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            PlayerPlayPauseButton(
                              playing: _playing,
                              onTap: () => unawaited(_togglePlay()),
                            ),
                            const SizedBox(width: 24),
                            PopupMenuButton<double>(
                              tooltip: t.player.speed,
                              color: const Color(0xFF1C1F24),
                              initialValue: _speed,
                              padding: EdgeInsets.zero,
                              onSelected: _setSpeed,
                              itemBuilder: (context) =>
                                  HgApiConfig.playbackSpeeds
                                      .map(
                                        (s) => PopupMenuItem<double>(
                                          value: s,
                                          child: Text(
                                            '${s}x',
                                            style: TextStyle(
                                              color: s == _speed
                                                  ? Colors.white
                                                  : Colors.white70,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                              child: PlayerControlChip.content(
                                icon: Icons.speed_rounded,
                                label: '${_speed}x',
                              ),
                            ),
                            const SizedBox(width: 24),
                            PlayerControlChip(
                              icon: Icons.playlist_play_rounded,
                              label: t.detail.episodes,
                              onTap: () => unawaited(_openEpisodeDrawer()),
                            ),
                            const SizedBox(width: 24),
                            PlayerControlChip(
                              icon: Icons.lock_outline_rounded,
                              label: t.player.lock,
                              onTap: _lockScreen,
                            ),
                            const SizedBox(width: 24),
                            PopupMenuButton<String>(
                              tooltip: t.player.more,
                              color: const Color(0xFF1C1F24),
                              padding: EdgeInsets.zero,
                              onSelected: _onMoreSelected,
                              itemBuilder: (context) => [
                                PopupMenuItem<String>(
                                  value: 'comment',
                                  child: Text(
                                    kInteractionComments,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                                if (_store.followPhoneRotation)
                                  PopupMenuItem<String>(
                                    value: 'portrait',
                                    child: Text(
                                      t.player.portrait,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                              ],
                              child: PlayerControlChip.content(
                                icon: Icons.more_horiz_rounded,
                                label: t.player.more,
                              ),
                            ),
                            const Spacer(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _loadToken++;
    _nearEndPrefetch.clear();
    _cancelAutoHide();
    _cancelSeekFlash();
    _unlockHintTimer?.cancel();
    _adjustHideTimer?.cancel();
    _cancelBoost();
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
