import 'dart:async';
import 'dart:isolate';
import 'dart:io';
import 'dart:ui' show IsolateNameServer;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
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

/// 后台下载回调的 Isolate 端口名。
const String kUpdateDownloadPort = 'hg_update_download_port';

/// 后台 isolate 入口：必须顶层函数 + `@pragma('vm:entry-point')`，否则 release 包会被 tree-shake。
@pragma('vm:entry-point')
void updateDownloadCallback(String id, int status, int progress) {
  final send = IsolateNameServer.lookupPortByName(kUpdateDownloadPort);
  send?.send(<dynamic>[id, status, progress]);
}

/// 版本更新业务中枢：检查 / 决策 / 后台下载 / 缓存复用 / 安装权限 / 安装后清理。
class UpdateService with WidgetsBindingObserver {
  UpdateService({Dio? dio, SharedPreferences? prefs})
      : _dioOverride = dio,
        _prefsOverride = prefs;

  Dio? _dioOverride;
  final SharedPreferences? _prefsOverride;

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

  static const String _userAgent = 'huangguo-flutter-updater';
  static const Duration _requestTimeout = Duration(seconds: 8);

  final ValueNotifier<UpdateState> state = ValueNotifier(const UpdateState());
  final ValueNotifier<UpdatePrompt?> prompt = ValueNotifier<UpdatePrompt?>(null);

  ReceivePort? _receivePort;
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
    _currentAbi = Platform.isAndroid ? UpdateLogic.currentAndroidAbi() : 'unknown';

