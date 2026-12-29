import 'dart:async';

import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'player_keys.dart';
import 'player_session.dart';

/// 时长格式化：`mm:ss` 或 `h:mm:ss`。
String formatPlayerDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// 倍速菜单（复用 [HgApiConfig.playbackSpeeds]）。
class PlayerSpeedMenu extends StatelessWidget {
  const PlayerSpeedMenu({
    super.key,
    required this.session,
    required this.tooltip,
    this.compact = true,
  });

  final PlayerSession session;
  final String tooltip;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => PopupMenuButton<double>(
        tooltip: tooltip,
        initialValue: session.speed,
        color: scheme.surface,
        onSelected: session.setSpeed,
        itemBuilder: (context) => [
          for (final speed in HgApiConfig.playbackSpeeds)
            PopupMenuItem<double>(value: speed, child: Text('${speed}x')),
        ],
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: 6,
          ),
          child: Text(
            '${session.speed}x',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// 底部悬浮控制栏：播放/切集/进度拖动/音量/倍速/选集/全屏。
///
/// 宽度不足（例如右侧选集抽屉展开）时逐级收起次要控件，避免 RenderFlex 溢出。
class PlayerControlsBar extends StatelessWidget {
  const PlayerControlsBar({
    super.key,
    required this.session,
    required this.t,
    required this.onToggleFullscreen,
    required this.fullscreen,
  });

  final PlayerSession session;
  final Translations t;
  final VoidCallback onToggleFullscreen;
  final bool fullscreen;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final available = session.controller.available;
          // 展开选集抽屉后视频区约 476px，需收起音量条与底部倍速菜单。
          final compact = constraints.maxWidth < 700;
          final veryCompact = constraints.maxWidth < 430;
          final gap = compact ? 4.0 : 8.0;

          return Container(
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.stageElevated.withValues(alpha: 0.92),
            ),
            padding:
                EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  key: PlayerKeys.playPause,
                  tooltip: session.playing ? t.desktop.pause : t.desktop.play,
                  onPressed: available ? session.togglePlay : null,
                  icon: Icon(
                    session.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  key: PlayerKeys.prevEpisode,
                  tooltip: t.desktop.prevEp,
                  onPressed: session.canPrevious
                      ? () => unawaited(
                            session.playEpisode(session.previousEpisode!),
                          )
                      : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                  color: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  key: PlayerKeys.nextEpisode,
                  tooltip: t.desktop.nextEp,
                  onPressed: session.canNext
                      ? () =>
                          unawaited(session.playEpisode(session.nextEpisode!))
                      : null,
                  icon: const Icon(Icons.skip_next_rounded),
                  color: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                SizedBox(width: gap),
                if (!veryCompact)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      compact
                          ? formatPlayerDuration(session.displayPosition)
                          : '${formatPlayerDuration(session.displayPosition)} / ${formatPlayerDuration(session.duration)}',
                      style:
                          const TextStyle(fontSize: 11.5, color: Colors.white70),
                    ),
                  ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.brand,
                      inactiveTrackColor:
                          Colors.white.withValues(alpha: 0.22),
                      thumbColor: AppColors.brand,
                      overlayColor: AppColors.brand.withValues(alpha: 0.18),
                      trackHeight: 4,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 12),
                    ),
                    child: Slider(
                      key: PlayerKeys.seekSlider,
                      value: session.sliderValue,
                      max: 1.0,
                      onChanged: available ? session.updateScrub : null,
                      onChangeStart:
                          available ? (_) => session.beginScrub() : null,
                      onChangeEnd: available ? (_) => session.endScrub() : null,
                    ),
                  ),
                ),
                SizedBox(width: gap),
                IconButton(
                  key: PlayerKeys.volumeToggle,
                  tooltip: session.muted || session.volume == 0
                      ? t.desktop.unmute
                      : t.desktop.mute,
                  onPressed: available ? session.toggleMute : null,
                  icon: Icon(
                    session.muted || session.volume == 0
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                if (!compact)
                  SizedBox(
                    width: 76,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.brand,
                        inactiveTrackColor:
                            Colors.white.withValues(alpha: 0.22),
                        thumbColor: AppColors.brand,
                        overlayColor: AppColors.brand.withValues(alpha: 0.18),
                        trackHeight: 3,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 5),
                      ),
                      child: Slider(
                        key: PlayerKeys.volumeSlider,
                        value: session.muted ? 0 : session.volume,
                        max: 1.0,
                        onChanged: available ? session.setVolume : null,
                      ),
                    ),
                  ),
                if (!compact)
                  PlayerSpeedMenu(
                    key: PlayerKeys.speedBottom,
                    session: session,
                    tooltip: t.desktop.speed,
                  ),
                IconButton(
                  key: PlayerKeys.episodePanelToggleBottom,
                  tooltip: t.desktop.episodes,
                  onPressed: session.togglePanel,
                  icon: Icon(
                    Icons.playlist_play_rounded,
                    color: session.panelOpen ? AppColors.brand : Colors.white,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  key: PlayerKeys.fullscreen,
                  tooltip: fullscreen
                      ? t.desktop.exitFullscreen
                      : t.player.fullscreen,
                  onPressed: onToggleFullscreen,
                  icon: Icon(
                    fullscreen
                        ? Icons.fullscreen_exit_rounded
                        : Icons.fullscreen_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
