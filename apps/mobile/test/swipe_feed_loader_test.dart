import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../lib/src/features/swipe/swipe_feed_loader.dart';

class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final int value;

  @override
  int nextInt(int max) => value.clamp(0, max - 1);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Paged<VideoCard> _page({
  required int page,
  required int pages,
  int count = 3,
}) {
  return Paged<VideoCard>(
    items: [
      for (var i = 0; i < count; i++)
        VideoCard(
          id: 'p${page}_$i',
          title: '短剧$page-$i',
          cover: '/c/$page-$i.jpg',
        ),
    ],
    page: page,
    pages: pages,
    total: pages * 3,
  );
}

void main() {
  group('pickSwipeFirstPage', () {
    test('只有一页时直接使用探测页，不再发请求', () async {
      final probe = _page(page: 1, pages: 1);
      var fetchCalls = 0;

      final result = await pickSwipeFirstPage(
        probe: probe,
        random: _FixedRandom(0),
        fetchPage: (page) async {
          fetchCalls++;
          return _page(page: page, pages: 1);
        },
      );

      expect(identical(result, probe), isTrue);
      expect(fetchCalls, 0);
    });

    test('随机到第 1 页时直接使用探测页', () async {
      final probe = _page(page: 1, pages: 10);
      var fetchCalls = 0;

      final result = await pickSwipeFirstPage(
        probe: probe,
        random: _FixedRandom(0),
        fetchPage: (page) async {
          fetchCalls++;
          return _page(page: page, pages: 10);
        },
      );

      expect(identical(result, probe), isTrue);
      expect(fetchCalls, 0);
    });

    test('随机页有数据时采用随机页', () async {
      final probe = _page(page: 1, pages: 10);
      final requested = <int>[];

      final result = await pickSwipeFirstPage(
        probe: probe,
        random: _FixedRandom(4),
        fetchPage: (page) async {
          requested.add(page);
          return _page(page: page, pages: 10);
        },
      );

      expect(requested, [5]);
      expect(result.page, 5);
      expect(result.items.first.id, 'p5_0');
    });

    test('随机页请求失败时回退到探测页，避免首屏空态', () async {
      final probe = _page(page: 1, pages: 10);

      final result = await pickSwipeFirstPage(
        probe: probe,
        random: _FixedRandom(6),
        fetchPage: (page) async => throw const NetworkFailure('timeout'),
      );

      expect(identical(result, probe), isTrue);
    });

    test('随机页返回空列表时回退到探测页', () async {
      final probe = _page(page: 1, pages: 10);

      final result = await pickSwipeFirstPage(
        probe: probe,
        random: _FixedRandom(6),
        fetchPage: (page) async => _page(page: page, pages: 1, count: 0),
      );

      expect(identical(result, probe), isTrue);
    });
  });
}
