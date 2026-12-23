import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'update_models.dart';

/// 更新检查与 APK 缓存的本地持久化（SharedPreferences）。
class UpdateStore {
  UpdateStore(this._prefs);

  final SharedPreferences _prefs;

  static const String keyLastCheckDay = 'hg_update_last_check_day';
  static const String keyIgnoredTag = 'hg_update_ignored_tag';
  static const String keyWifiOnly = 'hg_update_wifi_only';
  static const String keyCachedRelease = 'hg_update_cached_release';
  static const String keyCachedApk = 'hg_update_cached_apk';

  String get todayKey {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }

  /// 每天首次启动才允许自动检查（日期变化时自动放行）。
  bool shouldCheckToday() => _prefs.getString(keyLastCheckDay) != todayKey;

  Future<void> markCheckedToday() => _prefs.setString(keyLastCheckDay, todayKey);

  String? get ignoredTag {
    final value = _prefs.getString(keyIgnoredTag)?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  Future<void> ignoreTag(String tag) => _prefs.setString(keyIgnoredTag, tag);

  Future<void> clearIgnoredTag() => _prefs.remove(keyIgnoredTag);

  /// 自动下载是否仅允许 Wi-Fi（默认 true）。
  bool get wifiOnly => _prefs.getBool(keyWifiOnly) ?? true;

  Future<void> setWifiOnly(bool value) => _prefs.setBool(keyWifiOnly, value);

  ReleaseInfo? get cachedRelease {
    final raw = _prefs.getString(keyCachedRelease);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic> && (map['tag_name'] as String?) != null) {
        return ReleaseInfo.fromJson(map);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveCachedRelease(ReleaseInfo release) =>
      _prefs.setString(keyCachedRelease, jsonEncode(release.toJson()));

  Future<void> clearCachedRelease() => _prefs.remove(keyCachedRelease);

  CachedApk? get cachedApk {
    final raw = _prefs.getString(keyCachedApk);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic> && (map['path'] as String?) != null) {
        return CachedApk.fromJson(map);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveCachedApk(CachedApk apk) =>
      _prefs.setString(keyCachedApk, jsonEncode(apk.toJson()));

  Future<void> clearCachedApk() => _prefs.remove(keyCachedApk);
}
