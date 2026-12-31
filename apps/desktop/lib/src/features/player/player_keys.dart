import 'package:material_ui/material_ui.dart';

/// 桌面播放页稳定控件标识，便于 widget 测试定位。
class PlayerKeys {
  PlayerKeys._();

  static const back = ValueKey<String>('desktop_player.back');
  static const autoNext = ValueKey<String>('desktop_player.autoNext');
  static const speedTop = ValueKey<String>('desktop_player.speedTop');
  static const speedBottom = ValueKey<String>('desktop_player.speedBottom');
  static const qualityMenu = ValueKey<String>('desktop_player.qualityMenu');
  static ValueKey<String> qualityOption(String key) =>
      ValueKey<String>('desktop_player.qualityOption.$key');
  static const episodePanelToggleTop =
      ValueKey<String>('desktop_player.episodePanelToggleTop');
  static const episodePanelToggleBottom =
      ValueKey<String>('desktop_player.episodePanelToggleBottom');
  static const episodePanelClose =
      ValueKey<String>('desktop_player.episodePanelClose');
  static const episodeSearch =
      ValueKey<String>('desktop_player.episodeSearch');
  static const episodeSearchClear =
      ValueKey<String>('desktop_player.episodeSearchClear');
  static const episodeRangeMenu =
      ValueKey<String>('desktop_player.episodeRangeMenu');
  static const playPause = ValueKey<String>('desktop_player.playPause');
  static const prevEpisode = ValueKey<String>('desktop_player.prevEpisode');
  static const nextEpisode = ValueKey<String>('desktop_player.nextEpisode');
  static const seekSlider = ValueKey<String>('desktop_player.seekSlider');
  static const volumeToggle = ValueKey<String>('desktop_player.volumeToggle');
  static const volumeSlider = ValueKey<String>('desktop_player.volumeSlider');
  static const fullscreen = ValueKey<String>('desktop_player.fullscreen');
  static const episodePanel = ValueKey<String>('desktop_player.episodePanel');
  static const videoStage = ValueKey<String>('desktop_player.videoStage');
  static const cleanScreen = ValueKey<String>('desktop_player.cleanScreen');
  static const lockScreen = ValueKey<String>('desktop_player.lockScreen');
  static const cleanScreenHint =
      ValueKey<String>('desktop_player.cleanScreenHint');
  static const lockHint = ValueKey<String>('desktop_player.lockHint');
  static const boostCapsule = ValueKey<String>('desktop_player.boostCapsule');
  static const nextEpisodeHint =
      ValueKey<String>('desktop_player.nextEpisodeHint');
  static const episodeGroupMenu =
      ValueKey<String>('desktop_player.episodeGroupMenu');
  static const retry = ValueKey<String>('desktop_player.retry');
  static const errorNext = ValueKey<String>('desktop_player.errorNext');
  static const switchLineRetry =
      ValueKey<String>('desktop_player.switchLineRetry');
  static const errorBack = ValueKey<String>('desktop_player.errorBack');

  static ValueKey<String> episodeTile(int epNum) =>
      ValueKey<String>('desktop_player.episodeTile.$epNum');
  static ValueKey<String> episodeWatched(int epNum) =>
      ValueKey<String>('desktop_player.episodeWatched.$epNum');
}
