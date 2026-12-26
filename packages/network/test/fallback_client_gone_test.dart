import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_network/hg_network.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, this.body);

  final int status;
  final String body;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeResolver implements EndpointResolver {
  @override
  Future<String> ensureReady() async => 'https://api.example.test';

  @override
  Future<String> forceReprobe() async => 'https://api.example.test';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedEdge implements EdgeClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('edge should not be called');
}

void main() {
  final goneBody = jsonEncode({
    'data': [],
    'status': 0,
    'msg': '内容已下线',
    'req_time': 1,
  });

  FallbackClient buildClient(_FakeAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = adapter;
    return FallbackClient(dio, HgRuntimeConfig(), _UnusedEdge(), _FakeResolver());
  }

  group('FallbackClient HTTP 410', () {
    test('默认把 410 视为空列表，不中断页面', () async {
      final adapter = _FakeAdapter(410, goneBody);
      final client = buildClient(adapter);

      final data = await client.getData('/api/videos/category/ai-mogai',
          scope: 'public');

      expect(data['items'], isEmpty);
      expect(adapter.calls, 1);
    });

    test('failOnGone=true 时抛出 statusCode 410 供调用方识别下架分类', () async {
      final adapter = _FakeAdapter(410, goneBody);
      final client = buildClient(adapter);

      await expectLater(
        client.getData(
          '/api/videos/category/ai-mogai',
          scope: 'public',
          failOnGone: true,
        ),
        throwsA(
          isA<NetworkFailure>().having((e) => e.statusCode, 'statusCode', 410),
        ),
      );
      expect(adapter.calls, 1);
    });

    test('正常 200 响应不受 failOnGone 影响', () async {
      final adapter = _FakeAdapter(
        200,
        jsonEncode({
          'data': {
            'items': [
              {'id': 12, 'title': '短剧'},
            ],
          },
          'status': 1,
        }),
      );
      final client = buildClient(adapter);

      final data = await client.getData(
        '/api/videos/category/ai-duanju',
        scope: 'public',
        query: {'page': '1', 'size': '1'},
        failOnGone: true,
      );

      expect(data['items'], hasLength(1));
    });
  });
}
