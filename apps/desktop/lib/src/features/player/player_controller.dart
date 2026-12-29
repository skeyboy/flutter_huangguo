import 'dart:async';

import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';

import '../../di_access.dart' show tryGet;

/// 桌面播放器控制抽象。
///
/// 生产环境由 [PlayerServiceController] 包装 `GetIt` 单例 [PlayerService]；
/// 测试可注入轻量 fake，避免初始化 media_kit 原生库。
abstract interface class DesktopPlayerController {
  /// 底层 media_kit 服务是否可用；为 false 时仅展示占位与提示。
  bool get available;

  /// 供 [HgVideoView] 使用的原生服务；测试 fake 返回 null。
  PlayerService? get nativeService;

  Stream<Duration> get positionStream;
  Stream<Duration> get durationStream;
  Stream<bool> get playingStream;
  Stream<bool> get bufferingStream;
  Stream<bool> get completedStream;
  Stream<String> get errorStream;

  Future<void> ensureInitialized();
  Future<void> play(String url, {Duration? startAt});
  Future<void> seek(Duration position);
  Future<void> setSpeed(double speed);
  Future<void> setVolume(double volume);
  Future<void> pause();
  Future<void> playOrPause();
}

/// [PlayerService] 适配实现。
class PlayerServiceController implements DesktopPlayerController {
  PlayerServiceController(this._service);

  final PlayerService _service;

  @override
  bool get available => true;

  @override
  PlayerService? get nativeService => _service;

  @override
  Stream<Duration> get positionStream => _service.positionStream;

  @override
  Stream<Duration> get durationStream => _service.durationStream;

  @override
  Stream<bool> get playingStream => _service.playingStream;

  @override
  Stream<bool> get bufferingStream => _service.bufferingStream;

  @override
  Stream<bool> get completedStream => _service.completedStream;

  @override
  Stream<String> get errorStream => _service.errorStream;

  @override
  Future<void> ensureInitialized() => PlayerService.ensureInitialized();

  @override
  Future<void> play(String url, {Duration? startAt}) =>
      _service.play(url, startAt: startAt);

  @override
  Future<void> seek(Duration position) => _service.seek(position);

  @override
  Future<void> setSpeed(double speed) => _service.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) => _service.setVolume(volume);

  @override
  Future<void> pause() => _service.pause();

  @override
  Future<void> playOrPause() => _service.playOrPause();
}

/// DI 未注册 [PlayerService] 时的空实现，保证页面不崩溃。
class UnavailablePlayerController implements DesktopPlayerController {
  UnavailablePlayerController._();

  static final UnavailablePlayerController instance =
      UnavailablePlayerController._();

  static final StreamController<Duration> _duration =
      StreamController<Duration>.broadcast();
  static final StreamController<bool> _bool =
      StreamController<bool>.broadcast();
  static final StreamController<String> _error =
      StreamController<String>.broadcast();

  @override
  bool get available => false;

  @override
  PlayerService? get nativeService => null;

  @override
  Stream<Duration> get positionStream => _duration.stream;

  @override
  Stream<Duration> get durationStream => _duration.stream;

  @override
  Stream<bool> get playingStream => _bool.stream;

  @override
  Stream<bool> get bufferingStream => _bool.stream;

  @override
  Stream<bool> get completedStream => _bool.stream;

  @override
  Stream<String> get errorStream => _error.stream;

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> play(String url, {Duration? startAt}) async {}

  @override
  Future<void> seek(Duration position) async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> playOrPause() async {}
}

/// 安全解析播放控制器：注入优先，其次 `GetIt.tryGet` 风格访问。
DesktopPlayerController resolvePlayerController({
  DesktopPlayerController? override,
}) {
  if (override != null) return override;
  final service = tryGet<PlayerService>();
  if (service == null) return UnavailablePlayerController.instance;
  return PlayerServiceController(service);
}

/// 安全解析数据仓库：注入优先，其次 `GetIt.tryGet` 风格访问。
HuangguoRepository? resolveRepository({
  HuangguoRepository? override,
}) =>
    override ?? tryGet<HuangguoRepository>();
