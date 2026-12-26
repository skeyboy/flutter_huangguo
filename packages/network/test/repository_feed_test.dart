import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_network/hg_network.dart';

typedef _GetHandler = Future<Map<String, dynamic>> Function(
  String path, {
  String scope,
  String? workerPath,
  Map<String, String>? query,
  bool failFastOnNotFound,
  bool failOnGone,
});

class _FakeFallback implements FallbackClient {
  _FakeFallback(this.handler);

  final _GetHandler handler;

  @override
  Future<Map<String, dynamic>> getData(
    String path, {
    String scope = 'dynamic',
    String? workerPath,
    Map<String, String>? query,
    bool failFastOnNotFound = false,
    bool failOnGone = false,
  }) {
    return handler(
      path,
      scope: scope,
      workerPath: workerPath,
      query: query,
      failFastOnNotFound: failFastOnNotFound,
      failOnGone: failOnGone,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

class _UnusedEdge implements EdgeClient {
  final List<String> calls = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation.memberName.toString());
    throw StateError('unexpected edge call');
  }
}

Map<String, dynamic> _videoJson(int id) => {
      'id': id,
      'title': '短剧$id',
      'cover': '/upload/a$id.jpg',
      'episode_count': 3,
    };

Map<String, dynamic> _feedPage({
  required int page,
  required int pages,
  required int count,
}) {
  return {
    'items': [for (var i = 0; i < count; i++) _videoJson((page - 1) * 100 + i)],
    'pagination': {
      'page': page,
      'pages': pages,
      'size': 20,
      'total': pages * 20,
    },
  };
}

Map<String, dynamic> _recommendsPage({
  required int page,
  required int count,
}) {
  return {
    'items': [for (var i = 0; i < count; i++) _videoJson((page - 1) * 10 + i)],
    'total': 57,
    'page': page,
    'size': 20,
  };
}

void main() {
  group('huangguo repository feed', () {
    test('feed 优先走 /api/feed/recommend 明文回退链并保留分页信息', () async {
      final edge = _UnusedEdge();
      final calls = <String>[];
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          calls.add('$path?${query?['page']}');
          expect(scope, 'public');
          expect(failFastOnNotFound, isFalse);
          expect(failOnGone, isFalse);
          return _feedPage(page: 1, pages: 125, count: 20);
        }),
        edge,
        HgRuntimeConfig(),
      );

      final page = await repo.feed(1);

      expect(calls, ['/api/feed/recommend?1']);
      expect(edge.calls, isEmpty);
      expect(page.items, hasLength(20));
      expect(page.items.first.id, '0');
      expect(page.page, 1);
      expect(page.pages, 125);
      expect(page.hasNext, isTrue);
    });

    test('feed 在 feed 接口不可用时退回首页推荐，并把越界页钳回第 1 页', () async {
      final calls = <String>[];
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          final page = int.parse(query?['page'] ?? '1');
          calls.add('$path?$page');
          if (path == '/api/feed/recommend') {
            throw const NetworkFailure('feed down');
          }
          // 首页推荐只有 3 页：page > 3 返回空列表（与线上一致）
          return _recommendsPage(
            page: page,
            count: page <= 3 ? 20 : 0,
          );
        }),
        _UnusedEdge(),
        HgRuntimeConfig(),
      );

      final page = await repo.feed(47);

      expect(calls, [
        '/api/feed/recommend?47',
        '/api/home/recommends?47',
        '/api/home/recommends?1',
      ]);
      expect(page.items, hasLength(20));
      expect(page.page, 1);
      expect(page.pages, 3);
    });

    test('feed 在回退页非空时直接使用该页，不重复请求', () async {
      final calls = <String>[];
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          final page = int.parse(query?['page'] ?? '1');
          calls.add('$path?$page');
          if (path == '/api/feed/recommend') {
            throw const NetworkFailure('feed down');
          }
          return _recommendsPage(page: page, count: page <= 3 ? 20 : 0);
        }),
        _UnusedEdge(),
        HgRuntimeConfig(),
      );

      final page = await repo.feed(2);

      expect(calls, [
        '/api/feed/recommend?2',
        '/api/home/recommends?2',
      ]);
      expect(page.items.first.id, '10');
      expect(page.page, 2);
    });

    test('feed 与首页推荐均失败时抛出异常（交给页面错误态重试）', () async {
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          throw const NetworkFailure('all down');
        }),
        _UnusedEdge(),
        HgRuntimeConfig(),
      );

      await expectLater(repo.feed(5), throwsA(isA<NetworkFailure>()));
    });
  });

  group('huangguo repository availableCategories', () {
    Map<String, dynamic> categoryJson(String name, String route) => {
          'id': route.hashCode,
          'name': name,
          'route': route,
        };

    test('过滤 HTTP 410 已下线的分类，并保留可用分类顺序', () async {
      final probes = <String>[];
      final goneFlags = <bool>[];
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          if (path == '/api/site/categories/video') {
            return {
              'items': [
                categoryJson('AI魔改', 'ai-mogai'),
                categoryJson('AI换脸', 'ai-huanlian'),
                categoryJson('漫剧', 'ai-manju'),
                categoryJson('短剧', 'ai-duanju'),
              ],
            };
          }
          final route = path.split('/').last;
          probes.add('$route?${query?['page']}/${query?['size']}');
          goneFlags.add(failOnGone);
          if (route == 'ai-mogai' || route == 'ai-huanlian') {
            throw const NetworkFailure('content gone', statusCode: 410);
          }
          return {
            'items': [_videoJson(1)],
            'pagination': {'page': 1, 'pages': 1, 'size': 1, 'total': 1},
          };
        }),
        _UnusedEdge(),
        HgRuntimeConfig(),
      );

      final list = await repo.availableCategories();

      expect(list.map((c) => c.route).toList(), ['ai-manju', 'ai-duanju']);
      expect(probes, hasLength(4));
      expect(probes, everyElement(endsWith('?1/1')));
      expect(goneFlags, everyElement(isTrue));
    });

    test('探测遇到普通网络错误时不隐藏分类', () async {
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          if (path == '/api/site/categories/video') {
            return {
              'items': [
                categoryJson('漫剧', 'ai-manju'),
                categoryJson('短剧', 'ai-duanju'),
              ],
            };
          }
          if (path.endsWith('/ai-manju')) {
            throw const NetworkFailure('timeout');
          }
          return {
            'items': [_videoJson(1)],
          };
        }),
        _UnusedEdge(),
        HgRuntimeConfig(),
      );

      final list = await repo.availableCategories();

      expect(list.map((c) => c.route).toList(), ['ai-manju', 'ai-duanju']);
    });

    test('只有单个分类时无需探测', () async {
      var probeCalls = 0;
      final repo = HuangguoRepository(
        _FakeFallback((path, {scope = 'dynamic', workerPath, query, failFastOnNotFound = false, failOnGone = false}) async {
          if (path == '/api/site/categories/video') {
            return {
              'items': [categoryJson('短剧', 'ai-duanju')],
            };
          }
          probeCalls++;
          return const {};
        }),
        _UnusedEdge(),
        HgRuntimeConfig(),
      );

      final list = await repo.availableCategories();

      expect(list.map((c) => c.route).toList(), ['ai-duanju']);
      expect(probeCalls, 0);
    });
  });
}
