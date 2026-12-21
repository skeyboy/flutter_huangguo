import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'p256.dart';

/// 加密通道内层 HTTP 非 2xx 时抛出（body 为已解码明文，可能含 session_expired）
class EdgeInnerException implements Exception {
  EdgeInnerException(this.status, this.body);

  final int status;
  final String body;

  @override
  String toString() => 'inner http $status $body';
}

/// dx150-edge-v1 加密通道实现（ECDH P-256 + HKDF-SHA256 + AES-256-GCM）
///
/// 逐项对齐参考实现：
/// - `uni_modules/hg-edge/utssdk/app-android/index.uts`（握手 / 信封 / seq / ts）
/// - `uni_modules/hg-edge/utssdk/app-android/DxCrypto.kt`（ECDH / HKDF / IV / GCM）
///
/// 关键协议约束：
/// 1. IV = 前 8 字节 0 + 大端 4 字节 seq（位于 [8..11]，不是 [4..7]）
/// 2. 明文信封 `request` 内只允许 6 个键；`authorization` 是 `request` 的兄弟字段
/// 3. AAD 用「发送时的 seq/ts」，响应校验也必须与发送时完全一致
/// 4. ciphertext / client_pub 为无填充 base64url
class EdgeCrypto {
  EdgeCrypto({this.scope = 'dynamic', this.site = 'huangguoai.com'})
      : _gcm = AesGcm.with256bits();

  final String scope;
  final String site;
  final AesGcm _gcm;

  String? _kid;
  String? _sid;
  int _seq = 0;
  int _expiresAt = 0;
  int _clockOffset = 0;
  int _lastSeq = 0;
  int _lastTs = 0;
  SecretKey? _requestKey;
  SecretKey? _responseKey;
  String _info = '';
  P256KeyPair? _pendingKeyPair;

  int _nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  bool get _sessionValid {
    if (_requestKey == null || _responseKey == null) return false;
    if (_kid == null || _sid == null) return false;
    if (_seq >= 16384) return false;
    return (_expiresAt - _nowSec()) > 5;
  }

  bool get needsHandshake => !_sessionValid;

  /// 当前会话绑定的 kid（调试用）
  String? get kid => _kid;

  /// 生成 hello 请求体（client_pub = base64url(0x04||X||Y)，65 字节，无填充）
  Future<Map<String, dynamic>> buildHello() async {
    final keyPair = P256.generateKeyPair();
    _pendingKeyPair = keyPair;
    return {
      'v': 1,
      'type': 'hello',
      'client_pub': _b64uEncode(keyPair.publicKey),
    };
  }

  /// 解析握手响应并派生双向密钥。校验 expires_at - server_time ∈ (0, 600]。
  Future<void> acceptHello(Map<String, dynamic> res) async {
    final keyPair = _pendingKeyPair;
    if (keyPair == null) {
      throw StateError('buildHello() must be called before acceptHello()');
    }
    final kid = res['kid'] as String?;
    final sid = res['sid'] as String?;
    final serverPubB64 = res['server_pub'] as String?;
    final saltB64 = res['salt'] as String?;
    final respSite = (res['site'] as String?) ?? site;
    final serverTime = (res['server_time'] as num?)?.toInt() ?? 0;
    final expiresAt = (res['expires_at'] as num?)?.toInt() ?? 0;
    if (kid == null ||
        kid.isEmpty ||
        sid == null ||
        sid.isEmpty ||
        serverPubB64 == null ||
        serverPubB64.isEmpty ||
        saltB64 == null ||
        saltB64.isEmpty) {
      throw const FormatException('hello missing fields');
    }
    final window = expiresAt - serverTime;
    if (window <= 0 || window > 600) {
      throw FormatException('invalid session window: $window');
    }

    final serverPubBytes = _b64uDecode(serverPubB64);
    final salt = _b64uDecode(saltB64);
    final sharedBytes =
        P256.sharedSecretX(keyPair.privateKey, serverPubBytes);

    _kid = kid;
    _sid = sid;
    _seq = 0;
    _expiresAt = expiresAt;
    // ts 校正：服务端时间 - 本机握手时间
    _clockOffset = serverTime - _nowSec();
    _info = 'dx150-edge-v1\n$scope\n$respSite\n$kid\n$sid';

    final reqBytes =
        await hkdfSha256(sharedBytes, salt, utf8.encode('$_info\nreq'));
    final resBytes =
        await hkdfSha256(sharedBytes, salt, utf8.encode('$_info\nres'));
    _requestKey = SecretKeyData(reqBytes);
    _responseKey = SecretKeyData(resBytes);
    _pendingKeyPair = null;
  }

  /// 手写 HKDF-SHA256（RFC5869，32 字节输出，含 info）：
  /// PRK = HMAC-SHA256(salt, ikm); OKM = HMAC-SHA256(PRK, info||0x01)[:32]
  Future<List<int>> hkdfSha256(
      List<int> ikm, List<int> salt, List<int> info) async {
    final hmac = Hmac.sha256();
    final prk = await hmac.calculateMac(
      ikm,
      secretKey: SecretKeyData(salt),
    );
    final okm = await hmac.calculateMac(
      <int>[...info, 0x01],
      secretKey: SecretKeyData(prk.bytes),
    );
    return okm.bytes.sublist(0, 32);
  }

