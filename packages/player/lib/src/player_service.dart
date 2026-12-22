import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:media_kit/media_kit.dart';

/// media_kit 播放器服务封装。
///
/// libmpv 原生支持 HLS + AES-128，直接 open 原始 m3u8（优先直连）。
/// 倍速档位、续播、全屏由外层控制。
@lazySingleton
class PlayerService {
  PlayerService() : _player = Player(
          configuration: const PlayerConfiguration(
            title: 'Huangguo Drama',
            osc: false,
          ),
        );

  final Player _player;
  Player get player => _player;

  bool _initialized = false;
  static bool _mediaKitReady = false;

  /// media_kit 引擎初始化（幂等）：main 在首帧后后台触发，进入播放页时再次兜底。
  /// 即使播放引擎不可用也不阻断 App 其余功能（首页/榜单/搜索等）。
  static Future<void> ensureInitialized() async {
    if (_mediaKitReady) return;
    try {
      MediaKit.ensureInitialized();
      _mediaKitReady = true;
    } catch (e) {
      debugPrint('[HG Player] media_kit init skipped: $e');
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
  }

  /// 播放指定地址（原始 m3u8 直连）
  Future<void> play(String url, {Duration? startAt}) async {
    await _player.open(Media(url), play: true);
    if (startAt != null && startAt.inMilliseconds > 0) {
      await _player.seek(startAt);
    }
  }

  /// 直连失败后切换备用（Worker /raw 代理）
  Future<void> switchToBackup(String proxyUrl) =>
      _player.open(Media(proxyUrl), play: true);

  Future<void> setSpeed(double speed) => _player.setRate(speed);

  Future<void> pause() => _player.pause();

  Future<void> playOrPause() => _player.playOrPause();

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setVolume(double volume) => _player.setVolume(volume * 100);

  Duration get position => _player.state.position;

  Duration get duration => _player.state.duration;

  bool get isPlaying => _player.state.playing;

  Stream<Duration> get positionStream => _player.stream.position;

  Stream<bool> get playingStream => _player.stream.playing;

  Stream<Duration> get durationStream => _player.stream.duration;

  /// 当前媒体是否播放结束
  Stream<bool> get completedStream => _player.stream.completed;

  /// 是否处于缓冲状态（可选用于展示 loading）
  Stream<bool> get bufferingStream => _player.stream.buffering;

  /// 下次解析时的续播位置（由 UI 层持久化）
  Duration resumeAt(String episodeKey) {
    // 预留：从 TokenStore/SharedPreferences 读取
    debugPrint('resumeAt($episodeKey) -> $position');
    return duration - position > const Duration(seconds: 3)
        ? position
        : Duration.zero;
  }

  Future<void> dispose() => _player.dispose();
}
