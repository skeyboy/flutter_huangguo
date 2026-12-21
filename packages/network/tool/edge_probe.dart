// 临时实测脚本：验证 dx150-edge-v1 加密通道（握手 + 调用 + 解密）
// 运行：fvm dart run tool/edge_probe.dart [baseUrl]
import 'dart:convert';
import 'dart:io';

import 'package:hg_core/src/crypto/edge_crypto.dart';

Future<Map<String, dynamic>> postJson(
    HttpClient client, String url, Map<String, dynamic> body) async {
  final req = await client.postUrl(Uri.parse(url));
  req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
  req.headers.set(HttpHeaders.acceptHeader, 'application/json');
  req.write(jsonEncode(body));
  final resp = await req.close();
  final text = await resp.transform(utf8.decoder).join();
  print('[POST] $url -> ${resp.statusCode} ${text.length > 220 ? '${text.substring(0, 220)}...' : text}');
  if (resp.statusCode < 200 || resp.statusCode >= 300) {
    throw StateError('http ${resp.statusCode} $text');
  }
  return jsonDecode(text) as Map<String, dynamic>;
}

Future<void> main(List<String> args) async {
  final base = args.isNotEmpty ? args[0] : 'https://d2prlw64zv3q3a.cloudfront.net';
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);

  for (final scope in ['dynamic', 'public', 'playback']) {
    final crypto = EdgeCrypto(scope: scope);
    final hello = await crypto.buildHello();
    print('=== scope=$scope base=$base');
    final helloRes = await postJson(client, '$base/api/$scope/request', hello);
    if (helloRes['type'] != 'hello') {
      print('!! hello rejected: $helloRes');
      continue;
    }
    await crypto.acceptHello(helloRes);
    print('handshake ok kid=${helloRes['kid']} site=${helloRes['site']}');

    for (var i = 0; i < 2; i++) {
      final String method;
      final String path;
      String? body;
      if (scope == 'playback') {
        method = 'POST';
        path = '/api/videos/20234/episodes/1/playback';
        body = '{}';
      } else if (scope == 'public') {
        method = 'GET';
        path = '/api/ranks/hot';
      } else {
        method = 'GET';
        path = '/api/home';
      }
      final env = await crypto.encryptCall(
        method: method,
        path: path,
        body: body,
        visitorId: '0123456789abcdef0123456789abcdef',
      );
      final callRes = await postJson(client, '$base/api/$scope/request', env);
      if (callRes['type'] == 'error') {
        print('!! call error: $callRes');
        break;
      }
      final inner = await crypto.decryptResult(callRes);
      final text = crypto.extractBody(inner);
      print('call#$i $method $path -> ${text.length} bytes: '
          '${text.length > 180 ? '${text.substring(0, 180)}...' : text}');
    }
  }
  client.close(force: true);
}
