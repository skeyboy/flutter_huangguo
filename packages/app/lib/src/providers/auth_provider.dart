import 'dart:async';

import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_provider.g.dart';

/// 个人中心视图状态：用户资料 / 未读消息 / 操作忙碌态。
class AuthUiState {
  const AuthUiState({
    required this.user,
    required this.unread,
    required this.busy,
    this.error,
  });

  final UserProfile? user;
  final int unread;
  final bool busy;
  final Object? error;

  bool get isLoggedIn => user != null;

  AuthUiState copyWith({
    UserProfile? user,
    bool forceNullUser = false,
    int? unread,
    bool? busy,
    Object? error,
    bool clearError = false,
  }) {
    return AuthUiState(
      user: forceNullUser ? null : (user ?? this.user),
      unread: unread ?? this.unread,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// 登录态与个人中心数据（riverpod codegen；服务层仍走 getIt）。
@riverpod
class AuthNotifier extends _$AuthNotifier {
  @override
  AuthUiState build() {
    final session = GetIt.I<AccountSession>();
    return AuthUiState(user: session.currentUser, unread: 0, busy: false);
  }

  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  /// 页面进入前台时刷新 `/api/account/me` 与未读数。
  Future<void> refresh() async {
    final session = GetIt.I<AccountSession>();
    if (!session.isLoggedIn) {
      if (!ref.mounted) return;
      state = state.copyWith(forceNullUser: true, unread: 0, clearError: true);
      return;
    }
    final revision = session.revision;
    if (!ref.mounted) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final user = await _repo.me();
      if (!ref.mounted || revision != session.revision) return;
      state = state.copyWith(user: user, busy: false);
    } catch (e) {
      if (!ref.mounted) return;
      if (e is AuthFailure) {
        await session.clear();
        state = state.copyWith(forceNullUser: true, unread: 0, busy: false);
      } else {
        state = state.copyWith(busy: false);
      }
      return;
    }
    try {
      final count = await _repo.unreadCount();
      if (ref.mounted && revision == session.revision) {
        state = state.copyWith(unread: count);
      }
    } catch (_) {
      // 未读数失败不影响资料展示
    }
  }

  Future<bool> login(String username, String password) async {
    if (!ref.mounted) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final user = await _repo.loginByPassword(username.trim(), password);
      if (!ref.mounted) return true;
      state = state.copyWith(user: user, busy: false);
      unawaited(_refreshUnread());
      return true;
    } catch (e) {
      if (ref.mounted) state = state.copyWith(busy: false, error: e);
      return false;
    }
  }

  Future<bool> register(
    String username,
    String password,
    String confirm,
  ) async {
    if (!ref.mounted) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final user = await _repo.registerByPassword(
        username.trim(),
        password,
        confirm,
      );
      if (!ref.mounted) return true;
      state = state.copyWith(user: user, busy: false);
      unawaited(_refreshUnread());
      return true;
    } catch (e) {
      if (ref.mounted) state = state.copyWith(busy: false, error: e);
      return false;
    }
  }

  Future<void> logout() async {
    if (!ref.mounted) return;
    state = state.copyWith(busy: true, clearError: true);
    await _repo.logout();
    if (ref.mounted) {
      state = state.copyWith(forceNullUser: true, unread: 0, busy: false);
    }
  }

  Future<bool> updateProfile({
    required String nickname,
    required String sign,
    required String desc,
  }) async {
    if (!ref.mounted) return false;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final user = await _repo.updateProfile(
        nickname: nickname.trim(),
        sign: sign.trim(),
        desc: desc.trim(),
      );
      if (ref.mounted) state = state.copyWith(user: user, busy: false);
      return true;
    } catch (e) {
      if (ref.mounted) state = state.copyWith(busy: false, error: e);
      return false;
    }
  }

  Future<void> _refreshUnread() async {
    try {
      final count = await _repo.unreadCount();
      if (ref.mounted) state = state.copyWith(unread: count);
    } catch (_) {}
  }
}
