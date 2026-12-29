import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_mobile/src/widgets/cover_cache_manager.dart';
import 'package:hg_mobile/src/widgets/cover_provider.dart';
import 'package:hg_core/hg_core.dart';

/// 可控的 HTTP 适配器：模拟断网、恢复、以及返回截断/损坏图片。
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
      final bytes = await _handler(options.uri.toString());
      return ResponseBody.fromBytes(
        bytes,
        200,
        headers: {Headers.contentTypeHeader: ['application/octet-stream']},
      );
    } catch (e) {
      throw DioException.connectionError(requestOptions: options, reason: '$e');
    }
  }

  @override
  void close({bool force = false}) {}
}

/// 构造仅含合法 JPEG 文件头/结束标记的测试图片字节。
List<int> _jpeg({bool truncated = false}) => [
      0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46,
      0x49, 0x46, 0x00, 0x01, 0x01, 0x00, 0x00, 0x01,
      ...List<int>.filled(64, 0x42),
      if (!truncated) ...[0xff, 0xd9],
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late _FakeAdapter adapter;
  late bool online;
  late List<int> nextBody;

  const url = 'https://cdn.example.com/cover/001.jpg';

  setUp(() async {
    GetIt.I.reset();
    tempDir = await Directory.systemTemp.createTemp('hg_cover_test_');
    online = false;
    nextBody = _jpeg();
    adapter = _FakeAdapter((_) async {
      if (!online) throw StateError('offline');
      return nextBody;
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

  File cachedFileFor(String url) =>
      File('${tempDir.path}/hg_covers/${HgCoverStore.fileNameOf(url)}.img');

  test('首次断网失败后恢复网络，下一次加载成功且命中缓存不再下载', () async {
    await expectLater(HgCoverStore.cachedFile(url), throwsA(isA<DioException>()));
    expect(adapter.calls, 1);
    expect(await cachedFileFor(url).exists(), isFalse);

    online = true;
    final file = await HgCoverStore.cachedFile(url);
    expect(await file.exists(), isTrue);
    expect(adapter.calls, 2);

    final hit = await HgCoverStore.cachedFile(url);
    expect(hit.path, file.path);
    expect(adapter.calls, 2, reason: '缓存命中不应再次下载');
  });

  test('首次返回截断图片不会写坏缓存，恢复后重新下载成功', () async {
    online = true;
    nextBody = _jpeg(truncated: true);
    await expectLater(
      HgCoverStore.cachedFile(url),
      throwsA(isA<FormatException>()),
    );
    expect(await cachedFileFor(url).exists(), isFalse);

    nextBody = _jpeg();
    final file = await HgCoverStore.cachedFile(url);
    expect(await file.readAsBytes(), _jpeg());
    expect(adapter.calls, 2);
  });

  test('磁盘上已有仅带图片头的坏缓存时被识别删除并重新下载', () async {
    online = true;
    final bad = cachedFileFor(url)
      ..createSync(recursive: true)
      ..writeAsBytesSync(_jpeg(truncated: true), flush: true);
    expect(await bad.exists(), isTrue);

    final file = await HgCoverStore.cachedFile(url);
    expect(await file.readAsBytes(), _jpeg());
    expect(adapter.calls, 1);
  });

  test('并发请求合流到单次下载，失败后全部解除去重并可重试恢复', () async {
    // 同步为每个 Future 挂上错误监听，避免测试 zone 报 unhandled error
    final errors = List.generate(
      6,
      (_) => HgCoverStore.cachedFile(url).then<Object>(
        (_) => throw StateError('should fail'),
        onError: (Object e) => e,
      ),
    );
    final results = await Future.wait(errors);
    expect(results.every((e) => e is DioException), isTrue);
    expect(adapter.calls, 1);

    online = true;
    final recovered = await Future.wait(
      List.generate(6, (_) => HgCoverStore.cachedFile(url)),
    );
    expect(recovered.every((f) => f.path == cachedFileFor(url).path), isTrue);
    expect(adapter.calls, 2);
  });

  test('invalidate 与 CacheManager.removeFile 真正删除封面磁盘缓存', () async {
    online = true;
    final file = await HgCoverStore.cachedFile(url);
    expect(await file.exists(), isTrue);

    await HgCoverCacheManager.instance.removeFile(url);
    expect(await cachedFileFor(url).exists(), isFalse);

    await HgCoverStore.cachedFile(url);
    expect(adapter.calls, 2);

    await HgCoverStore.clear();
    expect(await cachedFileFor(url).exists(), isFalse);
  });

  test('合法 1x1 PNG 通过完整性校验并可落盘', () async {
    online = true;
    final png = base64.decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
    );
    nextBody = png;
    final file = await HgCoverStore.cachedFile(url);
    expect(await file.readAsBytes(), png);
  });

  test('不同 URL 的缓存文件名稳定且不碰撞', () {
    final a = HgCoverStore.fileNameOf('https://cdn.example.com/cover/001.jpg');
    final b = HgCoverStore.fileNameOf('https://cdn.example.com/cover/002.jpg');
    expect(a, hasLength(64));
    expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(a, isNot(b));
    expect(utf8.decode(a.codeUnits), a);
  });
}
