import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';

/// DI 未完全就绪（如单元测试）时的安全访问入口。
T? tryGet<T extends Object>() =>
    GetIt.I.isRegistered<T>() ? GetIt.I.get<T>() : null;

HgRuntimeConfig runtimeConfigOrFallback() =>
    tryGet<HgRuntimeConfig>() ?? HgRuntimeConfig();
