// 临时：打印 playback 返回的流地址
import 'dart:convert';
import 'dart:io';

import 'package:hg_core/src/crypto/edge_crypto.dart';

Future<void> main(List<String> args) async {
  final base = args.isNotEmpty ? args[0] : 'https://d2prlw64zv3q3a.cloudfront.net';
  final id = args.length > 1 ? args[1] : '12297';
  final ep = args.length > 2 ? args[2] : '1';
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  final crypto = EdgeCrypto(scope: 'playback');
  final hello = await crypto.buildHello();
  final req = await client.postUrl(Uri.parse('$base/api/playback/request'));
  req.headers.set('Content-Type', 'application/json');
  req.write(jsonEncode(hello));
  final helloRes = jsonDecode(await (await req.close()).transform(utf8.decoder).join()) as Map<String, dynamic>;
  await crypto.acceptHello(helloRes);
  final env = await crypto.encryptCall(
    method: 'POST',
    path: '/api/videos/$id/episodes/$ep/playback',
    body: '{}',
    visitorId: '0123456789abcdef0123456789abcdef',
  );
  final r2 = await client.postUrl(Uri.parse('$base/api/playback/request'));
  r2.headers.set('Content-Type', 'application/json');
  r2.write(jsonEncode(env));
  final callRes = jsonDecode(await (await r2.close()).transform(utf8.decoder).join()) as Map<String, dynamic>;
  final inner = await crypto.decryptResult(callRes);
  final text = crypto.extractBody(inner);
  print(text);
  client.close(force: true);
}
