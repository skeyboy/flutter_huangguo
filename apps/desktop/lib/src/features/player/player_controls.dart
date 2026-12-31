import 'dart:async';

import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';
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
      builder: (context, _) {
        final speed = session.effectiveSpeed;
        final boosted = session.tempBoost;
        final speedColor = boosted ? AppColors.amber : Colors.white;
        // 长按临时 2× 倍速：以琥珀色与快进图标区分，文案不新增 l10n key。
        final speedText = boosted
            ? '${speed.toStringAsFixed(1)}x · ${Translations.of(context).player.tempBoost}'
            : '${speed}x';
        return PopupMenuButton<double>(
          tooltip: tooltip,
          initialValue: session.speed,
          color: scheme.surface,
          onSelected: session.setSpeed,
          itemBuilder: (context) => [
            for (final item in HgApiConfig.playbackSpeeds)
              PopupMenuItem<double>(value: item, child: Text('${item}x')),
          ],
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: 6,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (boosted) ...[
                  const Icon(
                    Icons.fast_forward_rounded,
                    size: 14,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  speedText,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: speedColor,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 真实 HLS 清晰度菜单：仅当主清单解析出多个档位时可切换；
/// 单流时只展示「自动」静态标签，不伪造可切换档位。
class PlayerQualityMenu extends StatelessWidget {
  const PlayerQualityMenu({super.key, required this.session});

  final PlayerSession session;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final label = session.selectedQualityLabel ?? t.player.auto;
        final style = TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: session.selectedQualityLabel == null
              ? Colors.white60
              : AppColors.brand,
        );
        if (!session.canSwitchQuality) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(label, style: style),
          );
        }
        return PopupMenuButton<String>(
          tooltip: t.player.quality,
          initialValue: session.qualityKey,
          color: Theme.of(context).colorScheme.surface,
          onSelected: session.setQuality,
          itemBuilder: (context) => [
            PopupMenuItem<String>(
              key: PlayerKeys.qualityOption(kAutoQualityKey),
              value: kAutoQualityKey,
              child: Text(t.player.auto),
            ),
            for (final variant in session.qualityVariants)
              PopupMenuItem<String>(
                key: PlayerKeys.qualityOption(variant.key),
                value: variant.key,
                child: Text(variant.label),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.hd_rounded, size: 13, color: Colors.white70),
                const SizedBox(width: 2),
                Text(label, style: style),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 底部控制条上的清屏 / 防误触锁定按钮使用独立 key，
/// 避免与顶栏同功能按钮（PlayerKeys.cleanScreen / lockScreen）重复。
const _kCleanScreenBottom = ValueKey<String>('desktop_player.cleanScreenBottom');
const _kLockScreenBottom = ValueKey<String>('desktop_player.lockScreenBottom');

/// 底部悬浮控制栏：播放/切集/进度拖动/音量/倍速/选集/清屏/锁屏/全屏。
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
          // 展开选集抽屉后视频区约 430~500px：收起音量条与底部倍速菜单；
          // 更窄时再收起时长与次要按钮，避免 RenderFlex overflow。
          final compact = constraints.maxWidth < 700;
          final veryCompact = constraints.maxWidth < 430;
          final gap = compact ? 4.0 : 8.0;

          IconButton iconButton({
            required ValueKey<String> buttonKey,
            required String tooltip,
            required IconData icon,
            required VoidCallback? onPressed,
            Color? color,
          }) {
            return IconButton(
              key: buttonKey,
              tooltip: tooltip,
              onPressed: onPressed,
              icon: Icon(icon, color: color ?? Colors.white, size: 20),
              visualDensity: VisualDensity.compact,
            );
          }

          return Container(
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.stageElevated.withValues(alpha: 0.92),
            ),
            padding:
                EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: 6),
            child: Row(
              children: [
                iconButton(
                  buttonKey: PlayerKeys.playPause,
                  tooltip: session.playing ? t.desktop.pause : t.desktop.play,
                  onPressed: available ? session.togglePlay : null,
                  icon: session.playing
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
                if (!veryCompact) ...[
                  iconButton(
                    buttonKey: PlayerKeys.prevEpisode,
                    tooltip: t.desktop.prevEp,
                    onPressed: session.canPrevious
                        ? () => unawaited(
                              session.playEpisode(session.previousEpisode!),
                            )
                        : null,
                    icon: Icons.skip_previous_rounded,
                  ),
                  iconButton(
                    buttonKey: PlayerKeys.nextEpisode,
                    tooltip: t.desktop.nextEp,
                    onPressed: session.canNext
                        ? () =>
                            unawaited(session.playEpisode(session.nextEpisode!))
                        : null,
                    icon: Icons.skip_next_rounded,
                  ),
                ],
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
                      onChanged: available
                          ? (value) {
                              session.updateScrub(value);
                              session.showControls();
                            }
                          : null,
                      onChangeStart: available
                          ? (_) {
                              session.beginScrub();
                              session.showControls();
                            }
                          : null,
                      onChangeEnd: available
                          ? (_) {
                              session.endScrub();
                              session.scheduleControlsHide();
                            }
                          : null,
                    ),
                  ),
                ),
                SizedBox(width: gap),
                if (!veryCompact) ...[
                  iconButton(
                    buttonKey: PlayerKeys.volumeToggle,
                    tooltip: session.muted || session.volume == 0
                        ? t.desktop.unmute
                        : t.desktop.mute,
                    onPressed: available ? session.toggleMute : null,
                    icon: session.muted || session.volume == 0
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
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
                  PlayerQualityMenu(key: PlayerKeys.qualityMenu, session: session),
                ],
                iconButton(
                  buttonKey: PlayerKeys.episodePanelToggleBottom,
                  tooltip: t.desktop.episodes,
                  onPressed: session.togglePanel,
                  icon: Icons.playlist_play_rounded,
                  color: session.panelOpen ? AppColors.brand : Colors.white,
                ),
                iconButton(
                  buttonKey: _kCleanScreenBottom,
                  tooltip: session.cleanScreen ? '退出清屏' : '清屏',
                  onPressed: session.toggleCleanScreen,
                  icon: session.cleanScreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.clean_hands_rounded,
                  color: session.cleanScreen ? AppColors.brand : Colors.white,
                ),
                iconButton(
                  buttonKey: _kLockScreenBottom,
                  tooltip: session.locked ? t.player.unlock : t.player.lock,
                  onPressed: session.toggleLocked,
                  icon: session.locked
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  color: session.locked ? AppColors.brand : Colors.white,
                ),
                iconButton(
                  buttonKey: PlayerKeys.fullscreen,
                  tooltip: fullscreen
                      ? t.desktop.exitFullscreen
                      : t.player.fullscreen,
                  onPressed: onToggleFullscreen,
                  icon: fullscreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
