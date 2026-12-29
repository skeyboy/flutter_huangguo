import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:install_plugin/install_plugin.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/app_version.dart';
import 'update_logic.dart';
import 'update_models.dart';
import 'update_store.dart';

/// 版本更新业务中枢：检查 / 决策 / 应用内下载 / 缓存复用 / 安装权限 / 安装后清理。
///
/// 下载采用进程内 Dio 流式落盘 + 进度回调（不再依赖 flutter_downloader）：
/// WorkManager 后台任务在 Android 14+ 上存在初始化与前台服务限制，且调试包
/// 断言会直接导致入队失败；应用内下载可确定性拿到错误原因并复用同一 Dio 栈。
class UpdateService with WidgetsBindingObserver {
  UpdateService({
    Dio? dio,
    SharedPreferences? prefs,
    Future<String> Function()? cacheDirOverride,
    bool? androidOverride,
    String? abiOverride,
    List<String>? mirrorsOverride,
  })  : _dioOverride = dio,
        _prefsOverride = prefs,
        _cacheDirOverride = cacheDirOverride,
        _androidOverride = androidOverride,
        _abiOverride = abiOverride,
        _mirrorsOverride = mirrorsOverride;

  Dio? _dioOverride;
  final SharedPreferences? _prefsOverride;

  /// 测试可注入的下载镜像前缀列表；为空时使用编译期配置。
  final List<String>? _mirrorsOverride;

  /// 测试可注入的 APK 缓存目录；为空时使用临时目录下的 updates 子目录。
  final Future<String> Function()? _cacheDirOverride;

  /// 测试可注入的平台 / ABI 判定；生产环境按真实运行平台取值。
  final bool? _androidOverride;
  final String? _abiOverride;

  bool get _isAndroid => _androidOverride ?? Platform.isAndroid;

