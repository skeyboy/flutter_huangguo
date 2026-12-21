// 临时脚本：用真实接口响应验证模型反序列化（找出剩余类型强转问题）
// 运行：fvm dart run tool/parse_probe.dart
import 'dart:convert';
import 'dart:io';

import 'package:hg_models/hg_models.dart';

Future<dynamic> getJson(HttpClient client, String url) async {
  final req = await client.getUrl(Uri.parse(url));
  req.headers.set(HttpHeaders.acceptHeader, 'application/json');
  req.headers.set('Referer', 'https://huangguoai.com/');
  final resp = await req.close();
  final text = await resp.transform(utf8.decoder).join();
  if (resp.statusCode != 200) throw StateError('$url -> ${resp.statusCode}');
  return jsonDecode(text);
}

Future<void> main() async {
  final client = HttpClient();
  const base = 'https://d2prlw64zv3q3a.cloudfront.net';
  var failed = 0;
  Future<void> check(String name, Future<void> Function() fn) async {
    try {
      await fn();
      print('PASS $name');
    } catch (e, st) {
      failed++;
      print('FAIL $name -> $e');
      print(st.toString().split('\n').take(4).join('\n'));
    }
  }

  await check('home', () async {
    final raw = await getJson(client, '$base/api/home');
    final home = HomeData.fromJson(raw['data']);
    print('  banners=${home.banners?.length} featured=${home.featured?.length} '
        'latest=${home.latest?.length} cate=${home.cateRec?.length} '
        'topic=${home.topicRec?.length}');
  });
  await check('latest', () async {
    final raw = await getJson(client, '$base/api/home/latest?page=1');
    final items = (raw['data']['items'] as List)
        .map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
        .toList();
    print('  items=${items.length} first=${items.first.id}/${items.first.title}');
  });
  await check('categories', () async {
    final raw = await getJson(client, '$base/api/site/categories/video');
    final items = (raw['data']['items'] as List)
        .map((e) => CategoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
    print('  items=${items.length} first=${items.first.id}/${items.first.route}');
  });
  await check('ranks', () async {
    final raw = await getJson(client, '$base/api/ranks/hot');
    final items = (raw['data']['items'] as List)
        .map((e) => RankItem.fromJson(e as Map<String, dynamic>))
        .toList();
    print('  items=${items.length} first=${items.first.videoId}/${items.first.title}');
  });
  await check('topics', () async {
    final raw = await getJson(client, '$base/api/topics');
    final items = (raw['data']['items'] as List)
        .map((e) => TopicItem.fromJson(e as Map<String, dynamic>))
        .toList();
    print('  items=${items.length} first=${items.first.id}/${items.first.title}');
  });
  await check('category videos', () async {
    final raw = await getJson(client, '$base/api/videos/category/ai-duanju?page=1&size=20');
    final items = (raw['data']['items'] as List)
        .map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
        .toList();
    print('  items=${items.length} first=${items.first.id}/${items.first.title}');
  });
  await check('search', () async {
    final raw = await getJson(
        client, '$base/api/search?q=${Uri.encodeQueryComponent('深情')}&page=1');
    final items = (raw['data']['items'] as List)
        .map((e) => VideoCard.fromJson(e as Map<String, dynamic>))
        .toList();
    print('  items=${items.length} first=${items.isEmpty ? '-' : items.first.id}');
  });
  await check('detail', () async {
    final raw = await getJson(client, '$base/api/videos/20234');
    final d = VideoDetail.fromJson(raw['data']);
    print('  id=${d.id} title=${d.title} episodes=${d.episodes?.length} '
        'score=${d.score} tags=${d.tags?.length}');
  });
  await check('playback', () async {
    final req = await client.postUrl(Uri.parse('$base/api/videos/20234/episodes/1/playback'));
    req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    req.headers.set('Referer', 'https://huangguoai.com/');
    req.write('{}');
    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    final map = jsonDecode(text) as Map<String, dynamic>;
    final data = map['data'] as Map<String, dynamic>;
    final streams = data['streams'] as Map<String, dynamic>? ?? {};
    final info = PlaybackInfo(
      url: streams['main'] as String? ?? '',
      timestamp: (data['timestamp'] as num?)?.toInt(),
      manifestMethod: data['manifest_method'] as String?,
      hevc: streams['hevc'] as String?,
      cdn: data['cdn'] as Map<String, dynamic>?,
    );
    print('  url=${info.url.substring(0, 48)}... hevc="${info.hevc}"');
  });

  client.close(force: true);
  print(failed == 0 ? 'ALL PASS' : '$failed FAILED');
  exit(failed == 0 ? 0 : 1);
}
