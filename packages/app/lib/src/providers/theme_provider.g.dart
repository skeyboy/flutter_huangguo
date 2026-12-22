// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 主题模式状态（riverpod codegen）

@ProviderFor(ThemeModeNotifier)
final themeModeProvider = ThemeModeNotifierProvider._();

/// 主题模式状态（riverpod codegen）
final class ThemeModeNotifierProvider
    extends $NotifierProvider<ThemeModeNotifier, ThemeModeChoice> {
  /// 主题模式状态（riverpod codegen）
  ThemeModeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeModeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeModeNotifierHash();

  @$internal
  @override
  ThemeModeNotifier create() => ThemeModeNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThemeModeChoice value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThemeModeChoice>(value),
    );
  }
}

String _$themeModeNotifierHash() => r'5e8ca09399b3b30580296fc85df65e449336f83d';

/// 主题模式状态（riverpod codegen）

abstract class _$ThemeModeNotifier extends $Notifier<ThemeModeChoice> {
  ThemeModeChoice build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ThemeModeChoice, ThemeModeChoice>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ThemeModeChoice, ThemeModeChoice>,
              ThemeModeChoice,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// 当前生效的 Brightness（供 UI 使用）

@ProviderFor(effectiveBrightness)
final effectiveBrightnessProvider = EffectiveBrightnessProvider._();

/// 当前生效的 Brightness（供 UI 使用）

final class EffectiveBrightnessProvider
    extends $FunctionalProvider<Brightness, Brightness, Brightness>
    with $Provider<Brightness> {
  /// 当前生效的 Brightness（供 UI 使用）
  EffectiveBrightnessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'effectiveBrightnessProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$effectiveBrightnessHash();

  @$internal
  @override
  $ProviderElement<Brightness> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Brightness create(Ref ref) {
    return effectiveBrightness(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Brightness value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Brightness>(value),
    );
  }
}

String _$effectiveBrightnessHash() =>
    r'655b491e1b1463f976a5e848c478c8723bf1f8db';
