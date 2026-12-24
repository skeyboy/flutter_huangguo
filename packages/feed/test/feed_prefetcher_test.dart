import 'package:flutter_test/flutter_test.dart';
import 'package:hg_feed/hg_feed.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

class _FakeRepo implements HuangguoRepository {
  int detailCalls = 0;
  int playbackCalls = 0;
  int commentCalls = 0;
  int authorCalls = 0;
  bool failDetail = false;
  Duration delay = Duration.zero;

  @override
  Future<VideoDetail> detail(String id) async {
    detailCalls++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (failDetail) throw StateError('detail failed');
    return VideoDetail(
      id: id,
      title: '短剧$id',
      cover: '/cover/$id.jpg',
      like: 12,
      collect: 3,
      commentCount: 7,
      authorId: 42,
      authorName: '作者42',
      episodeCount: 3,
    );
  }

  @override
  Future<PlaybackInfo> playback(String id, int ep) async {
    playbackCalls++;
    return PlaybackInfo(url: 'https://cdn.example.com/$id/$ep.m3u8');
  }

  @override
  Future<Paged<CommentItem>> comments(
    String videoId,
    int page, {
    int size = 20,
  }) async {
    commentCalls++;
    return Paged<CommentItem>(
      items: [CommentItem(id: 1, content: '评论$videoId', userName: 'u')],
      page: page,
      pages: 2,
      total: 2,
    );
  }

  @override
  Future<AuthorProfile> author(String uid) async {
    authorCalls++;
    return AuthorProfile(id: int.parse(uid), avatar: '/avatar/$uid.png');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('FeedPrefetcher', () {
    test('prefetchVideoData caches detail/comments/author/playback and warms resolved covers', () async {
      final repo = _FakeRepo();
      final prefetcher = FeedPrefetcher(repo);
      final warmed = <String>[];

      await prefetcher.prefetchVideoData(
        videoId: 'v1',
        ep: 2,
        coverUrl: '/list/v1.jpg',
        resolveCover: (raw) =>
            raw.startsWith('http') ? raw : 'https://cdn.test$raw',
        warmCover: (url) async => warmed.add(url),
      );

      expect(repo.detailCalls, 1);
      expect(prefetcher.cachedDetail('v1')?.like, 12);
      expect(prefetcher.cachedDetail('v1')?.collect, 3);
      expect(prefetcher.cachedDetail('v1')?.commentCount, 7);
      expect(prefetcher.cachedComments('v1')?.items.single.content, '评论v1');
      expect(prefetcher.cachedAuthor('42')?.avatar, '/avatar/42.png');
      expect(
        prefetcher.peekPlayback('v1', 2)?.url,
        'https://cdn.example.com/v1/2.m3u8',
      );
      expect(
        warmed,
        containsAll([
          'https://cdn.test/list/v1.jpg',
          'https://cdn.test/cover/v1.jpg',
          'https://cdn.test/avatar/42.png',
        ]),
      );
      // 封面去重后只预热一次同一地址
      expect(warmed.toSet().length, warmed.length);
    });

    test('dedupes concurrent prefetch requests', () async {
      final repo = _FakeRepo()..delay = const Duration(milliseconds: 20);
      final prefetcher = FeedPrefetcher(repo);

      await Future.wait([
        prefetcher.prefetchVideoData(videoId: 'v2', ep: 1),
        prefetcher.prefetchVideoData(videoId: 'v2', ep: 1),
      ]);

      expect(repo.detailCalls, 1);
      expect(repo.commentCalls, 1);
      expect(repo.authorCalls, 1);
      expect(repo.playbackCalls, 1);
    });

    test('failed prefetch is not cached and can be retried', () async {
      final repo = _FakeRepo()..failDetail = true;
      final prefetcher = FeedPrefetcher(repo);

      await prefetcher.prefetchVideoData(videoId: 'v3', ep: 1);
      expect(prefetcher.cachedDetail('v3'), isNull);

      repo.failDetail = false;
      await prefetcher.prefetchVideoData(videoId: 'v3', ep: 1);
      expect(prefetcher.cachedDetail('v3'), isNotNull);
      expect(repo.detailCalls, 2);
    });

    test('comments cache is shared, invalidated after posting, and pages beyond 1 are not cached', () async {
      final repo = _FakeRepo();
      final prefetcher = FeedPrefetcher(repo);

      await prefetcher.commentsFor('v9', page: 1);
      await prefetcher.commentsFor('v9', page: 1);
      expect(repo.commentCalls, 1);

      prefetcher.invalidateComments('v9');
      await prefetcher.commentsFor('v9', page: 1);
      expect(repo.commentCalls, 2);

      await prefetcher.commentsFor('v9', page: 2);
      await prefetcher.commentsFor('v9', page: 2);
      expect(repo.commentCalls, 4);
    });

    test('shouldContinue cancels remaining prefetch work', () async {
      final repo = _FakeRepo();
      final prefetcher = FeedPrefetcher(repo);
      var alive = true;

      await prefetcher.prefetchVideoData(
        videoId: 'v4',
        ep: 1,
        coverUrl: '/list/v4.jpg',
        warmCover: (_) async {},
        shouldContinue: () => alive,
      );
      expect(prefetcher.cachedDetail('v4'), isNotNull);

      final authorCallsBefore = repo.authorCalls;
      var checks = 0;
      await prefetcher.prefetchVideoData(
        videoId: 'v5',
        ep: 1,
        shouldContinue: () {
          checks++;
          alive = checks <= 1;
          return alive;
        },
      );
      // detail + 评论后取消，不应再请求作者/播放/封面
      expect(prefetcher.cachedDetail('v5'), isNotNull);
      expect(prefetcher.cachedComments('v5'), isNotNull);
      expect(repo.authorCalls, authorCallsBefore);
      expect(prefetcher.peekPlayback('v5', 1), isNull);
    });
  });
}
