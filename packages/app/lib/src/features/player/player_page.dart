import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../utils/system_ui.dart';
import '../../widgets/common.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/interaction_bar.dart';
import '../../widgets/sliding_video_layer.dart';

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

class _PlayerPageState extends State<PlayerPage> {
  static const Duration _autoHideDelay = Duration(seconds: 3);

  final PlayerService _player = GetIt.I<PlayerService>();
  final HuangguoRepository _repo = GetIt.I<HuangguoRepository>();
  final CacheService _cache = GetIt.I<CacheService>();
  final HgRuntimeConfig _config = GetIt.I<HgRuntimeConfig>();
  final TokenStore _store = GetIt.I<TokenStore>();

  late int _ep;
  VideoDetail? _detail;
  List<int> _episodeNumbers = const [];
  PageController? _pageController;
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

  Timer? _hideTimer;
  StreamSubscription<bool>? _completedSub;
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _ep = widget.ep;
    _player.init();
    unawaited(AppSystemUi.applyRotationPreference(_store.followPhoneRotation));
    _enterImmersiveMode();
    _completedSub = _player.completedStream.listen(_onCompleted);
    _playingSub = _player.playingStream.listen(_onPlayingChanged);
    _positionSub = _player.positionStream.listen(_onPositionChanged);
    _durationSub = _player.durationStream.listen(_onDurationChanged);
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
      _showControls = !landscape;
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
      _detail = null;
      _episodeNumbers = const [];
      _pageController?.dispose();
      _pageController = null;
      _ep = widget.ep;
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

  Future<void> _load({bool forceDetail = false}) async {
    final token = ++_loadToken;
    _cancelAutoHide();
    _pendingResume = null;
    _resumeResolved = false;
    _videoReady = false;
    _firstFrameReady = false;
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _showControls = true;
    });
    unawaited(_syncPlaybackSystemUi());
    try {
      var detail = _detail;
      if (detail == null || forceDetail) {
        detail = await _repo.detail(widget.id);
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
      final info = await _repo.playback(widget.id, _ep);
      if (!mounted || token != _loadToken) return;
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
      await _player.play(url);
      if (!mounted || token != _loadToken) return;
      _completionHandled = false;
      if (mounted) setState(() => _videoReady = true);
      // 换源后重新应用页面上选择的倍速
      await _player.setSpeed(_speed);
      // 应用本地续播进度（等待时长可用后 seek）
      await _applyPendingResume(token);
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
      final profile = await _repo.author('$uid');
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

  void _onCompleted(bool completed) {
    if (!completed || !mounted) return;
    if (!_videoReady || _loading || _error != null || _completionHandled) {
      return;
    }
    _completionHandled = true;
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
  }

  void _onPositionChanged(Duration position) {
    // 拖拽期间忽略播放器回传，避免进度条被旧位置反复拉回而难以精确定位。
    if (_draggingSlider) return;
    _position = position;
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
    _recordLocalHistory(id, currentEp, pos.inMilliseconds);
  }

  /// 观看历史写入本地 SQLite（fire-and-forget，绝不阻塞播放）
  void _recordLocalHistory(String videoId, int ep, int positionMs) {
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
          authorId: detail?.authorId,
          authorName: detail?.authorName,
          authorAvatar: detail?.authorAvatar,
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
    setState(() => _firstFrameReady = true);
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

  void _onScreenTap() {
    if (!_showControls) {
      _setControlsVisible(true);
      _bumpControls();
      return;
    }
    unawaited(_togglePlay());
  }

  void _onLongPressStart(LongPressStartDetails details) {
    if (_error != null || _loading) return;
    final width = MediaQuery.sizeOf(context).width;
    _seekBy(details.localPosition.dx < width / 2 ? -10 : 10);
  }

  void _seekBy(int seconds) {
    final current = _player.position;
    final total = _player.duration;
    var target = current + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (total > Duration.zero && target > total) target = total;
    _player.seek(target);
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
      await _player.seek(target);
    } finally {
      _draggingSlider = false;
    }
    if (!mounted) return;
    _persistProgress(force: true);
    _bumpControls();
  }

  void _setSpeed(double speed) {
    setState(() => _speed = speed);
    _player.setSpeed(speed);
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
  // 横竖屏切换
  // ---------------------------------------------------------------------------

  Future<void> _toggleOrientation() => _applyOrientation(!_landscape);

  Future<void> _applyOrientation(bool landscape) async {
    if (!_store.followPhoneRotation) return;
    if (_landscape == landscape) return;
    _cancelAutoHide();
    setState(() {
      _landscape = landscape;
      _showControls = !landscape;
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
    final t = Translations.of(context);
    final totalMs = _duration.inMilliseconds;
    final posMs = _position.inMilliseconds
        .clamp(0, totalMs > 0 ? totalMs : 0)
        .toDouble();
    final sliderMax = totalMs > 0 ? totalMs.toDouble() : 1.0;
    final prevEp = _adjacentEpisode(-1);
    final nextEp = _adjacentEpisode(1);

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
            onTap: _error == null && !_loading && _firstFrameReady
                ? _onScreenTap
                : null,
            onLongPressStart: _error == null && !_loading && _firstFrameReady
                ? _onLongPressStart
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_pageController != null && _episodeNumbers.isNotEmpty) ...[
                  PageView.builder(
                    controller: _pageController,
                    scrollDirection: Axis.vertical,
                    onPageChanged: _onPageChanged,
                    itemCount: _episodeNumbers.length,
                    itemBuilder: (context, index) => _buildEpisodePage(index),
                  ),
                  // 唯一 HgVideoView 实例，随 PageView 一起上下滑动。
                  // 首帧未出前由 HgVideoView 内部封面遮住黑色 fill，避免切集黑屏。
                  SlidingVideoLayer(
                    controller: _pageController!,
                    activeIndex: _pageIndexFor(_ep),
                    video: HgVideoView(
                      service: _player,
                      fit: BoxFit.contain,
                      poster: CoverImage(
                        url: _config.resolveCover(_detail?.cover ?? ''),
                        fit: BoxFit.cover,
                      ),
                      mediaKey: _loadToken,
                      onFirstFrame: _onVideoFirstFrame,
                    ),
                    overlay: _firstFrameReady && _detail != null
                        ? _buildInteractionOverlay()
                        : null,
                  ),
                ] else
                  // 详情未加载完成时的封面 poster
                  CoverImage(
                    url: _config.resolveCover(_detail?.cover ?? ''),
                    fit: BoxFit.cover,
                  ),
                if (_showControls && _firstFrameReady)
                  _buildTopBar(context, t),
                if (_error != null)
                  _buildErrorOverlay(t)
                else if (_loading || !_firstFrameReady)
                  const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                if (_error == null &&
                    !_loading &&
                    _firstFrameReady &&
                    _showControls)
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
            ),
          ),
        ),
      ),
    );
  }

  /// 每集页面的封面 poster（加载期间与上下滑动过渡时铺满，不出现黑屏）
  Widget _buildEpisodePage(int index) {
    return Stack(
      fit: StackFit.expand,
      children: [
        CoverImage(
          url: _config.resolveCover(_detail?.cover ?? ''),
          fit: BoxFit.cover,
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
    _cancelAutoHide();
    // 退出前落盘当前观看进度，并恢复屏幕方向策略
    _persistProgress(force: true);
    _completedSub?.cancel();
    _playingSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _pageController?.dispose();
    _player.pause();
    unawaited(AppSystemUi.applyRotationPreference(_store.followPhoneRotation));
    _restoreSystemUi();
    _keyFocus.dispose();
    super.dispose();
  }
}
