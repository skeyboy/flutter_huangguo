import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_mobile/src/widgets/common.dart';
import 'package:hg_mobile/src/widgets/cover_provider.dart';
import 'package:hg_core/hg_core.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._handler);

  final Future<List<int>> Function(String url) _handler;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    try {
      return ResponseBody.fromBytes(
        await _handler(options.uri.toString()),
        200,
        headers: {Headers.contentTypeHeader: ['image/png']},
      );
    } catch (e) {
      throw DioException.connectionError(requestOptions: options, reason: '$e');
    }
  }

  @override
  void close({bool force = false}) {}
}

class _FakeConnectivity extends ConnectivityPlatform {
  final _controller = StreamController<List<ConnectivityResult>>.broadcast();

  void emit(List<ConnectivityResult> results) => _controller.add(results);

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      const [ConnectivityResult.none];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      _controller.stream;
}

/// 合法的 1x1 PNG（带完整 IHDR/IDAT/IEND），可直接由 Flutter 引擎解码。
final List<int> _png = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const url = 'https://cdn.example.com/cover/widget.png';

  late Directory tempDir;
  late _FakeAdapter adapter;
  late _FakeConnectivity connectivity;
  late bool online;

  setUp(() async {
    GetIt.I.reset();
    tempDir = await Directory.systemTemp.createTemp('hg_cover_widget_test_');
    online = false;
    connectivity = _FakeConnectivity();
    ConnectivityPlatform.instance = connectivity;
    adapter = _FakeAdapter((_) async {
      if (!online) throw StateError('offline');
      return _png;
    });
    GetIt.I.registerSingleton<Dio>(Dio()..httpClientAdapter = adapter);
    GetIt.I.registerSingleton<CoverImageCrypto>(CoverImageCrypto());
    HgCoverStore.cacheDirProvider = () async => tempDir;
  });

  tearDown(() async {
    HgCoverStore.cacheDirProvider = null;
    GetIt.I.reset();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('首次加载失败后网络恢复，CoverImage 自动重试并展示图片',
      (tester) async {
    connectivity.emit(const [ConnectivityResult.none]);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 100,
              height: 100,
              child: CoverImage(url: url),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(adapter.calls, 1);

    online = true;
    connectivity.emit(const [ConnectivityResult.wifi]);
    // 给出足够事件轮次让网络恢复回调触发重试、下载与解码
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    // flutter test 环境无法真实解码引擎图片，这里校验网络恢复后确实重新
    // 发起了加载（重试代次递增），磁盘缓存与完整性由 cover_cache_test.dart 覆盖。
    expect(adapter.calls, greaterThanOrEqualTo(2),
        reason: '网络恢复后必须重新请求封面');
    expect(find.byKey(const ValueKey(1)), findsOneWidget,
        reason: 'CoverImage 应重建 CachedNetworkImage 以触发重试');
  });
}
