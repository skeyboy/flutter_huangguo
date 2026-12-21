import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../utils/system_ui.dart';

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

  late int _ep;
  VideoDetail? _detail;
  bool _loading = true;
  String? _error;
  bool _completionHandled = false;

  bool _showControls = true;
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
    _enterImmersiveMode();
    _completedSub = _player.completedStream.listen(_onCompleted);
    _playingSub = _player.playingStream.listen(_onPlayingChanged);
    _positionSub = _player.positionStream.listen(_onPositionChanged);
    _durationSub = _player.durationStream.listen(_onDurationChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant PlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      // 同一页面被复用到另一部剧：清空旧详情并重新加载
      _loadToken++;
      _detail = null;
      _ep = widget.ep;
      _error = null;
      _loading = true;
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
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _showControls = true;
    });
    try {
      var detail = _detail;
      if (detail == null || forceDetail) {
        detail = await _repo.detail(widget.id);
        if (!mounted || token != _loadToken) return;
        _detail = detail;
      }
      final info = await _repo.playback(widget.id, _ep);
      if (!mounted || token != _loadToken) return;
      if (info.url.isEmpty) {
        throw StateError('Playback url is empty');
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
      // 换源后重新应用页面上选择的倍速
      await _player.setSpeed(_speed);
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      _cancelAutoHide();
      setState(() {
        _loading = false;
        _error = e.toString();
        _showControls = true;
      });
    }
  }

  void _retry() {
    _load(forceDetail: _detail == null);
  }

  /// 切到指定集并重新加载播放地址
  void _switchEpisode(int epNum) {
    if (epNum < 1) return;
    if (epNum == _ep && _error == null) return;
    _loadToken++;
    _cancelAutoHide();
    setState(() {
      _ep = epNum;
      _loading = true;
      _error = null;
      _showControls = true;
      _position = Duration.zero;
      _duration = Duration.zero;
    });
    _load();
  }

  int? _adjacentEpisode(int delta) {
    final episodes = _detail?.episodes ?? const <EpisodeItem>[];
    if (episodes.isNotEmpty) {
      final index = episodes.indexWhere((e) => e.epNum == _ep);
      if (index < 0) return null;
      final target = index + delta;
      if (target < 0 || target >= episodes.length) return null;
      final ep = episodes[target];
      return ep.locked ? null : ep.epNum;
    }
    final total = _detail?.episodeCount ?? 0;
    final target = _ep + delta;
    if (target < 1) return null;
    if (delta > 0 && (total <= 0 || target > total)) return null;
    return target;
  }

  void _onCompleted(bool completed) {
    if (!completed || !mounted) return;
    if (_loading || _error != null || _completionHandled) return;
    _completionHandled = true;
    final next = _adjacentEpisode(1);
    if (next != null) {
      _switchEpisode(next);
    } else {
      // 没有下一集：停留在最后，展示控制层让用户重播/选集
      _cancelAutoHide();
      if (mounted) {
        setState(() => _showControls = true);
      }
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
      if (!_showControls) {
        setState(() => _showControls = true);
      }
    }
  }

  void _onPositionChanged(Duration position) {
    _position = position;
    if (mounted && _showControls) {
      setState(() {});
    }
  }

  void _onDurationChanged(Duration duration) {
    _duration = duration;
    if (mounted && _showControls) {
      setState(() {});
    }
  }

  void _scheduleAutoHide() {
    _cancelAutoHide();
    if (!_playing || _loading || _error != null || !_showControls) return;
    _hideTimer = Timer(_autoHideDelay, () {
      if (!mounted || !_playing) return;
      setState(() => _showControls = false);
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

  void _toggleControls() {
    if (_error != null || _loading) return;
    if (_showControls) {
      _cancelAutoHide();
      setState(() => _showControls = false);
    } else {
      setState(() => _showControls = true);
      _scheduleAutoHide();
    }
  }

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
    _bumpControls();
  }

  void _onSliderChanged(double valueMs) {
    if (mounted) {
      setState(() => _position = Duration(milliseconds: valueMs.round()));
    }
    _bumpControls();
  }

  void _onSliderChangeEnd(double valueMs) {
    _player.seek(Duration(milliseconds: valueMs.round()));
    _bumpControls();
  }

  void _setSpeed(double speed) {
    setState(() => _speed = speed);
    _player.setSpeed(speed);
    _bumpControls();
  }

  void _enterImmersiveMode() {
    AppSystemUi.enterImmersive();
  }

  void _restoreSystemUi() {
    AppSystemUi.restoreEdgeToEdge();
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
      backgroundColor: const Color(0xFF161616),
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
                              ? Theme.of(context).colorScheme.primary
                              : const Color(0xFF2B2B2B),
                          borderRadius: BorderRadius.circular(8),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: locked
                                ? null
                                : () => Navigator.of(sheetContext).pop(ep.epNum),
                            child: Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (locked) ...[
                                    const Icon(Icons.lock,
                                        size: 12, color: Colors.white38),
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
    if (picked != null && picked != _ep) {
      _switchEpisode(picked);
    } else {
      _bumpControls();
    }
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

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // 点击画面只切换控制层显隐，不触发播放/暂停
        onTap: _error == null && !_loading ? _toggleControls : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            HgVideoView(service: _player),
            if (_showControls) _buildTopBar(context, t),
            if (_error != null)
              _buildErrorOverlay(t)
            else if (_loading)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else if (_showControls)
              _buildCenterControls(),
            if (_error == null && !_loading && _showControls)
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
                  onPressed: () => context.router.maybePop(),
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
            FilledButton(
              onPressed: _retry,
              child: Text(t.player.retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterControls() {
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _circleIconButton(
            icon: Icons.replay_10,
            size: 34,
            onPressed: () => _seekBy(-10),
          ),
          const SizedBox(width: 20),
          _circleIconButton(
            icon: _playing ? Icons.pause : Icons.play_arrow,
            size: 44,
            onPressed: _togglePlay,
          ),
          const SizedBox(width: 20),
          _circleIconButton(
            icon: Icons.forward_10,
            size: 34,
            onPressed: () => _seekBy(10),
          ),
        ],
      ),
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required double size,
    required VoidCallback onPressed,
  }) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.black38,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        color: Colors.white,
        iconSize: size,
        icon: Icon(icon),
        onPressed: onPressed,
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
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      _formatDuration(_position),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 2,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                        ),
                        child: Slider(
                          value: hasDuration
                              ? posMs.clamp(0.0, sliderMax).toDouble()
                              : 0,
                          max: sliderMax,
                          activeColor: Colors.white,
                          inactiveColor: Colors.white30,
                          onChanged:
                              hasDuration ? _onSliderChanged : null,
                          onChangeEnd:
                              hasDuration ? _onSliderChangeEnd : null,
                        ),
                      ),
                    ),
                    Text(
                      _formatDuration(_duration),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      color: Colors.white,
                      disabledColor: Colors.white24,
                      tooltip: t.player.prev,
                      icon: const Icon(Icons.skip_previous),
                      onPressed:
                          prevEp == null ? null : () => _switchEpisode(prevEp),
                    ),
                    IconButton(
                      color: Colors.white,
                      disabledColor: Colors.white24,
                      tooltip: t.player.next,
                      icon: const Icon(Icons.skip_next),
                      onPressed:
                          nextEp == null ? null : () => _switchEpisode(nextEp),
                    ),
                    TextButton.icon(
                      onPressed: _openEpisodeSheet,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.playlist_play),
                      label: Text(t.detail.episodes),
                    ),
                    const Spacer(),
                    PopupMenuButton<double>(
                      tooltip: t.player.speed,
                      color: const Color(0xFF1E1E1E),
                      initialValue: _speed,
                      onSelected: _setSpeed,
                      itemBuilder: (context) => HgApiConfig.playbackSpeeds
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
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.speed,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              '${_speed}x',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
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
    _completedSub?.cancel();
    _playingSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _player.pause();
    _restoreSystemUi();
    super.dispose();
  }
}

