import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:hg_core/hg_core.dart';
import 'package:injectable/injectable.dart';

import 'endpoint_resolver.dart';

/// dx150 加密通道客户端。
///
/// - 每次调用前确保线路已探测（[EndpointResolver.ensureReady]）
/// - 不同 scope（public/dynamic/playback/user）独立握手与会话，握手单飞
/// - 同一 scope 内调用串行排队，避免并发抢同一 seq 触发 409 replay
/// - 会话过期 / 换线路自动重握手并重试一次
@lazySingleton
class EdgeClient {
  EdgeClient(
    this._dio,
    this._tokenStore,
    this._endpoints,
    @Named('public') this._publicCrypto,
    @Named('dynamic') this._dynamicCrypto,
    @Named('playback') this._playbackCrypto,
    @Named('user') this._userCrypto,
  );

  final Dio _dio;
  final TokenStore _tokenStore;
  final EndpointResolver _endpoints;

  final EdgeCrypto _publicCrypto;
  final EdgeCrypto _dynamicCrypto;
  final EdgeCrypto _playbackCrypto;
  final EdgeCrypto _userCrypto;

  /// 每个 scope 的握手单飞
  final Map<String, Future<void>> _handshakes = {};

  /// 每个 scope 当前会话绑定的 baseUrl（换线后需要重握手）
  final Map<String, String> _sessionBases = {};

  /// 每个 scope 的串行队列尾
  final Map<String, Future<void>> _tails = {};

  EdgeCrypto _cryptoFor(String scope) => switch (scope) {
        'public' => _publicCrypto,
        'playback' => _playbackCrypto,
        'user' => _userCrypto,
        _ => _dynamicCrypto,
      };

  /// 通过加密通道调用内部 API，返回内层响应体 JSON 文本。
  /// [path] 含查询串；[body] 为请求体原文（POST/PATCH 时传）。
  Future<String> call(
    String scope,
    String method,
    String path, {
    String? body,
  }) async {
    final base = await _endpoints.ensureReady();
    return _enqueue(scope, () => _callLocked(scope, method, path, body, base));
  }

  /// 手动换线时清空全部会话
  void clearSessions() {
    _handshakes.clear();
    _sessionBases.clear();
    _publicCrypto.invalidate();
    _dynamicCrypto.invalidate();
    _playbackCrypto.invalidate();
    _userCrypto.invalidate();
  }

  Future<T> _enqueue<T>(String scope, Future<T> Function() action) {
    final prev = _tails[scope] ?? Future<void>.value();
    final done = Completer<void>();
    _tails[scope] = prev.then((_) => done.future);
    return prev.then((_) async {
      try {
        return await action();
      } finally {
        if (!done.isCompleted) done.complete();
      }
    });
  }

  Future<String> _callLocked(
    String scope,
    String method,
    String path,
    String? body,
    String base,
  ) async {
    final crypto = _cryptoFor(scope);
    for (var attempt = 0; attempt < 2; attempt++) {
      if (crypto.needsHandshake || _sessionBases[scope] != base) {
        crypto.invalidate();
        _sessionBases.remove(scope);
        await _ensureHandshake(scope, crypto, base);
        _sessionBases[scope] = base;
      }
      final token = scope == 'user' ? await _tokenStore.getToken() : null;
      final visitorId = await _tokenStore.visitorId();
      final Map<String, dynamic> envelope;
      try {
        envelope = await crypto.encryptCall(
          method: method,
          path: path,
          body: body,
          authorization:
              token != null && token.isNotEmpty ? 'Bearer $token' : null,
          visitorId: visitorId,
        );
      } catch (e) {
        crypto.invalidate();
        _sessionBases.remove(scope);
        continue;
      }

      Map<String, dynamic>? data;
      try {
        final resp = await _dio.post<dynamic>(
          '$base/api/$scope/request',
          data: envelope,
          options: Options(contentType: Headers.jsonContentType),
        );
        data = _asMap(resp.data);
      } on DioException catch (e) {
        final raw = _asMap(e.response?.data);
        final errText = (raw?['error'] ??
                raw?['detail'] ??
                (raw == null ? (e.response?.data ?? e.message ?? '') : ''))
            .toString();
        if (errText.contains('session_expired')) {
          crypto.invalidate();
          _sessionBases.remove(scope);
          continue;
        }
        throw NetworkFailure('edge call failed: $errText',
            statusCode: e.response?.statusCode);
      }
      if (data == null) throw const ParseFailure('empty edge response');
      if (data['type'] == 'error') {
        final err = (data['error'] ?? 'edge error').toString();
        if (err.contains('session_expired')) {
          crypto.invalidate();
          _sessionBases.remove(scope);
          continue;
        }
        throw NetworkFailure('edge error: $err');
      }

      final Map<String, dynamic> inner;
      try {
        inner = await crypto.decryptResult(data);
      } on FormatException catch (e) {
        throw ParseFailure('edge response mismatch: ${e.message}');
      } catch (e) {
        crypto.invalidate();
        _sessionBases.remove(scope);
        throw ParseFailure('edge decrypt failed: $e');
      }

      try {
        return crypto.extractBody(inner);
      } on EdgeInnerException catch (e) {
        if (e.body.contains('session_expired')) {
          crypto.invalidate();
          _sessionBases.remove(scope);
          continue;
        }
        final lower = e.body.toLowerCase();
        if (e.status == 401 ||
            lower.contains('invalid token') ||
            lower.contains('unauthorized') ||
            lower.contains('未登录')) {
          await _tokenStore.clearToken();
          throw AuthFailure('登录已失效', statusCode: 401);
        }
        throw NetworkFailure('inner http ${e.status} ${e.body}',
            statusCode: e.status);
      } on FormatException catch (e) {
        throw ParseFailure('edge body decode failed: ${e.message}');
      }
    }
    throw const NetworkFailure('edge call failed after retry');
  }

  Future<void> _ensureHandshake(
      String scope, EdgeCrypto crypto, String base) async {
    final inflight = _handshakes[scope];
    if (inflight != null) return inflight;
    final future = _doHandshake(scope, crypto, base);
    _handshakes[scope] = future;
    try {
      await future;
    } finally {
      _handshakes.remove(scope);
    }
  }

  Future<void> _doHandshake(
      String scope, EdgeCrypto crypto, String base) async {
    final hello = await crypto.buildHello();
    Map<String, dynamic>? data;
    try {
      final resp = await _dio.post<dynamic>(
        '$base/api/$scope/request',
        data: hello,
        options: Options(contentType: Headers.jsonContentType),
      );
      data = _asMap(resp.data);
    } on DioException catch (e) {
      final raw = _asMap(e.response?.data);
      final errText = (raw?['error'] ??
              (raw == null ? (e.response?.data ?? e.message ?? '') : ''))
          .toString();
      throw NetworkFailure('edge hello failed: $errText',
          statusCode: e.response?.statusCode);
    }
    if (data == null || data['type'] != 'hello') {
      throw const ParseFailure('invalid hello response');
    }
    try {
      await crypto.acceptHello(data);
    } on FormatException catch (e) {
      throw ParseFailure('hello rejected: ${e.message}');
    }
  }

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  /// 解析 JSON 文本为 Map
  Map<String, dynamic> decodeJson(String text) =>
      jsonDecode(text) as Map<String, dynamic>;
}
