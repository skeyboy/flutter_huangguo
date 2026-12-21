import 'package:dio/dio.dart';
import 'package:hg_core/hg_core.dart';
import 'package:injectable/injectable.dart';

import 'api/huangguo_api.dart';

/// 简易调试日志拦截器（避免额外依赖）
class _LogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // ignore: avoid_print
    print('[HG HTTP] -> ${options.method} ${options.uri}');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    // ignore: avoid_print
    print('[HG HTTP] <- ${response.statusCode} ${response.requestOptions.uri}');
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // ignore: avoid_print
    print('[HG HTTP] !! ${err.requestOptions.method} '
        '${err.requestOptions.uri} -> ${err.response?.statusCode} ${err.message}');
    super.onError(err, handler);
  }
}

/// 网络层第三方类型注册
@module
abstract class NetworkModule {
  @lazySingleton
  Dio dio(HgRuntimeConfig config) {
    final dio = Dio(BaseOptions(
      baseUrl: config.baseUrl,
      // 线路可能半通：连接超时不宜过长，失败后由回退层更快切换通道
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Referer': HgApiConfig.referer},
    ));
    dio.interceptors.add(_LogInterceptor());
    return dio;
  }

  @lazySingleton
  HuangguoApi huangguoApi(Dio dio) => HuangguoApi(dio);

  @lazySingleton
  WorkerApi workerApi(Dio dio, HgRuntimeConfig config) =>
      WorkerApi(dio, baseUrl: config.workerUrl);
}
