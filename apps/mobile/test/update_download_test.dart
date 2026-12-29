import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_mobile/src/features/update/update_models.dart';
import 'package:hg_mobile/src/features/update/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

Uint8List _apkBytes(int length) {
  final bytes = Uint8List(length);
  // PK\x03\x04：合法 ZIP local file header 魔数
  bytes[0] = 0x50;
  bytes[1] = 0x4b;
  bytes[2] = 0x03;
  bytes[3] = 0x04;
  return bytes;
}

ReleaseInfo _releaseFor(int size) => ReleaseInfo(
      tag: 'v9.9.9',
      assets: [
        ReleaseAsset(
          name: 'app-arm64-v8a-release.apk',
          url: 'https://example.com/hg/app-arm64-v8a-release.apk',
          size: size,
        ),
      ],
    );

UpdateService _service(
  Directory dir,
  SharedPreferences prefs,
  Dio dio, {
  List<String>? mirrors,
}) =>
    UpdateService(
      dio: dio,
      prefs: prefs,
      cacheDirOverride: () async => dir.path,
      androidOverride: true,
      abiOverride: 'arm64-v8a',
      mirrorsOverride: mirrors,
    );

Future<void> _waitStatus(
  UpdateService service,
  bool Function(UpdateStatus status) predicate,
) async {
  for (var i = 0; i < 300; i++) {
    if (predicate(service.state.value.status)) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('hg_update_download_test_');
  });

  tearDown(() {
    try {
      tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('应用内下载成功：校验通过后进入 downloaded 并提示安装', () async {
    final prefs = await SharedPreferences.getInstance();
    final bytes = _apkBytes(4096);
    final dio = Dio();
    dio.httpClientAdapter = _FakeHttpAdapter((options) async {
      return ResponseBody(
        Stream<Uint8List>.fromIterable([bytes]),
        200,
        headers: {
          Headers.contentLengthHeader: ['${bytes.length}'],
          Headers.contentTypeHeader: ['application/vnd.android.package-archive'],
        },
      );
    });
    final service = _service(tempDir, prefs, dio);
    await service.init();

    final started = await service.startDownload(
      release: _releaseFor(bytes.length),
      wifiOnlyOverride: false,
    );
    expect(started, isTrue);
    await _waitStatus(service, (s) => s == UpdateStatus.downloaded);

    final state = service.state.value;
    expect(state.status, UpdateStatus.downloaded);
    expect(state.hasCachedApk, isTrue);
    expect(state.progress, 100);
    expect(service.prompt.value, UpdatePrompt.install);
    expect(state.cachedApkPath, isNotNull);
    final file = File(state.cachedApkPath!);
    expect(file.existsSync(), isTrue);
    expect(file.lengthSync(), bytes.length);

    // 再次下载同版本直接复用缓存，不重复发起网络请求
    final again = await service.startDownload(
      release: _releaseFor(bytes.length),
      wifiOnlyOverride: false,
    );
    expect(again, isTrue);
    expect(service.state.value.status, UpdateStatus.downloaded);
    expect(service.prompt.value, UpdatePrompt.install);

    await service.dispose();
  });

  test('下载内容非法（非 APK / 大小不匹配）：删除文件并提示下载失败', () async {
    final prefs = await SharedPreferences.getInstance();
    final bad = Uint8List(100);
    final dio = Dio();
    dio.httpClientAdapter = _FakeHttpAdapter((options) async {
      return ResponseBody(
        Stream<Uint8List>.fromIterable([bad]),
        200,
        headers: {
          Headers.contentLengthHeader: ['${bad.length}'],
        },
      );
    });
    final service = _service(tempDir, prefs, dio);
    await service.init();

    final started = await service.startDownload(
      release: _releaseFor(4096),
      wifiOnlyOverride: false,
    );
    expect(started, isTrue);
    await _waitStatus(service, (s) => s == UpdateStatus.failed);

    final state = service.state.value;
    expect(state.status, UpdateStatus.failed);
    expect(state.hasCachedApk, isFalse);
    expect(state.errorMessage, 'invalid_apk');
    expect(service.prompt.value, UpdatePrompt.downloadFailed);
    expect(
      tempDir.listSync().whereType<File>().where(
            (f) => f.path.endsWith('.apk'),
          ),
      isEmpty,
    );
    expect(prefs.getString('hg_update_cached_apk'), isNull);

    await service.dispose();
  });

  test('取消下载：中止请求并清理文件与状态', () async {
    final prefs = await SharedPreferences.getInstance();
    final controller = StreamController<Uint8List>();
    final dio = Dio();
    dio.httpClientAdapter = _FakeHttpAdapter((options) async {
      // 先推送一段数据让下载进入 downloading，再挂起等待取消
      Future<void>.microtask(() {
        if (!controller.isClosed) {
          controller.add(Uint8List.fromList(_apkBytes(2048)));
        }
      });
      return ResponseBody(
        controller.stream,
        200,
        headers: {
          Headers.contentLengthHeader: ['4096'],
        },
      );
    });
    final service = _service(tempDir, prefs, dio);
    await service.init();

    final started = await service.startDownload(
      release: _releaseFor(4096),
      wifiOnlyOverride: false,
    );
    expect(started, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(service.state.value.status, UpdateStatus.downloading);

    await service.cancelDownload();
    if (!controller.isClosed) await controller.close();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(service.state.value.status, UpdateStatus.idle);
    expect(service.state.value.hasCachedApk, isFalse);
    expect(service.prompt.value, isNull);
    expect(
      tempDir.listSync().whereType<File>().where(
            (f) => f.path.endsWith('.apk'),
          ),
      isEmpty,
    );

    await service.dispose();
  });

  group('下载镜像回退', () {
    test('parseMirrors：逗号分隔、忽略空项、none 停用', () {
      expect(
        UpdateService.parseMirrors('https://a/, https://b ,'),
        ['https://a/', 'https://b'],
      );
      expect(UpdateService.parseMirrors('none'), isEmpty);
      expect(UpdateService.parseMirrors('  '), isEmpty);
      expect(UpdateService.parseMirrors(null), isEmpty);
    });

    test('downloadCandidates：直连地址在前，镜像地址为前缀拼接', () {
      const origin = 'https://github.com/o/r/releases/download/v1/app.apk';
      expect(
        UpdateService.downloadCandidates(origin, [
          'https://gh-proxy.com/',
          'https://ghproxy.net',
        ]),
        [
          origin,
          'https://gh-proxy.com/$origin',
          'https://ghproxy.net/$origin',
        ],
      );
      // 无镜像时仅保留直连地址
      expect(UpdateService.downloadCandidates(origin, const []), [origin]);
    });

    test('直连失败时自动回退镜像并完成下载', () async {
      final prefs = await SharedPreferences.getInstance();
      final bytes = _apkBytes(4096);
      const origin = 'https://example.com/hg/app-arm64-v8a-release.apk';
      final requested = <String>[];
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        final url = options.uri.toString();
        requested.add(url);
        if (url == origin) {
          // 模拟资产域名被 DNS 污染/阻断
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
            error: 'connection blocked',
          );
        }
        return ResponseBody(
          Stream<Uint8List>.fromIterable([bytes]),
          200,
          headers: {
            Headers.contentLengthHeader: ['${bytes.length}'],
          },
        );
      });
      final service = _service(
        tempDir,
        prefs,
        dio,
        mirrors: ['https://mirror.test/'],
      );
      await service.init();

      final started = await service.startDownload(
        release: _releaseFor(bytes.length),
        wifiOnlyOverride: false,
      );
      expect(started, isTrue);
      await _waitStatus(service, (s) => s == UpdateStatus.downloaded);

      expect(requested, [origin, 'https://mirror.test/$origin']);
      final state = service.state.value;
      expect(state.status, UpdateStatus.downloaded);
      expect(state.hasCachedApk, isTrue);
      expect(state.progress, 100);
      expect(service.prompt.value, UpdatePrompt.install);
      expect(File(state.cachedApkPath!).lengthSync(), bytes.length);

      await service.dispose();
    });

    test('全部来源失败时进入 failed 并清理失败原因', () async {
      final prefs = await SharedPreferences.getInstance();
      var calls = 0;
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        calls++;
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: 'blocked',
        );
      });
      final service = _service(
        tempDir,
        prefs,
        dio,
        mirrors: ['https://m1.test/', 'https://m2.test/'],
      );
      await service.init();

      final started = await service.startDownload(
        release: _releaseFor(4096),
        wifiOnlyOverride: false,
      );
      expect(started, isTrue);
      await _waitStatus(service, (s) => s == UpdateStatus.failed);

      expect(calls, 3);
      expect(service.state.value.status, UpdateStatus.failed);
      expect(service.state.value.errorMessage, 'download_connectionError');
      expect(service.prompt.value, UpdatePrompt.downloadFailed);
      expect(
        tempDir.listSync().whereType<File>().where(
              (f) => f.path.endsWith('.apk'),
            ),
        isEmpty,
      );

      await service.dispose();
    });
  });
}
