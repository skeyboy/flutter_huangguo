// 临时探测：相关推荐与按标签筛选接口
// 运行：dart run tool/tag_probe.dart
import 'dart:convert';
import 'dart:io';

const _hosts = [
  'https://9c2a.ptbfjrhdzn.cc',
  'https://4b68.rrnmegwguz.cc',
  'https://d2prlw64zv3q3a.cloudfront.net',
  'https://d2f1636icqru0f.cloudfront.net',
];

Future<String?> _base(HttpClient client) async {
  for (final h in _hosts) {
    try {
      final req = await client.getUrl(Uri.parse('$h/api/videos?page=1&size=2'));
      req.headers.set(HttpHeaders.refererHeader, 'https://huangguoai.com/');
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final resp = await req.close();
      final text = await resp.transform(utf8.decoder).join();
      if (resp.statusCode == 200 && text.contains('items')) {
        print('BASE OK $h');
        return h;
      }
      print('BASE ${resp.statusCode} $h');
    } catch (e) {
      print('BASE ERR $h $e');
    }
  }
  return null;
}

Future<Object?> _get(HttpClient client, String url) async {
  try {
    final req = await client.getUrl(Uri.parse(url));
    req.headers.set(HttpHeaders.refererHeader, 'https://huangguoai.com/');
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final resp = await req.close();
    final text = await resp.transform(utf8.decoder).join();
    print('GET ${resp.statusCode} $url');
    if (text.isEmpty) return null;
    return jsonDecode(text);
  } catch (e) {
    print('GET ERR $url $e');
    return null;
  }
}

Future<void> main() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  final base = await _base(client);
  if (base == null) {
    client.close(force: true);
    return;
  }

  // 1) 取一个视频 id
  final list = await _get(client, '$base/api/videos?page=1&size=3');
  final items = ((list as Map?)?['data']?['items'] as List?) ?? const [];
  if (items.isEmpty) {
    print('no videos');
    client.close(force: true);
    return;
  }
  final first = Map<String, dynamic>.from(items.first as Map);
  final id = '${first['id']}';
  print('video id=$id title=${first['title']} tags=${first['tags']}');

  // 2) 详情原始字段
  final detail = await _get(client, '$base/api/videos/$id');
  final ddata = (detail as Map?)?['data'] as Map?;
  print('DETAIL keys=${ddata?.keys.toList()}');
  print('DETAIL tags=${ddata?['tags']}');
  print('DETAIL tag_links=${ddata?['tag_links']}');

  // 3) 相关推荐
  final rel = await _get(client, '$base/api/videos/$id/related?page=1&size=20');
  final relData = (rel as Map?)?['data'];
  print('RELATED type=${relData.runtimeType} keys=${relData is Map ? relData.keys.toList() : '-'}');
  if (relData is Map) {
    final relItems = relData['items'];
    print('RELATED items=${relItems is List ? relItems.length : relItems.runtimeType} '
        'pagination=${relData['pagination']}');
    if (relItems is List && relItems.isNotEmpty) {
      print('RELATED first keys=${(relItems.first as Map).keys.toList()}');
      print('RELATED first id=${relItems.first['id']} title=${relItems.first['title']}');
    }
  }

  // 4) 标签筛选：用 tags 的第一个标签名 与 tag_links 的 slug 分别尝试
  final tags = (ddata?['tags'] as List?)?.cast<String>() ?? const <String>[];
  final tagLinkUrl = ((ddata?['tag_links'] as List?)?.isNotEmpty ?? false)
      ? '${(ddata!['tag_links'] as List).first['url']}'
      : null;
  print('TAG LINK URL=$tagLinkUrl');
  if (tags.isNotEmpty) {
    final name = tags.first;
    for (final path in [
      '/api/videos/tag/${Uri.encodeComponent(name)}?page=1&size=20',
      '/api/search?q=${Uri.encodeComponent(name)}&page=1',
    ]) {
      final r = await _get(client, '$base$path');
      final d = (r as Map?)?['data'];
      final n = d is Map ? (d['items'] is List ? (d['items'] as List).length : '-') : (d is List ? d.length : '-');
      print('FILTER $path -> ${r.runtimeType} data=${d.runtimeType} items=$n '
          'pagination=${d is Map ? d['pagination'] : '-'}');
      if (d is Map && d['items'] is List && (d['items'] as List).isNotEmpty) {
        print('  first keys=${(d['items'] as List).first is Map ? (d['items'] as List).first.keys.toList() : '-'}');
      }
    }
  }
  if (tagLinkUrl != null) {
    // /tag/{slug}/ -> slug
    final slug = tagLinkUrl.split('/').where((s) => s.isNotEmpty).last;
    final r = await _get(client, '$base/api/videos/tag/${Uri.encodeComponent(slug)}?page=1&size=20');
    final d = (r as Map?)?['data'];
    final n = d is Map ? (d['items'] is List ? (d['items'] as List).length : '-') : '-';
    print('FILTER SLUG $slug -> data=${d.runtimeType} items=$n pagination=${d is Map ? d['pagination'] : '-'}');
    if (d is Map && d['items'] is List && (d['items'] as List).isNotEmpty) {
      print('  first title=${(d['items'] as List).first['title']}');
    }
  }
  client.close(force: true);
}
