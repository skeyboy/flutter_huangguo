import 'dart:math';
import 'dart:typed_data';

/// NIST P-256（secp256r1）曲线上的 ECDH。
///
/// `cryptography` 2.x 的纯 Dart ECDH 直接抛 UnimplementedError（需原生插件），
/// 这里用 BigInt 实现最小可用的 keygen + shared secret，算法与参考实现
/// `DxCrypto.kt`（secp256r1 未压缩点）逐字节等价，可在 Dart VM 上单测。
class P256 {
  static final BigInt p = BigInt.parse(
      'ffffffff00000001000000000000000000000000ffffffffffffffffffffffff',
      radix: 16);
  static final BigInt _a = p - BigInt.from(3);
  static final BigInt _b = BigInt.parse(
      '5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b',
      radix: 16);
  static final BigInt _gx = BigInt.parse(
      '6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296',
      radix: 16);
  static final BigInt _gy = BigInt.parse(
      '4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5',
      radix: 16);
  static final BigInt _n = BigInt.parse(
      'ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551',
      radix: 16);
  static final _Point _g = _Point(_gx, _gy);

  /// 生成密钥对：私钥 d ∈ [1, n-1]，公钥为 65 字节未压缩点 0x04||X||Y
  static P256KeyPair generateKeyPair() {
    final rnd = Random.secure();
    BigInt d;
    do {
      final bytes = Uint8List(32);
      for (var i = 0; i < 32; i++) {
        bytes[i] = rnd.nextInt(256);
      }
      d = _bytesToBigInt(bytes);
    } while (d == BigInt.zero || d >= _n);
    final pub = _multiply(d, _g);
    if (pub == null) throw StateError('invalid key pair');
    final out = Uint8List(65);
    out[0] = 0x04;
    out.setRange(1, 33, _bigIntToFixed32(pub.x));
    out.setRange(33, 65, _bigIntToFixed32(pub.y));
    return P256KeyPair(d, out);
  }

  /// ECDH：返回共享点的 X 坐标（32 字节大端），与 Android KeyAgreement 输出一致
  static Uint8List sharedSecretX(BigInt privateKey, List<int> serverUncompressed) {
    if (serverUncompressed.length != 65 || serverUncompressed[0] != 0x04) {
      throw const FormatException('invalid server_pub');
    }
    final x = _bytesToBigInt(serverUncompressed.sublist(1, 33));
    final y = _bytesToBigInt(serverUncompressed.sublist(33, 65));
    if (x >= p || y >= p) throw const FormatException('server_pub out of range');
    if ((y * y - (x * x * x + _a * x + _b)) % p != BigInt.zero) {
      throw const FormatException('server_pub not on curve');
    }
    final shared = _multiply(privateKey, _Point(x, y));
    if (shared == null) throw const FormatException('invalid shared point');
    return _bigIntToFixed32(shared.x);
  }

  static BigInt _bytesToBigInt(List<int> bytes) {
    var v = BigInt.zero;
    for (final b in bytes) {
      v = (v << 8) | BigInt.from(b & 0xff);
    }
    return v;
  }

  static Uint8List _bigIntToFixed32(BigInt v) {
    final hex = v.toRadixString(16).padLeft(64, '0');
    final out = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }

  static _Point? _add(_Point? p1, _Point? p2) {
    if (p1 == null) return p2;
    if (p2 == null) return p1;
    if (p1.x == p2.x) {
      if ((p1.y + p2.y) % p == BigInt.zero) return null;
      return _double(p1);
    }
    final inv = (p2.x - p1.x) % p;
    final l = ((p2.y - p1.y) % p) * inv.modInverse(p) % p;
    final x = (l * l - p1.x - p2.x) % p;
    final y = (l * (p1.x - x) - p1.y) % p;
    return _Point(x, y);
  }

  static _Point? _double(_Point pt) {
    if (pt.y == BigInt.zero) return null;
    final l = ((BigInt.from(3) * pt.x * pt.x + _a) % p) *
        (BigInt.two * pt.y % p).modInverse(p) %
        p;
    final x = (l * l - BigInt.two * pt.x) % p;
    final y = (l * (pt.x - x) - pt.y) % p;
    return _Point(x, y);
  }

  static _Point? _multiply(BigInt k, _Point pt) {
    _Point? result;
    _Point? addend = pt;
    var e = k;
    while (e > BigInt.zero) {
      final cur = addend;
      if (cur == null) break;
      if (e.isOdd) result = _add(result, cur);
      addend = _double(cur);
      e = e >> 1;
    }
    return result;
  }
}

class _Point {
  const _Point(this.x, this.y);
  final BigInt x;
  final BigInt y;
}

/// P-256 密钥对（私钥为标量 d，公钥为 65 字节未压缩点）
class P256KeyPair {
  const P256KeyPair(this.privateKey, this.publicKey);
  final BigInt privateKey;
  final Uint8List publicKey;
}
