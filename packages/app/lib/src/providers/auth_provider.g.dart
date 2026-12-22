// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 登录态与个人中心数据（riverpod codegen；服务层仍走 getIt）。

@ProviderFor(AuthNotifier)
final authProvider = AuthNotifierProvider._();

/// 登录态与个人中心数据（riverpod codegen；服务层仍走 getIt）。
final class AuthNotifierProvider
    extends $NotifierProvider<AuthNotifier, AuthUiState> {
  /// 登录态与个人中心数据（riverpod codegen；服务层仍走 getIt）。
  AuthNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authNotifierHash();

  @$internal
  @override
  AuthNotifier create() => AuthNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthUiState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthUiState>(value),
    );
  }
}

String _$authNotifierHash() => r'f3195c99eedd8451b33f96a30d14d50bed5d7bd6';

/// 登录态与个人中心数据（riverpod codegen；服务层仍走 getIt）。

abstract class _$AuthNotifier extends $Notifier<AuthUiState> {
  AuthUiState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AuthUiState, AuthUiState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AuthUiState, AuthUiState>,
              AuthUiState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
