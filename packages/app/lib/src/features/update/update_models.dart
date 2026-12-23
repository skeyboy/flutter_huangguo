import 'package:flutter_downloader/flutter_downloader.dart';

/// GitHub Release 中的一个可下载资产。
class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.url,
    required this.size,
  });

  final String name;
  final String url;
  final int size;

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) => ReleaseAsset(
        name: (json['name'] as String?) ?? '',
        url: (json['browser_download_url'] as String?) ?? '',
        size: (json['size'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'browser_download_url': url,
        'size': size,
      };

  @override
  String toString() => 'ReleaseAsset($name, $size)';
}

/// GitHub Release 元信息（仅保留更新业务所需字段）。
class ReleaseInfo {
  const ReleaseInfo({
    required this.tag,
    this.name,
    this.notes,
    this.publishedAt,
    this.assets = const [],
  });

  final String tag;
  final String? name;
  final String? notes;
  final String? publishedAt;
  final List<ReleaseAsset> assets;

  factory ReleaseInfo.fromJson(Map<String, dynamic> json) => ReleaseInfo(
        tag: (json['tag_name'] as String?) ?? '',
        name: json['name'] as String?,
        notes: json['body'] as String?,
        publishedAt: json['published_at'] as String?,
        assets: ((json['assets'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ReleaseAsset.fromJson)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'tag_name': tag,
        'name': name,
        'body': notes,
        'published_at': publishedAt,
        'assets': assets.map((a) => a.toJson()).toList(),
      };
}

/// 本地 APK 缓存元信息。
class CachedApk {
  const CachedApk({
    required this.path,
    required this.tag,
    required this.abi,
    required this.url,
    required this.size,
    this.taskId,
    this.completed = false,
    this.createdAt = 0,
  });

  final String path;
  final String tag;
  final String abi;
  final String url;
  final int size;
  final String? taskId;
  final bool completed;
  final int createdAt;

  factory CachedApk.fromJson(Map<String, dynamic> json) => CachedApk(
        path: (json['path'] as String?) ?? '',
        tag: (json['tag'] as String?) ?? '',
        abi: (json['abi'] as String?) ?? '',
        url: (json['url'] as String?) ?? '',
        size: (json['size'] as num?)?.toInt() ?? 0,
        taskId: json['taskId'] as String?,
        completed: (json['completed'] as bool?) ?? false,
        createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'path': path,
        'tag': tag,
        'abi': abi,
        'url': url,
        'size': size,
        'taskId': taskId,
        'completed': completed,
        'createdAt': createdAt,
      };

  CachedApk copyWith({
    String? path,
    String? tag,
    String? abi,
    String? url,
    int? size,
    String? taskId,
    bool? completed,
    int? createdAt,
  }) =>
      CachedApk(
        path: path ?? this.path,
        tag: tag ?? this.tag,
        abi: abi ?? this.abi,
        url: url ?? this.url,
        size: size ?? this.size,
        taskId: taskId ?? this.taskId,
        completed: completed ?? this.completed,
        createdAt: createdAt ?? this.createdAt,
      );
}

/// 更新业务状态。
enum UpdateStatus {
  idle,
  checking,
  available,
  upToDate,
  failed,
  waitingWifi,
  downloading,
  downloaded,
  installing,
}

/// 需要向用户展示的交互提示（一次性消费）。
enum UpdatePrompt {
  /// 每日首次检查发现新版本（用户选择下载 / 忽略 / 稍后）
  newVersion,
  /// 后台下载完成，询问是否安装
  install,
  /// 缺少安装未知应用权限，引导去系统设置
  permissionDenied,
  /// 自动下载时非 Wi-Fi，询问是否使用移动网络
  waitingWifi,
  /// 下载失败
  downloadFailed,
  /// 当前 ABI 没有对应 APK
  noAsset,
}

class UpdateState {
  const UpdateState({
    this.status = UpdateStatus.idle,
    this.release,
    this.asset,
    this.cachedApkPath,
    this.progress = 0,
    this.errorMessage,
    this.wifiOnly = true,
    this.isWifi = false,
    this.hasCachedApk = false,
    this.isNewer = false,
  });

  final UpdateStatus status;
  final ReleaseInfo? release;
  final ReleaseAsset? asset;
  final String? cachedApkPath;
  final int progress;
  final String? errorMessage;
  final bool wifiOnly;
  final bool isWifi;
  final bool hasCachedApk;
  final bool isNewer;

  UpdateState copyWith({
    UpdateStatus? status,
    ReleaseInfo? release,
    bool clearRelease = false,
    ReleaseAsset? asset,
    bool clearAsset = false,
    String? cachedApkPath,
    bool clearCachedApkPath = false,
    int? progress,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? wifiOnly,
    bool? isWifi,
    bool? hasCachedApk,
    bool? isNewer,
  }) {
    return UpdateState(
      status: status ?? this.status,
      release: clearRelease ? null : (release ?? this.release),
      asset: clearAsset ? null : (asset ?? this.asset),
      cachedApkPath:
          clearCachedApkPath ? null : (cachedApkPath ?? this.cachedApkPath),
      progress: progress ?? this.progress,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      wifiOnly: wifiOnly ?? this.wifiOnly,
      isWifi: isWifi ?? this.isWifi,
      hasCachedApk: hasCachedApk ?? this.hasCachedApk,
      isNewer: isNewer ?? this.isNewer,
    );
  }
}

/// 后台下载任务进度事件（从后台 isolate 传回主 isolate）。
class DownloadEvent {
  const DownloadEvent(this.taskId, this.status, this.progress);

  final String taskId;
  final DownloadTaskStatus status;
  final int progress;
}