    try {
      await FlutterDownloader.initialize(debug: false);
      await FlutterDownloader.registerCallback(updateDownloadCallback);
      _receivePort = ReceivePort();
      IsolateNameServer.removePortNameMapping(kUpdateDownloadPort);
      IsolateNameServer.registerPortWithName(
        _receivePort!.sendPort,
        kUpdateDownloadPort,
      );
      _receivePort!.listen((dynamic data) {
        if (data is! List || data.length < 3) return;
        unawaited(_onDownloadEvent(
          DownloadEvent(
            data[0] as String,
            DownloadTaskStatus.fromInt(data[1] as int),
            (data[2] as num).toInt(),
          ),
        ));
      });
    } catch (_) {
      // 后台下载初始化失败时仍保留版本检查与手动跳转能力
    }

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
    if (_receivePort != null) {
      IsolateNameServer.removePortNameMapping(kUpdateDownloadPort);
      _receivePort!.close();
      _receivePort = null;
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
    await _syncDownloadTasks();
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
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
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
      final asset = newer && Platform.isAndroid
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
    if (!Platform.isAndroid) return false;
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

    // Android 13+ 允许下载完成通知
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

    final dir = await _cacheDir();
    final fileName = UpdateLogic.cacheFileName(release.tag, _currentAbi);
    final target = File('$dir/$fileName');
    if (target.existsSync()) target.deleteSync();

    try {
      // 清理同一 URL 的旧任务，避免残留任务占用通知栏或覆盖文件
      final tasks = await FlutterDownloader.loadTasks();
      for (final old in tasks ?? const <DownloadTask>[]) {
        if (old.url == asset.url || old.filename == fileName) {
          await FlutterDownloader.cancel(taskId: old.taskId);
          await FlutterDownloader.remove(
            taskId: old.taskId,
            shouldDeleteContent: false,
          );
        }
      }

      final taskId = await FlutterDownloader.enqueue(
        url: asset.url,
        savedDir: dir,
        fileName: fileName,
        headers: const {'User-Agent': _userAgent},
        showNotification: true,
        openFileFromNotification: false,
        requiresStorageNotLow: true,
        allowCellular: !wifiOnly,
      );
      if (taskId == null || taskId.isEmpty) {
        throw const FormatException('enqueue returned empty taskId');
      }

      final meta = CachedApk(
        path: target.path,
        tag: release.tag,
        abi: _currentAbi,
        url: asset.url,
        size: asset.size,
        taskId: taskId,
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
      return true;
    } catch (e) {
      if (target.existsSync()) target.deleteSync();
      state.value = state.value.copyWith(
        status: UpdateStatus.failed,
        errorMessage: '$e',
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

  Future<void> _onDownloadEvent(DownloadEvent event) async {
    final meta = _cachedApk;
    if (meta == null || meta.taskId != event.taskId) return;
    switch (event.status) {
      case DownloadTaskStatus.enqueued:
      case DownloadTaskStatus.running:
      case DownloadTaskStatus.paused:
        state.value = state.value.copyWith(
          status: UpdateStatus.downloading,
          progress: event.progress,
        );
      case DownloadTaskStatus.complete:
        await _handleDownloadComplete(event.taskId);
      case DownloadTaskStatus.failed:
      case DownloadTaskStatus.canceled:
        await _deleteCachedApk();
        state.value = state.value.copyWith(
          status: UpdateStatus.failed,
          errorMessage: 'download_${event.status.name}',
          hasCachedApk: false,
        );
        prompt.value = UpdatePrompt.downloadFailed;
      case DownloadTaskStatus.undefined:
        break;
    }
  }

  Future<void> _handleDownloadComplete(String taskId) async {
    final tasks = await FlutterDownloader.loadTasks();
    final task = tasks?.cast<DownloadTask?>().firstWhere(
          (t) => t?.taskId == taskId,
          orElse: () => null,
        );
    final meta = _cachedApk;
    if (meta == null || task == null) {
      state.value = state.value.copyWith(status: UpdateStatus.failed);
      prompt.value = UpdatePrompt.downloadFailed;
      return;
    }
    final file = File('${task.savedDir}/${task.filename}');
    final asset = state.value.asset;
    final valid = UpdateLogic.isValidApk(
      file,
      expectedSize: (asset != null && asset.size > 0) ? asset.size : null,
    );
    if (!valid) {
      if (file.existsSync()) file.deleteSync();
      await _deleteCachedApk();
      state.value = state.value.copyWith(
        status: UpdateStatus.failed,
        errorMessage: 'invalid_apk',
        hasCachedApk: false,
      );
      prompt.value = UpdatePrompt.downloadFailed;
      return;
    }

    final done = meta.copyWith(
      path: file.path,
      completed: true,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    _cachedApk = done;
    await store.saveCachedApk(done);
    state.value = state.value.copyWith(
      status: UpdateStatus.downloaded,
      cachedApkPath: file.path,
      hasCachedApk: true,
      progress: 100,
      clearErrorMessage: true,
    );
    prompt.value = UpdatePrompt.install;
  }

  /// 进程重启 / 从后台恢复时，向 flutter_downloader 同步真实任务状态。
  Future<void> _syncDownloadTasks() async {
    final meta = _cachedApk;
    if (meta?.taskId == null) return;
    final tasks = await FlutterDownloader.loadTasks();
    final task = tasks?.cast<DownloadTask?>().firstWhere(
          (t) => t?.taskId == meta!.taskId,
          orElse: () => null,
        );
    if (task == null) return;
    await _onDownloadEvent(
      DownloadEvent(task.taskId, task.status, task.progress),
    );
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
    if (meta != null && meta.taskId != null) {
      try {
        await FlutterDownloader.remove(
          taskId: meta.taskId!,
          shouldDeleteContent: true,
        );
      } catch (_) {}
    } else if (meta != null) {
      final file = File(meta.path);
      if (file.existsSync()) {
        try {
          file.deleteSync();
        } catch (_) {}
      }
    }
    state.value = state.value.copyWith(
      cachedApkPath: null,
      hasCachedApk: false,
      clearCachedApkPath: true,
    );
  }

  /// 取消下载并删除缓存文件。
  Future<void> cancelDownload() async {
    final taskId = _cachedApk?.taskId;
    if (taskId != null) {
      try {
        await FlutterDownloader.cancel(taskId: taskId);
      } catch (_) {}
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
    if (!Platform.isAndroid) return true;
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
    if (!Platform.isAndroid) return false;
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
