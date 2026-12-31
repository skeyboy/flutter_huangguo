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
  static const _themeKey = 'hg_app_theme';
  static const _followPhoneRotationKey = 'hg_follow_phone_rotation';
  static const _autoPlayNextKey = 'hg_auto_play_next';
  static const _backgroundPipKey = 'hg_background_pip';
  static const _aliceEnabledKey = 'hg_alice_enabled';
  static const _exitHintSuppressedKey = 'hg_exit_hint_suppressed';
  static const _endRecommendHintKey = 'hg_end_recommend_hint';
  static const _endRecommendLeadKey = 'hg_end_recommend_lead_seconds';

  String? _cachedUserJson;

  /// 账号切换 / 登录 / 登出 / 资料更新时自增，UI 据此丢弃旧会话的异步结果。
  int sessionRevision = 0;

  void bumpSessionRevision() => sessionRevision++;

  Future<String?> getToken() => _secure.read(key: _tokenKey);

  Future<void> saveToken(String token) => _secure.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _secure.delete(key: _tokenKey);

  /// 用户资料 JSON 安全存储（内存缓存 + 安全落盘，避免每次进「我的」都读盘）
  Future<String?> getUserJson() async {
    return _cachedUserJson ??= await _secure.read(key: _userKey);
  }

  Future<void> saveUserJson(String json) async {
    _cachedUserJson = json;
    await _secure.write(key: _userKey, value: json);
  }

  Future<void> clearUserJson() async {
    _cachedUserJson = null;
    await _secure.delete(key: _userKey);
  }

  /// 登录成功后一次性写入 token + 用户资料；登录/登出都会推进 revision。
  Future<void> saveSession(String token, String userJson) async {
    bumpSessionRevision();
    await _secure.write(key: _tokenKey, value: token);
    await saveUserJson(userJson);
  }

  /// 无论服务端登出是否成功，本地会话都必须清除。
  Future<void> clearSession() async {
    bumpSessionRevision();
    await _secure.delete(key: _tokenKey);
    await clearUserJson();
  }

  /// 外观主题偏好（auto / light / dark），SharedPreferences 同步读取。
  String get themePref {
    final raw = _prefs.getString(_themeKey);
    return (raw == 'light' || raw == 'dark') ? raw! : 'auto';
  }

  Future<void> setThemePref(String pref) => _prefs.setString(_themeKey, pref);

  /// 播放页是否跟随手机旋转（默认开启）。
  bool get followPhoneRotation =>
      _prefs.getBool(_followPhoneRotationKey) ?? true;

  Future<void> setFollowPhoneRotation(bool value) =>
      _prefs.setBool(_followPhoneRotationKey, value);

  /// 播放器是否自动连播下一集 / 下一个视频（默认开启）。
  bool get autoPlayNext => _prefs.getBool(_autoPlayNextKey) ?? true;

  Future<void> setAutoPlayNext(bool value) =>
      _prefs.setBool(_autoPlayNextKey, value);

  /// 切换后台时是否以桌面悬浮窗（画中画）继续播放视频（默认开启）。
  bool get backgroundPip => _prefs.getBool(_backgroundPipKey) ?? true;

  Future<void> setBackgroundPip(bool value) =>
      _prefs.setBool(_backgroundPipKey, value);

  /// 是否开启 Alice 网络请求调试悬浮窗（默认关闭，仅调试用途）。
  bool get aliceEnabled => _prefs.getBool(_aliceEnabledKey) ?? false;

  Future<void> setAliceEnabled(bool value) =>
      _prefs.setBool(_aliceEnabledKey, value);

  /// 是否已勾选「不再提示」首页返回退出说明（默认 false，首次按返回时弹窗）。
  bool get exitHintSuppressed =>
      _prefs.getBool(_exitHintSuppressedKey) ?? false;

  Future<void> setExitHintSuppressed(bool value) =>
      _prefs.setBool(_exitHintSuppressedKey, value);

  /// 视频即将播完时是否展示自动推荐小窗（默认开启）。
  bool get endRecommendHint => _prefs.getBool(_endRecommendHintKey) ?? true;

  Future<void> setEndRecommendHint(bool value) =>
      _prefs.setBool(_endRecommendHintKey, value);

  /// 自动推荐小窗距离播放完成的提前秒数（默认 10 秒，限制 5~60 秒）。
  static const int defaultEndRecommendLeadSeconds = 10;
  static const int minEndRecommendLeadSeconds = 5;
  static const int maxEndRecommendLeadSeconds = 60;

  int get endRecommendLeadSeconds {
    final raw = _prefs.getInt(_endRecommendLeadKey);
    if (raw == null ||
        raw < minEndRecommendLeadSeconds ||
        raw > maxEndRecommendLeadSeconds) {
      return defaultEndRecommendLeadSeconds;
    }
    return raw;
  }

  Future<void> setEndRecommendLeadSeconds(int seconds) => _prefs.setInt(
        _endRecommendLeadKey,
        seconds.clamp(minEndRecommendLeadSeconds, maxEndRecommendLeadSeconds),
      );

  /// 32 位十六进制访客标识，持久化为 dx150 信封的 visitor_id
  Future<String> visitorId() async {
    var id = _prefs.getString(_visitorKey);
    if (id == null || id.isEmpty) {
      final seed = DateTime.now().microsecondsSinceEpoch;
      final bytes = List<int>.generate(
          16, (i) => (seed + i * 2654435761) & 0xff);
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
