import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// 桌面播放页：通过 hg_player（media_kit / libmpv）直连 HLS，支持倍速与选集切换。
@RoutePage()
class PlayerPage extends StatefulWidget {
  const PlayerPage({
    required this.id,
    required this.ep,
    super.key,
  });

  final String id;
  final int ep;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  PlayerService get _service => GetIt.I<PlayerService>();
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  int _ep = 1;
  double _speed = 1.0;
  bool _loading = true;
  String? _error;
  StreamSubscription<bool>? _completedSub;

  @override
  void initState() {
    super.initState();
    _ep = widget.ep;
    _completedSub = _service.completedStream.listen((completed) {
      if (completed && mounted) {
        unawaited(_playEpisode(_ep + 1));
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _playEpisode(_ep));
  }

  @override
  void dispose() {
    _completedSub?.cancel();
    unawaited(_service.pause());
    super.dispose();
  }

  Future<void> _playEpisode(int ep) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await PlayerService.ensureInitialized();
      final info = await _repo.playback(widget.id, ep);
      await _service.play(info.url);
      await _service.setSpeed(_speed);
      if (mounted) setState(() => _ep = ep);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _format(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.stage,
      body: Column(
        children: [
          SizedBox(
            height: 54,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  IconButton(
                    tooltip: t.desktop.back,
                    onPressed: () => context.router.maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${t.desktop.episodes} $_ep',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<double>(
                    tooltip: t.desktop.speed,
                    initialValue: _speed,
                    color: scheme.surface,
                    onSelected: (speed) {
                      setState(() => _speed = speed);
                      unawaited(_service.setSpeed(speed));
                    },
                    itemBuilder: (context) => [
                      for (final s in HgApiConfig.playbackSpeeds)
                        PopupMenuItem<double>(
                          value: s,
                          child: Text('${s}x'),
                        ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        '${_speed}x',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 960,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 9,
                      child: HgVideoView(service: _service),
                    ),
                    if (_loading)
                      const CircularProgressIndicator(color: Colors.white),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: () => _playEpisode(_ep),
                              child: Text(t.common.retry),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            color: AppColors.stageElevated,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                StreamBuilder<bool>(
                  stream: _service.playingStream,
                  initialData: false,
                  builder: (context, snap) => IconButton(
                    onPressed: () => unawaited(_service.playOrPause()),
                    icon: Icon(
                      (snap.data ?? false) ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: t.desktop.prevEp,
                  onPressed: _ep > 1 ? () => _playEpisode(_ep - 1) : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                  color: Colors.white,
                ),
                IconButton(
                  tooltip: t.desktop.nextEp,
                  onPressed: () => _playEpisode(_ep + 1),
                  icon: const Icon(Icons.skip_next_rounded),
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                StreamBuilder<Duration>(
                  stream: _service.positionStream,
                  initialData: Duration.zero,
                  builder: (context, pos) => Text(
                    _format(pos.data ?? Duration.zero),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(child: SizedBox()),
                StreamBuilder<Duration>(
                  stream: _service.durationStream,
                  initialData: Duration.zero,
                  builder: (context, dur) => Text(
                    _format(dur.data ?? Duration.zero),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
