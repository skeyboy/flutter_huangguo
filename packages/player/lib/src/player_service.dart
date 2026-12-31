import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:media_kit/media_kit.dart';

import 'playback_source_guard.dart';
import 'video_poster_cache.dart';

/// media_kit 播放器服务封装。
///
/// libmpv 原生支持 HLS + AES-128，直接 open 原始 m3u8（优先直连）。
/// 倍速档位、续播、全屏由外层控制。
@lazySingleton
class PlayerService {
  PlayerService()
      : _player = Player(
          configuration: const PlayerConfiguration(
            title: 'Huangguo Drama',
            osc: false,
          ),
        ) {
    // 播放中错误会清空已打开源标记，确保下次 play 必定重新 open。
    _errorSubscription = _player.stream.error.listen((_) {
      _hasError = true;
      _currentUrl = null;
    });
  }

  final Player _player;
  Player get player => _player;

  StreamSubscription<String>? _errorSubscription;
  String? _currentUrl;
  bool _hasError = false;
  bool _disposed = false;

  /// 当前已打开的媒体地址（供上层诊断；出错或 dispose 后为 null）。
  String? get currentUrl => _currentUrl;

  bool _initialized = false;
  static bool _mediaKitReady = false;

  /// 每次 [play] / [switchToBackup] 打开新媒体时递增。
  /// 画面层据此判断「当前媒体的首帧」，避免切集时沿用了旧视频的首帧信号。
  int _playGeneration = 0;
  int get playGeneration => _playGeneration;

  final StreamController<int> _playGenerationController =
      StreamController<int>.broadcast();

  /// 每次打开新媒体时同步发出新的代数，供画面层即时重新等待首帧
  Stream<int> get playGenerationStream => _playGenerationController.stream;

  void _bumpPlayGeneration() {
    _playGeneration++;
    if (!_playGenerationController.isClosed) {
      _playGenerationController.add(_playGeneration);
    }
  }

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

  /// 播放指定地址（原始 m3u8 直连）。
  ///
  /// 同源重复起播时复用已打开媒体，只按需 seek 并恢复播放，不重拉流、
  /// 不递增 [playGeneration]；不同 URL 或出错后仍会重新 open 并发射首帧代数。
  Future<void> play(String url, {Duration? startAt}) async {
    final canReuse = shouldReuseOpenedSource(
      currentUrl: _currentUrl ?? '',
      incomingUrl: url,
      startAt: startAt,
      currentPosition: position,
      hasError: _hasError,
    );
    if (canReuse) {
      if (startAt != null && startAt.inMilliseconds > 0) {
        await _player.seek(startAt);
      }
      await _player.play();
      return;
    }
    _bumpPlayGeneration();
    await _player.open(Media(url), play: true);
    _currentUrl = url;
    _hasError = false;
    if (startAt != null && startAt.inMilliseconds > 0) {
      await _player.seek(startAt);
    }
  }

  /// 直连失败后切换备用（Worker /raw 代理）
  Future<void> switchToBackup(String proxyUrl) async {
    _bumpPlayGeneration();
    await _player.open(Media(proxyUrl), play: true);
    _currentUrl = proxyUrl;
    _hasError = false;
  }

  Future<void> setSpeed(double speed) => _player.setRate(speed);

  Future<void> pause() => _player.pause();

  Future<void> playOrPause() => _player.playOrPause();

  /// 恢复当前媒体播放（不重新 open），供悬浮窗「继续播放」使用。
  Future<void> resume() => _player.play();

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setVolume(double volume) => _player.setVolume(volume * 100);

  /// 从当前已真实出帧的主播放器截取关键帧并回填 poster 缓存。
  ///
  /// 离屏 libmpv 实例在 Android 上无法稳定读回 screenshot-raw，
  /// 因此主播放器首帧到达后再落盘；失败静默，不影响播放。
  Future<void> cacheCurrentFrameAsPoster(
    String key, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    try {
      final bytes = await _player
          .screenshot(format: 'image/jpeg')
          .timeout(timeout);
      await VideoPosterCache.instance.putBytes(key, bytes);
    } catch (_) {}
  }

  Duration get position => _player.state.position;

  Duration get duration => _player.state.duration;

  bool get isPlaying => _player.state.playing;

  Stream<Duration> get positionStream => _player.stream.position;

  Stream<bool> get playingStream => _player.stream.playing;

  Stream<Duration> get durationStream => _player.stream.duration;

  /// 当前媒体是否播放结束
  Stream<bool> get completedStream => _player.stream.completed;

  /// libmpv 播放中错误日志（分片 404 / 解码错误 / 鉴权失效等）。
  /// `open()` 的 Future 不会立即 reject 这些错误，控制层需订阅以识别静默卡死。
  Stream<String> get errorStream => _player.stream.error;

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

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _errorSubscription?.cancel();
    _errorSubscription = null;
    _currentUrl = null;
    if (!_playGenerationController.isClosed) {
      await _playGenerationController.close();
    }
    await _player.dispose();
  }
}
