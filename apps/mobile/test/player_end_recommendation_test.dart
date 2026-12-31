import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/src/features/player/player_page.dart';

class _RecRepo extends HuangguoRepository {
  _RecRepo(super.fallback, super.edge, super.config);

  Future<VideoCard?> Function(String id)? onNextVideo;

  @override
  Future<VideoCard?> nextVideo(String videoId) =>
      onNextVideo?.call(videoId) ?? Future.value(null);
}

Future<_RecRepo> _makeRepo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  return _RecRepo(fallback, edge, config);
}

void main() {
  test('完结后拉取下一部推荐作品', () async {
    final repo = await _makeRepo();
    String? requested;
    repo.onNextVideo = (id) async {
      requested = id;
      return VideoCard(id: 'v2', title: '下一部好剧', cover: '');
    };

    final card = await fetchRecommendedNextVideo(repo, 'v1');
    expect(requested, 'v1');
    expect(card?.id, 'v2');
    expect(card?.title, '下一部好剧');
  });

  test('推荐接口失败时静默返回 null，保留重播入口', () async {
    final repo = await _makeRepo();
    repo.onNextVideo = (_) async => throw StateError('network down');

    expect(await fetchRecommendedNextVideo(repo, 'v1'), isNull);
  });
}