  /// 把内部 HTTP 请求加密为 call 信封。
  /// 明文信封：`{"request":{method,path,body,content_type,visitor_id,channel_code}}`
  /// 带 token 时 `authorization` 与 `request` 同级，不放入 request 内。
  Future<Map<String, dynamic>> encryptCall({
    required String method,
    required String path,
    String? body,
    String? authorization,
    String visitorId = '',
  }) async {
    if (!_sessionValid) {
      throw StateError('no valid session; handshake required');
    }
    _seq++;
    final seq = _seq;
    final ts = _nowSec() + _clockOffset;
    _lastSeq = seq;
    _lastTs = ts;

    final hasBody = body != null && body.isNotEmpty;
    final inner = <String, dynamic>{
      'method': method.toUpperCase(),
      'path': _normalizePath(path),
      'body': hasBody ? base64.encode(utf8.encode(body)) : '',
      'content_type': hasBody ? 'application/json' : '',
      'visitor_id': visitorId,
      'channel_code': '',
    };
    final envelope = <String, dynamic>{'request': inner};
    if (authorization != null && authorization.isNotEmpty) {
      envelope['authorization'] = authorization;
    }
    final plain = utf8.encode(jsonEncode(envelope));
    final secretBox = await _gcm.encrypt(
      plain,
      secretKey: _requestKey!,
      nonce: _ivFor(seq),
      aad: utf8.encode('$_info\nreq\n$seq\n$ts'),
    );
    return {
      'v': 1,
      'type': 'call',
      'kid': _kid,
      'sid': _sid,
      'seq': seq,
      'ts': ts,
      'ciphertext': _b64uEncode(secretBox.concatenation(nonce: false)),
    };
  }

  /// 解密 result，逐项核对 sid/kid/seq/ts（与发送时一致），返回内层 HTTP 响应 Map。
  Future<Map<String, dynamic>> decryptResult(Map<String, dynamic> res) async {
    if (res['sid'] != _sid ||
        res['kid'] != _kid ||
        (res['seq'] as num?)?.toInt() != _lastSeq) {
      throw const FormatException('response mismatch (sid/kid/seq)');
    }
    final ts = (res['ts'] as num?)?.toInt() ?? -1;
    if (ts != _lastTs) {
      throw const FormatException('response mismatch (ts)');
    }
    final cipher = res['ciphertext'] as String? ?? '';
    if (cipher.isEmpty) throw const FormatException('empty ciphertext');
    final ct = _b64uDecode(cipher);
    if (ct.length < 16) throw const FormatException('ciphertext too short');
    final box = SecretBox(
      ct.sublist(0, ct.length - 16),
      nonce: _ivFor(_lastSeq),
      mac: Mac(ct.sublist(ct.length - 16)),
    );
    final plain = await _gcm.decrypt(
      box,
      secretKey: _responseKey!,
      aad: utf8.encode('$_info\nres\n$_lastSeq\n$_lastTs'),
    );
    return jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
  }

  /// 提取内层 body 文本（status/headers/body 结构）；非 2xx 抛 [EdgeInnerException]
  String extractBody(Map<String, dynamic> httpEnvelope) {
    final status = (httpEnvelope['status'] as num?)?.toInt() ?? 0;
    final bodyB64 = httpEnvelope['body'] as String? ?? '';
    var bodyText = '';
    if (bodyB64.isNotEmpty) {
      try {
        bodyText = utf8.decode(base64.decode(bodyB64));
      } catch (_) {
        bodyText = '';
      }
    }
    if (status < 200 || status >= 300) {
      throw EdgeInnerException(status, bodyText);
    }
    if (bodyText.isEmpty) return '{}';
    return bodyText;
  }

  String _normalizePath(String raw) {
    var p = raw.trim();
    final scheme = p.indexOf('://');
    if (scheme >= 0) {
      final slash = p.indexOf('/', scheme + 3);
      if (slash >= 0) p = p.substring(slash);
    }
    return p.trim();
  }

  /// IV = 12 字节，前 8 字节为 0，后 4 字节大端 seq（对齐 Kotlin buildIv）
  Uint8List _ivFor(int seq) {
    final iv = Uint8List(12);
    iv[8] = (seq >> 24) & 0xff;
    iv[9] = (seq >> 16) & 0xff;
    iv[10] = (seq >> 8) & 0xff;
    iv[11] = seq & 0xff;
    return iv;
  }

  static String _b64uEncode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static Uint8List _b64uDecode(String s) {
    final norm = s.contains('=') ? s : base64Url.normalize(s);
    return Uint8List.fromList(base64Url.decode(norm));
  }

  /// 会话失效（服务端 session_expired / 换线路）时强制下次重握手
  void invalidate() {
    _kid = null;
    _sid = null;
    _requestKey = null;
    _responseKey = null;
    _seq = 0;
    _lastSeq = 0;
    _lastTs = 0;
  }
}
