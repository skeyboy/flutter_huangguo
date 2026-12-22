import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 登录凭证安全存储（Android 加密保存，来自 uni-app x / HuangguoAPP 实践）
@lazySingleton
class TokenStore {
  TokenStore(this._secure, this._prefs);

  final FlutterSecureStorage _secure;
  final SharedPreferences _prefs;

  static const _tokenKey = 'hg_token';
  static const _userKey = 'hg_user_json';
  static const _visitorKey = 'hg_visitor_id';
  static const _baseKey = 'hg_api_base';
  static const _probeAtKey = 'hg_last_probe_ms';
  static const _remoteEpKey = 'hg_gohome_endpoints';
  static const _remoteEpAtKey = 'hg_gohome_endpoints_at';

  Future<String?> getToken() => _secure.read(key: _tokenKey);

  Future<void> saveToken(String token) =>
      _secure.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _secure.delete(key: _tokenKey);

  /// 用户资料快照（同步读取，供冷启动首帧还原登录态）
  String? get cachedUserJson => _prefs.getString(_userKey);

  Future<void> saveUserJson(String raw) => _prefs.setString(_userKey, raw);

  Future<void> clearUserJson() => _prefs.remove(_userKey);

  /// 32 位十六进制访客标识，持久化为 dx150 信封的 visitor_id
  Future<String> visitorId() async {
    var id = _prefs.getString(_visitorKey);
    if (id == null || id.isEmpty) {
      final seed = DateTime.now().microsecondsSinceEpoch;
      final bytes = List<int>.generate(
        16,
        (i) => (seed + i * 2654435761) & 0xff,
      );
      id = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      await _prefs.setString(_visitorKey, id);
    }
    return id;
  }

  String? getCachedBase() => _prefs.getString(_baseKey);

  Future<void> setBase(String url) => _prefs.setString(_baseKey, url);

  /// 最近一次线路探测成功时间（毫秒时间戳，0 表示无缓存）
  int get lastProbeAt => _prefs.getInt(_probeAtKey) ?? 0;

  Future<void> saveProbeAt(int ms) => _prefs.setInt(_probeAtKey, ms);

  /// 中转拉到的官方线路名单（上次缓存）
  List<String> get cachedEndpoints =>
      _prefs.getStringList(_remoteEpKey) ?? const <String>[];

  /// 中转名单缓存时间（毫秒时间戳，0 表示无缓存）
  int get cachedEndpointsAt => _prefs.getInt(_remoteEpAtKey) ?? 0;

  Future<void> saveEndpoints(List<String> list, int atMs) async {
    await _prefs.setStringList(_remoteEpKey, list);
    await _prefs.setInt(_remoteEpAtKey, atMs);
  }
}
