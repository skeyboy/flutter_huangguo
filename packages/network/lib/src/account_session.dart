import 'dart:convert';

import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:injectable/injectable.dart';

/// 登录会话（进程内状态 + 本地快照）。
///
/// token 走 Android Keystore / iOS Keychain，用户资料走 SharedPreferences，
/// 冷启动时 [restore] 一次即可还原个人中心的登录态，无需等待网络。
@lazySingleton
class AccountSession {
  AccountSession(this._store);

  final TokenStore _store;

  UserProfile? _user;
  bool _loggedIn = false;

  /// 账号切换 / 退出时递增，供网络请求丢弃过期结果
  int revision = 0;

  UserProfile? get currentUser => _user;
  bool get isLoggedIn => _loggedIn;

  Future<void> restore() async {
    final token = await _store.getToken();
    if (token == null || token.isEmpty) {
      _loggedIn = false;
      _user = null;
      return;
    }
    _loggedIn = true;
    final raw = _store.cachedUserJson;
    if (raw != null && raw.isNotEmpty) {
      try {
        _user = UserProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      } catch (_) {
        _user = null;
      }
    }
  }

  Future<void> saveSession(String token, UserProfile user) async {
    await _store.saveToken(token);
    await _store.saveUserJson(jsonEncode(user.toJson()));
    _user = user;
    _loggedIn = true;
    revision++;
  }

  Future<void> updateUser(UserProfile user) async {
    await _store.saveUserJson(jsonEncode(user.toJson()));
    _user = user;
    revision++;
  }

  Future<void> clear() async {
    await _store.clearToken();
    await _store.clearUserJson();
    _user = null;
    _loggedIn = false;
    revision++;
  }
}
