import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hg_core/hg_core.dart';
import 'package:injectable/injectable.dart';

import 'edge_client.dart';
import 'endpoint_resolver.dart';

/// 四级回退数据链：明文 GET → dx150 加密 → Worker → HTML（预留）。
///
/// 每次请求前先确保线路已选定（[EndpointResolver.ensureReady]）；
/// 全部通道失败时强制重新测速，若换到新线路则重试一轮。
@lazySingleton
class FallbackClient {
  FallbackClient(this._dio, this._config, this._edge, this._endpoints);

  final Dio _dio;
  final HgRuntimeConfig _config;
  final EdgeClient _edge;
  final EndpointResolver _endpoints;

  /// 取业务 JSON 的 data 节点。
  /// [scope] 指定加密通道档位；[workerPath] 为 Worker 兜底路径（可为 null）。
  /// [failFastOnNotFound] 为 true 时，明确的服务端 404 响应直接失败，不再跑完
  /// 加密 / Worker / 重测线路两轮（仅用于确定不存在的详情类资源）。
  /// [failOnGone] 为 true 时，服务端 410（内容已下线）抛出
  /// `NetworkFailure(statusCode: 410)`，供调用方识别下架分类；默认仍视为空列表。
  Future<Map<String, dynamic>> getData(
    String path, {
    String scope = 'dynamic',
    String? workerPath,
    Map<String, String>? query,
    bool failFastOnNotFound = false,
    bool failOnGone = false,
  }) async {
    final queryString =
        query == null ? '' : '?${Uri(queryParameters: query).query}';
    final fullPath = '$path$queryString';

    for (var attempt = 0; attempt < 2; attempt++) {
      final base = await _endpoints.ensureReady();

      // 1) 明文 GET（短超时，半通线路不干等）
      var gone = false;
      try {
        final resp = await _dio.get<dynamic>(
          '$base$fullPath',
          options: Options(
            headers: const {'Accept': 'application/json', 'Referer': HgApiConfig.referer},
            sendTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 6),
            // 自行判断业务成功与否，不让 Dio 对非 2xx 抛异常打乱回退
            validateStatus: (code) => code != null && code < 500,
          ),
        );
        final json = _asMap(resp.data);
        if (resp.statusCode == 410 && json != null) {
          // 内容已下线（如分类 ai-huanlian / ai-mogai）：默认视为空列表而不是网络错误；
          // 调用方需要区分下线态时通过 [failOnGone] 显式抛出。
          if (!failOnGone) return const {'items': <dynamic>[]};
          gone = true;
        }
        if (failFastOnNotFound && resp.statusCode == 404 && json != null) {
          throw NetworkFailure('not found: $path', statusCode: 404);
        }
        if (!gone &&
            resp.statusCode != null &&
            resp.statusCode! >= 200 &&
            resp.statusCode! < 300 &&
            json != null &&
            _isSuccess(json)) {
          return _dataOf(json);
        }
      } catch (_) {
        // 明文失败，进入加密通道
      }
      if (gone) {
        throw NetworkFailure('content gone: $path', statusCode: 410);
      }

      // 2) dx150 加密通道
      try {
        final text = await _edge.call(scope, 'GET', fullPath);
        final json = jsonDecode(text) as Map<String, dynamic>;
        if (_isSuccess(json)) return _dataOf(json);
        final msg = json['msg']?.toString() ?? 'biz status ${json['status']}';
        final status = (json['status'] as num?)?.toInt() ?? 0;
        if (status == 401) throw AuthFailure(msg, statusCode: 401);
        throw NetworkFailure('edge biz failed: $msg');
      } on AuthFailure {
        rethrow;
      } on NetworkFailure catch (e) {
        if (failFastOnNotFound && e.statusCode == 404) rethrow;
        if (failOnGone && e.statusCode == 410) rethrow;
      } catch (_) {
        // 继续 Worker 兜底
      }

      // 3) Worker 代理兜底（未部署占位地址时跳过）
      if (workerPath != null && !_isPlaceholderWorker(_config.workerUrl)) {
        try {
          final resp = await _dio.get<dynamic>(
            '${_config.workerUrl}$workerPath',
            options: Options(
              sendTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 6),
            ),
          );
          final json = _asMap(resp.data);
          if (json != null && _isSuccess(json)) return _dataOf(json);
        } catch (_) {
          // 继续 HTML 兜底
        }
      }

      if (attempt == 0) {
        // 全通道失败：强制重新测速，若线路变了再试一轮
        final next = await _endpoints.forceReprobe();
        _edge.clearSessions();
        if (next == base) break;
      }
    }

    // 4) HTML 兜底解析（预留扩展点）
    throw NetworkFailure('all channels failed for $path');
  }

  bool _isPlaceholderWorker(String url) =>
      url.isEmpty || url.contains('example.workers.dev');

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String) {
      try {
        final d = jsonDecode(raw);
        if (d is Map) return Map<String, dynamic>.from(d);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// 业务成功判定：有非空 data，且 status 不存在或等于 1
  bool _isSuccess(Map<String, dynamic> json) {
    if (!json.containsKey('data') || json['data'] == null) return false;
    final status = json['status'];
    if (status == null) return true;
    return status is num ? status.toInt() == 1 : true;
  }

  Map<String, dynamic> _dataOf(Map<String, dynamic> json) {
    final d = json['data'];
    if (d is Map<String, dynamic>) return d;
    if (d is Map) return Map<String, dynamic>.from(d);
    return {'items': d};
  }
}
