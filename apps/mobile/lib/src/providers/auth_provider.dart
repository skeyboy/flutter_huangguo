import 'dart:async';
import 'dart:convert';

import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'library_sync.dart';

part 'auth_provider.g.dart';

/// 会话状态：用户资料 + 登录态 + revision（账号切换时让旧异步结果失效）。
class AuthState {
  const AuthState({
    required this.user,
    required this.loggedIn,
    required this.revision,
    this.unread = 0,
  });

  final UserProfile? user;
  final bool loggedIn;
  final int revision;
  final int unread;

  AuthState copyWith({
    UserProfile? user,
    bool? loggedIn,
    int? revision,
    int? unread,
  }) {
    return AuthState(
      user: user ?? this.user,
      loggedIn: loggedIn ?? this.loggedIn,
      revision: revision ?? this.revision,
      unread: unread ?? this.unread,
    );
  }
}

/// 账号状态：冷启动从安全存储恢复，并尝试用 /me 刷新云端资料。
@riverpod
class AuthNotifier extends _$AuthNotifier {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();
  TokenStore get _store => GetIt.I<TokenStore>();

  @override
  Future<AuthState> build() async {
    final token = await _store.getToken();
    final loggedIn = token != null && token.isNotEmpty;
    final user = await _cachedUser();
    if (!loggedIn) {
      return AuthState(
        user: null,
        loggedIn: false,
        revision: _store.sessionRevision,
      );
    }
    UserProfile? fresh = user;
    try {
      fresh = await _repo.me();
      await _store.saveUserJson(jsonEncode(fresh.toJson()));
    } on AuthFailure {
      // EdgeClient 已在 401 时清 token；这里同步清掉用户资料并回到未登录态
      await _store.clearSession();
      return AuthState(
        user: null,
        loggedIn: false,
        revision: _store.sessionRevision,
      );
    } catch (_) {
      // 网络失败时沿用安全存储里的资料，不掉登录
    }
    var unread = 0;
    try {
      unread = await _repo.unreadCount();
    } catch (_) {}
    if (fresh != null) _triggerLibrarySync('remote_${fresh.id}');
    return AuthState(
      user: fresh,
      loggedIn: true,
      revision: _store.sessionRevision,
      unread: unread,
    );
  }

  /// 首次登录/冷启动恢复登录态时，把匿名互动数据合并并同步到云端。
  /// 只操作本地数据库与网络，不修改 riverpod state，避免 build 循环。
  void _triggerLibrarySync(String remoteUid) {
    try {
      unawaited(GetIt.I<LibrarySyncService>().onLogin(remoteUid));
    } catch (_) {}
  }

  Future<UserProfile?> _cachedUser() async {
    final raw = await _store.getUserJson();
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  /// 手动刷新（进入「我的」时调用）：401 由 EdgeClient 抛 AuthFailure，这里只兜底展示。
  Future<void> refresh() async {
    final token = await _store.getToken();
    if (token == null || token.isEmpty) {
      state = AsyncData(
        AuthState(
          user: null,
          loggedIn: false,
          revision: _store.sessionRevision,
        ),
      );
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      UserProfile? user;
      try {
        user = await _repo.me();
        await _store.saveUserJson(jsonEncode(user.toJson()));
      } on AuthFailure {
        await _store.clearSession();
        return AuthState(
          user: null,
          loggedIn: false,
          revision: _store.sessionRevision,
        );
      } catch (_) {
        user = await _cachedUser();
      }
      var unread = 0;
      try {
        unread = await _repo.unreadCount();
      } catch (_) {}
      return AuthState(
        user: user,
        loggedIn: true,
        revision: _store.sessionRevision,
        unread: unread,
      );
    });
  }

  Future<void> login(String username, String password) async {
    final result = await _repo.loginByPassword(username, password);
    await _store.saveSession(result.token, jsonEncode(result.user.toJson()));
    state = AsyncData(
      AuthState(
        user: result.user,
        loggedIn: true,
        revision: _store.sessionRevision,
      ),
    );
    _triggerLibrarySync('remote_${result.user.id}');
  }

  Future<void> register(
    String username,
    String password,
    String confirm,
  ) async {
    final result = await _repo.registerByPassword(username, password, confirm);
    await _store.saveSession(result.token, jsonEncode(result.user.toJson()));
    state = AsyncData(
      AuthState(
        user: result.user,
        loggedIn: true,
        revision: _store.sessionRevision,
      ),
    );
    _triggerLibrarySync('remote_${result.user.id}');
  }

  /// 服务端登出失败也必须清本地会话。
  Future<void> logout() async {
    try {
      await _repo.logout();
    } catch (_) {
    } finally {
      await _store.clearSession();
      state = AsyncData(
        AuthState(
          user: null,
          loggedIn: false,
          revision: _store.sessionRevision,
        ),
      );
      try {
        unawaited(GetIt.I<LibrarySyncService>().onLogout());
      } catch (_) {}
    }
  }

  Future<void> updateProfile({
    required String nickname,
    required String sign,
    required String desc,
  }) async {
    final user = await _repo.updateProfile(
      nickname: nickname,
      sign: sign,
      desc: desc,
    );
    await _store.saveUserJson(jsonEncode(user.toJson()));
    _store.bumpSessionRevision();
    state = AsyncData(
      AuthState(
        user: user,
        loggedIn: true,
        revision: _store.sessionRevision,
        unread: state.value?.unread ?? 0,
      ),
    );
  }

  /// 改密码后服务端可能轮换 token，这里同步新 token。
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirm,
  }) async {
    final token = await _repo.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
      confirm: confirm,
    );
    if (token != null) {
      final current = state.value;
      if (current?.user != null) {
        await _store.saveSession(token, jsonEncode(current!.user!.toJson()));
      } else {
        await _store.saveToken(token);
        _store.bumpSessionRevision();
      }
      state = AsyncData(
        AuthState(
          user: current?.user,
          loggedIn: true,
          revision: _store.sessionRevision,
          unread: current?.unread ?? 0,
        ),
      );
    }
  }
}