  /// 更新检查使用独立 Dio，避免带业务接口的 Referer / 拦截器污染 GitHub 请求。
  Dio get _dio => _dioOverride ??= Dio(BaseOptions(
        connectTimeout: _requestTimeout,
        receiveTimeout: _requestTimeout,
        sendTimeout: _requestTimeout,
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': _userAgent,
        },
      ));
  UpdateStore get store => _store ??= UpdateStore(_prefsOverride ?? GetIt.I<SharedPreferences>());
  UpdateStore? _store;

  /// 默认更新源为本仓库的 GitHub Release；构建期可用 `--dart-define=HG_UPDATE_REPO=owner/repo` 覆盖。
  static const String updateRepo = String.fromEnvironment(
    'HG_UPDATE_REPO',
    defaultValue: 'skeyboy/flutter_huangguo',
  );

  static const String releaseApi =
      'https://api.github.com/repos/$updateRepo/releases/latest';

  /// 下载镜像前缀（逗号分隔），仅在直连 GitHub 资产域失败时按顺序回退。
  /// GitHub Release 资产会 302 到 `release-assets.githubusercontent.com`，
  /// 该域名在部分网络会被 DNS 污染/阻断（实测设备侧 443 直接连接失败），
  /// 镜像以「前缀 + 原始下载地址」的形式转发同一份 APK。
  ///
  /// 可用 `--dart-define=HG_UPDATE_MIRRORS=https://a/,https://b/` 覆盖；
  /// 传 `none` 可关闭镜像回退（只走 GitHub 直连）。
  static const String _mirrorsEnv = String.fromEnvironment('HG_UPDATE_MIRRORS');
  static const String defaultMirrors =
      'https://gh-proxy.com/,https://ghproxy.net/';

  /// 解析逗号分隔的镜像前缀；空项忽略，`none` 表示停用。
  static List<String> parseMirrors(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty || value.toLowerCase() == 'none') return const [];
    return value
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<String> get _mirrors =>
      _mirrorsOverride ?? parseMirrors(_mirrorsEnv.isEmpty ? defaultMirrors : _mirrorsEnv);

  /// 下载候选地址：第一个是 GitHub 原始地址，随后是各镜像前缀拼接的地址。
  static List<String> downloadCandidates(
    String originalUrl,
    List<String> mirrors,
  ) {
    final seen = <String>{originalUrl};
    final urls = <String>[originalUrl];
    for (final m in mirrors) {
      final prefix = m.endsWith('/') ? m : '$m/';
      final uri = '$prefix$originalUrl';
      if (seen.add(uri)) urls.add(uri);
    }
    return urls;
  }

  static const String _userAgent = 'huangguo-flutter-updater';
  static const Duration _requestTimeout = Duration(seconds: 8);

  final ValueNotifier<UpdateState> state = ValueNotifier(const UpdateState());
  final ValueNotifier<UpdatePrompt?> prompt = ValueNotifier<UpdatePrompt?>(null);

  CancelToken? _downloadCancel;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _initialized = false;
  bool _checking = false;
  bool _cleanupAfterInstall = false;
  String _currentVersion = appVersion;
  String _currentAbi = 'unknown';
  CachedApk? _cachedApk;

  String get currentVersion => _currentVersion;
  String get currentVersionLabel => 'v$_currentVersion';
  String get currentAbi => _currentAbi;
  CachedApk? get cachedApk => _cachedApk;
  bool get isWifi => state.value.isWifi;

  /// 初始化后台下载组件、状态恢复、生命周期监听；应在 runApp 前 await。
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _refreshVersion();
    _currentAbi =
        _isAndroid ? (_abiOverride ?? UpdateLogic.currentAndroidAbi()) : 'unknown';

    _connectivitySub = Connectivity().onConnectivityChanged.listen(
          (results) => unawaited(_onConnectivityChanged(results)),
          onError: (_) {},
        );

    WidgetsBinding.instance.addObserver(this);

    await _purgeObsoleteCache();
    await _restoreCachedState();
    await detectInstalledUpdate();
  }

  /// 每次恢复前台时刷新版本并清理安装完成的缓存。
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle != AppLifecycleState.resumed) return;
    unawaited(_onResumed());
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    final token = _downloadCancel;
    _downloadCancel = null;
    if (token != null && !token.isCancelled) {
      token.cancel('disposed');
    }
    state.dispose();
    prompt.dispose();
    _initialized = false;
  }

  Future<void> _refreshVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) _currentVersion = info.version.trim();
    } catch (_) {
      _currentVersion = appVersion;
    }
  }

  Future<void> _onResumed() async {
    await _refreshVersion();
    // 系统安装器可能在后台完成安装，回到前台时按真实版本清理缓存
    if (_cleanupAfterInstall || _cachedApk?.completed == true) {
      await detectInstalledUpdate();
      _cleanupAfterInstall = false;
    }
    final results = await Connectivity().checkConnectivity();
    await _onConnectivityChanged(results);
  }

  Future<bool> _isWifiNow() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return _hasWifi(results);
    } catch (_) {
      return false;
    }
  }

  static bool _hasWifi(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.wifi) ||
      results.contains(ConnectivityResult.ethernet);

  Future<void> _onConnectivityChanged(List<ConnectivityResult> results) async {
    final wifi = _hasWifi(results);
    state.value = state.value.copyWith(isWifi: wifi);
    // 自动下载被 Wi-Fi 门禁拦下后，一旦连上 Wi-Fi 自动续跑
    if (wifi &&
        state.value.status == UpdateStatus.waitingWifi &&
        state.value.release != null) {
      await startDownload(release: state.value.release!, wifiOnlyOverride: true);
    }
  }

  Future<String> _cacheDir() async {
    final path = _cacheDirOverride != null
        ? await _cacheDirOverride()
        : '${(await getTemporaryDirectory()).path}/updates';
    final dir = Directory(path);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir.path;
  }

  /// 从 GitHub 拉取最新 Release 并判断是否有新版本。
  /// 返回 null 表示已是最新或请求失败；[manual] 为 true 时失败会保留失败态供 UI 提示。
  Future<ReleaseInfo?> fetchLatest({bool manual = false}) async {
    if (_checking) return null;
    _checking = true;
    state.value = state.value
        .copyWith(status: UpdateStatus.checking, clearErrorMessage: true);
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        releaseApi,
        options: Options(
          headers: {
            'Accept': 'application/vnd.github+json',
            'User-Agent': _userAgent,
          },
          connectTimeout: _requestTimeout,
          receiveTimeout: _requestTimeout,
          sendTimeout: _requestTimeout,
        ),
      );
      final data = response.data;
      if (data == null) throw const FormatException('empty release body');
      final release = ReleaseInfo.fromJson(data);
      if (release.tag.isEmpty) throw const FormatException('missing tag_name');

      final newer = UpdateLogic.isNewerVersion(release.tag, _currentVersion);
      final asset = newer && _isAndroid
          ? UpdateLogic.pickApkAsset(release.assets, _currentAbi)
          : null;
      final cached = (asset != null) ? _validCachedApk(release.tag, asset) : null;

      await store.saveCachedRelease(release);
      await store.markCheckedToday();

      state.value = state.value.copyWith(
        status: newer ? UpdateStatus.available : UpdateStatus.upToDate,
        release: release,
        asset: asset,
        cachedApkPath: cached?.path,
        clearCachedApkPath: cached == null,
        hasCachedApk: cached != null,
        isNewer: newer,
        progress: 0,
        clearErrorMessage: true,
      );
      return newer ? release : null;
    } catch (e) {
      state.value = state.value.copyWith(
        status: manual ? UpdateStatus.failed : state.value.status,
        errorMessage: '$e',
      );
      // 每日检查失败不写 todayKey，下次启动可重试
      return null;
    } finally {
      _checking = false;
    }
  }

  /// 每天首次启动自动检查；发现新版本且未被忽略时发出 [UpdatePrompt.newVersion]。
  Future<ReleaseInfo?> checkOnStartup() async {
    if (!store.shouldCheckToday()) return null;
    final release = await fetchLatest(manual: false);
    if (release == null) return null;
    if (store.ignoredTag == release.tag) return null;
    prompt.value = UpdatePrompt.newVersion;
    return release;
  }

  /// 手动检查（忽略 ignoredTag）；由调用方展示结果。
  Future<ReleaseInfo?> checkManually() => fetchLatest(manual: true);

  /// 用户选择「忽略此版本」。
  Future<void> ignoreCurrentVersion() async {
    final tag = state.value.release?.tag;
    if (tag != null && tag.isNotEmpty) await store.ignoreTag(tag);
    prompt.value = null;
  }

  /// 用户选择「稍后」：仅关闭本次提示，明天首启再检查。
  void dismissPrompt() {
    prompt.value = null;
  }

  Future<void> setWifiOnly(bool value) async {
    await store.setWifiOnly(value);
    state.value = state.value.copyWith(wifiOnly: value);
  }

  /// 启动 APK 下载（优先复用完整缓存；后台下载受 Wi-Fi 门禁约束）。
  Future<bool> startDownload({
    required ReleaseInfo release,
    bool? wifiOnlyOverride,
  }) async {
    if (!_isAndroid) return false;
    final asset = UpdateLogic.pickApkAsset(release.assets, _currentAbi);
    if (asset == null) {
      state.value = state.value.copyWith(
        status: UpdateStatus.failed,
        errorMessage: 'no_asset',
      );
      prompt.value = UpdatePrompt.noAsset;
      return false;
    }

    state.value = state.value.copyWith(release: release, asset: asset);

    // 缓存命中：已下载过同版本同架构的完整 APK，直接复用
    final cached = _validCachedApk(release.tag, asset);
    if (cached != null) {
      _cachedApk = cached;
      await store.saveCachedApk(cached);
      state.value = state.value.copyWith(
        status: UpdateStatus.downloaded,
        cachedApkPath: cached.path,
        hasCachedApk: true,
        progress: 100,
        clearErrorMessage: true,
      );
      prompt.value = UpdatePrompt.install;
      return true;
    }

    final wifiOnly = wifiOnlyOverride ?? store.wifiOnly;
    final nowWifi = await _isWifiNow();
    state.value = state.value.copyWith(isWifi: nowWifi, wifiOnly: wifiOnly);
    if (wifiOnly && !nowWifi) {
      state.value = state.value.copyWith(status: UpdateStatus.waitingWifi);
      prompt.value = UpdatePrompt.waitingWifi;
      return false;
    }

    // Android 13+ 允许下载完成通知；权限被拒/通道不可用不阻断下载
    try {
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {}

    final dir = await _cacheDir();
    final fileName = UpdateLogic.cacheFileName(release.tag, _currentAbi);
    final target = File('$dir/$fileName');

    try {
      if (target.existsSync()) target.deleteSync();
      final meta = CachedApk(
        path: target.path,
        tag: release.tag,
        abi: _currentAbi,
        url: asset.url,
        size: asset.size,
        completed: false,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      _cachedApk = meta;
      await store.saveCachedApk(meta);
      state.value = state.value.copyWith(
        status: UpdateStatus.downloading,
        cachedApkPath: target.path,
        hasCachedApk: false,
        progress: 0,
        clearErrorMessage: true,
      );
      unawaited(_runDownload(meta, asset, target));
      return true;
    } catch (e) {
      _removeFile(target);
      state.value = state.value.copyWith(
        status: UpdateStatus.failed,
        errorMessage: '$e',
        hasCachedApk: false,
      );
      prompt.value = UpdatePrompt.downloadFailed;
      return false;
    }
  }

  CachedApk? _validCachedApk(String tag, ReleaseAsset asset) {
    final meta = store.cachedApk;
    if (meta == null || meta.tag != tag || meta.abi != _currentAbi) return null;
    if (meta.url != asset.url) return null;
    final file = File(meta.path);
    if (!UpdateLogic.isValidApk(file, expectedSize: asset.size)) return null;
    return meta.copyWith(completed: true);
  }

  /// 进程内流式下载 APK：按「GitHub 直连 → 镜像回退」的候选顺序依次尝试，
  /// Dio 自动跟随 302 到实际资产域名，按已接收字节更新进度；
  /// 每个候选下载完成后校验大小与 ZIP 魔数，全部失败才进入失败态。
  Future<void> _runDownload(
    CachedApk meta,
    ReleaseAsset asset,
    File target,
  ) async {
    final token = CancelToken();
    final previous = _downloadCancel;
    if (previous != null && !previous.isCancelled) {
      previous.cancel('superseded');
    }
    _downloadCancel = token;
    bool stillActive() => identical(_downloadCancel, token);
    final candidates = downloadCandidates(asset.url, _mirrors);
    var lastReason = 'download_unknown';
    try {
      for (var i = 0; i < candidates.length; i++) {
        if (!stillActive()) return;
        final url = candidates[i];
        if (i > 0) {
          debugPrint('[HG Update] retry with mirror ${i}/${candidates.length - 1}: $url');
          _removeFile(target);
          state.value = state.value.copyWith(progress: 0, clearErrorMessage: true);
        }
        try {
          await _dio.download(
            url,
            target.path,
            cancelToken: token,
            deleteOnError: true,
            options: Options(
              headers: {
                'Accept': 'application/octet-stream',
                'User-Agent': _userAgent,
              },
              sendTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(minutes: 5),
            ),
            onReceiveProgress: (received, total) {
              if (!stillActive()) return;
              final denom = total > 0 ? total : asset.size;
              if (denom <= 0) return;
              final value = ((received * 100) / denom).clamp(0, 99).toInt();
              if (value != state.value.progress) {
                state.value = state.value.copyWith(progress: value);
              }
            },
          );
        } on DioException catch (e) {
          _removeFile(target);
          if (!stillActive() || CancelToken.isCancel(e)) return;
          lastReason = 'download_${e.type.name}';
          debugPrint('[HG Update] download attempt ${i + 1} failed: $lastReason ($url)');
          continue;
        } catch (e) {
          _removeFile(target);
          if (!stillActive()) return;
          lastReason = '$e';
          debugPrint('[HG Update] download attempt ${i + 1} failed: $lastReason ($url)');
          continue;
        }
        if (!stillActive()) {
          _removeFile(target);
          return;
        }
        final valid = UpdateLogic.isValidApk(
          target,
          expectedSize: asset.size > 0 ? asset.size : null,
        );
        if (!valid) {
          _removeFile(target);
          lastReason = 'invalid_apk';
          debugPrint('[HG Update] download attempt ${i + 1} returned invalid apk ($url)');
          continue;
        }
        final done = meta.copyWith(
          completed: true,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        );
        _cachedApk = done;
        await store.saveCachedApk(done);
        if (!stillActive()) return;
        state.value = state.value.copyWith(
          status: UpdateStatus.downloaded,
          cachedApkPath: target.path,
          hasCachedApk: true,
          progress: 100,
          clearErrorMessage: true,
        );
        prompt.value = UpdatePrompt.install;
        return;
      }
      await _failDownload(meta, lastReason);
    } finally {
      if (stillActive()) {
        _downloadCancel = null;
      }
    }
  }

  Future<void> _failDownload(CachedApk meta, String reason) async {
    debugPrint('[HG Update] download failed: $reason');
    if (_cachedApk?.path == meta.path) {
      _cachedApk = null;
      try {
        await store.clearCachedApk();
      } catch (_) {}
    }
    state.value = state.value.copyWith(
      status: UpdateStatus.failed,
      errorMessage: reason,
      progress: 0,
      hasCachedApk: false,
      clearCachedApkPath: true,
    );
    prompt.value = UpdatePrompt.downloadFailed;
  }

  static void _removeFile(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } catch (_) {}
  }

  Future<void> _restoreCachedState() async {
    final meta = store.cachedApk;
    if (meta == null) return;
    final release = store.cachedRelease;
    if (release == null || release.tag != meta.tag) {
      await _deleteCachedApk();
      return;
    }
    final asset = UpdateLogic.pickApkAsset(release.assets, _currentAbi);
    if (asset == null || asset.url != meta.url) {
      await _deleteCachedApk();
      return;
    }
    _cachedApk = meta;
    final valid = UpdateLogic.isValidApk(File(meta.path), expectedSize: asset.size);
    state.value = state.value.copyWith(
      release: release,
      asset: asset,
      cachedApkPath: valid ? meta.path : null,
      hasCachedApk: valid && meta.completed,
      progress: valid && meta.completed ? 100 : 0,
      wifiOnly: store.wifiOnly,
      isNewer: UpdateLogic.isNewerVersion(release.tag, _currentVersion),
    );
  }

  /// 已升级到目标版本（或更高）时删除缓存 APK。
  Future<void> detectInstalledUpdate() async {
    final meta = _cachedApk ?? store.cachedApk;
    if (meta == null) return;
    if (UpdateLogic.isNewerVersion(meta.tag, _currentVersion)) return;
    await _deleteCachedApk();
    state.value = state.value.copyWith(
      status: UpdateStatus.idle,
      cachedApkPath: null,
      hasCachedApk: false,
      isNewer: false,
      clearErrorMessage: true,
    );
  }

  /// 清理过期缓存（非当前记录且超过 7 天的 APK）。
  Future<void> _purgeObsoleteCache() async {
    try {
      final dir = Directory(await _cacheDir());
      final cutoff = DateTime.now()
          .subtract(const Duration(days: 7))
          .millisecondsSinceEpoch;
      final keep = store.cachedApk?.path;
      for (final entity in dir.listSync()) {
        if (entity is! File || !entity.path.endsWith('.apk')) continue;
        if (entity.path == keep) continue;
        if (entity.statSync().modified.millisecondsSinceEpoch < cutoff) {
          entity.deleteSync();
        }
      }
    } catch (_) {}
  }

  Future<void> _deleteCachedApk() async {
    final meta = _cachedApk ?? store.cachedApk;
    _cachedApk = null;
    await store.clearCachedApk();
    if (meta != null) _removeFile(File(meta.path));
    state.value = state.value.copyWith(
      cachedApkPath: null,
      hasCachedApk: false,
      clearCachedApkPath: true,
    );
  }

  /// 取消下载并删除缓存文件。
  Future<void> cancelDownload() async {
    final token = _downloadCancel;
    _downloadCancel = null;
    if (token != null && !token.isCancelled) {
      token.cancel('user_cancelled');
    }
    await _deleteCachedApk();
    state.value = state.value.copyWith(
      status: UpdateStatus.idle,
      progress: 0,
      clearErrorMessage: true,
    );
    prompt.value = null;
  }

  /// 主动清理已安装缓存（如安装完成回到前台时调用）。
  Future<void> clearInstalledCache() => detectInstalledUpdate();

  /// 检查 / 申请「安装未知应用」权限；未授予时发出权限引导提示。
  Future<bool> ensureInstallPermission() async {
    if (!_isAndroid) return true;
    final status = await Permission.requestInstallPackages.status;
    if (status.isGranted) return true;
    final requested = await Permission.requestInstallPackages.request();
    if (!requested.isGranted) {
      prompt.value = UpdatePrompt.permissionDenied;
    }
    return requested.isGranted;
  }

  /// 打开系统「安装未知应用」设置页（权限说明弹窗的「去设置」按钮）。
  Future<void> openInstallSettings() => openAppSettings();

  /// 安装已缓存的 APK；成功后自动安排缓存清理。
  Future<bool> installCachedApk() async {
    if (!_isAndroid) return false;
    final meta = _cachedApk ?? store.cachedApk;
    if (meta == null || !UpdateLogic.isValidApk(File(meta.path))) {
      await _deleteCachedApk();
      state.value = state.value.copyWith(
        status: UpdateStatus.failed,
        errorMessage: 'invalid_apk',
      );
      prompt.value = UpdatePrompt.downloadFailed;
      return false;
    }
    if (!await ensureInstallPermission()) return false;

    state.value = state.value.copyWith(status: UpdateStatus.installing);
    try {
      final result = await InstallPlugin.install(meta.path);
      final ok = result['isSuccess'] == true;
      if (!ok) {
        final msg = '${result['errorMessage'] ?? ''}';
        state.value = state.value.copyWith(
          status: UpdateStatus.downloaded,
          errorMessage: msg,
        );
        if (msg.toLowerCase().contains('permission')) {
          prompt.value = UpdatePrompt.permissionDenied;
        }
        return false;
      }
      _cleanupAfterInstall = true;
      // 系统安装器会异步读取 APK，延迟 + onResume 双重兜底清理，避免安装中断
      unawaited(Future<void>.delayed(
        const Duration(seconds: 15),
        () async {
          await _refreshVersion();
          await detectInstalledUpdate();
          _cleanupAfterInstall = false;
        },
      ));
      state.value = state.value.copyWith(
        status: UpdateStatus.installing,
        clearErrorMessage: true,
      );
      prompt.value = null;
      return true;
    } catch (e) {
      state.value = state.value.copyWith(
        status: UpdateStatus.downloaded,
        errorMessage: '$e',
      );
      return false;
    }
  }
}
