// 临时探测：专题详情接口 -> 归一化 -> TopicDetail 反序列化
// 运行：dart run tool/topic_probe.dart
import 'dart:convert';
import 'dart:io';

import 'package:hg_models/hg_models.dart';

Future<Map<String, dynamic>> _get(HttpClient client, String url) async {
  final req = await client.getUrl(Uri.parse(url));
  req.headers.set(HttpHeaders.refererHeader, 'https://huangguoai.com/');
  req.headers.set(HttpHeaders.acceptHeader, 'application/json');
  final resp = await req.close();
  final text = await resp.transform(utf8.decoder).join();
  return jsonDecode(text) as Map<String, dynamic>;
}

Future<void> main() async {
  final base = 'https://d2prlw64zv3q3a.cloudfront.net';
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  final topics = await _get(client, '$base/api/topics');
  final items = (topics['data']['items'] as List).cast<Map>();
  for (final t in items.take(3)) {
    final slug = t['slug'] as String;
    final env = await _get(client, '$base/api/topics/$slug?page=1&size=20');
    final data = Map<String, dynamic>.from(env['data'] as Map);
    final rawVideos = data['videos'];
    if (rawVideos is Map) {
      final videos = Map<String, dynamic>.from(rawVideos);
      data['videos'] = videos['items'] ?? const [];
      final pg = videos['pagination'];
      if (pg is Map) {
        data['page'] ??= pg['page'];
        data['pages'] ??= pg['pages'];
        data['total'] ??= pg['total'];
      }
    }
    final detail = TopicDetail.fromJson(data);
    print('OK $slug: title=${detail.topic.title} videos=${detail.videos?.length} '
        'page=${detail.page}/${detail.pages} total=${detail.total} '
        'related=${detail.related?.length}');
  }
  client.close(force: true);
}
