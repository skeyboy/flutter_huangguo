import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// 封面图片解密（AES-128-CBC，二进制原始密文）
///
/// 来自三项目实测：CDN 存 AES-CBC 密文原始二进制，非 base64 文本。
/// key = "f5d965df75336270"，iv = "97b60394abc2fbe1"（文本按 UTF-8 取字节）。
/// 智能解密对齐 `DxCrypto.kt#decryptImageBytesSmart`：
/// 1. 已是图片魔数 → 直接透传（并裁掉尾部填充）
/// 2. 先试 PKCS7 填充
/// 3. 失败再试 NoPadding（CDN 部分密文填充不标准）
/// 4. 去尾部多余字节（NoPadding 解密会残留填充，Android/Flutter 解码器可能失败）
class CoverImageCrypto {
  CoverImageCrypto({
    String key = 'f5d965df75336270',
    String iv = '97b60394abc2fbe1',
  })  : _key = SecretKeyData(utf8.encode(key)),
        _iv = utf8.encode(iv),
        _noPad = AesCbc.with128bits(
          macAlgorithm: MacAlgorithm.empty,
          paddingAlgorithm: PaddingAlgorithm.zero,
        ),
        _pkcs7 = AesCbc.with128bits(
          macAlgorithm: MacAlgorithm.empty,
          paddingAlgorithm: PaddingAlgorithm.pkcs7,
        );

  final SecretKeyData _key;
  final List<int> _iv;
  final AesCbc _noPad;
  final AesCbc _pkcs7;

  /// 解密密文，返回明文图片字节；非密文（已是图片）直接透传。
  Future<Uint8List> decrypt(Uint8List raw) async {
    if (raw.isEmpty) {
      throw const FormatException('empty cover body');
    }
    // 已是明文图片：直接使用
    if (_isImage(raw)) return _stripTrailing(Uint8List.fromList(raw));
    if (raw.length < 16) {
      throw FormatException('cover too short: ${raw.length}');
    }
    // 1) PKCS7
    if (raw.length % 16 == 0) {
      try {
        final plain = await _pkcs7.decrypt(
          SecretBox(raw, nonce: _iv, mac: Mac.empty),
          secretKey: _key,
        );
        if (_isImage(plain)) return _stripTrailing(Uint8List.fromList(plain));
      } catch (_) {
        // 继续尝试 NoPadding
      }
    }
    // 2) NoPadding（按 16 字节对齐截断）
    final alignedLen = raw.length - (raw.length % 16);
    if (alignedLen >= 16) {
      final aligned =
          alignedLen == raw.length ? raw : Uint8List.fromList(raw.sublist(0, alignedLen));
      try {
        final plain = await _noPad.decrypt(
          SecretBox(aligned, nonce: _iv, mac: Mac.empty),
          secretKey: _key,
        );
        if (_isImage(plain)) return _stripTrailing(Uint8List.fromList(plain));
      } catch (_) {
        // 落到下面抛错
      }
    }
    throw const FormatException('decrypted bytes are not a known image');
  }

  bool _isImage(List<int> b) {
    if (b.length < 12) return false;
    // JPEG
    if (b[0] == 0xff && b[1] == 0xd8 && b[2] == 0xff) return true;
    // PNG
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4e && b[3] == 0x47) {
      return true;
    }
    // GIF
    if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return true;
    // WebP
    if (b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
        b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
      return true;
    }
    return false;
  }

  /// 截到真实图片结束标记（JPEG FFD9 / PNG IEND / WebP RIFF size）
  Uint8List _stripTrailing(Uint8List b) {
    // JPEG
    if (b.length >= 4 && b[0] == 0xff && b[1] == 0xd8) {
      for (var i = b.length - 2; i >= 2; i--) {
        if (b[i] == 0xff && b[i + 1] == 0xd9) {
          final end = i + 2;
          return end < b.length ? Uint8List.sublistView(b, 0, end) : b;
        }
      }
      return b;
    }
    // PNG
    if (b.length >= 8 && b[0] == 0x89 && b[1] == 0x50) {
      for (var i = b.length - 8; i >= 4; i--) {
        if (b[i] == 0x49 &&
            b[i + 1] == 0x45 &&
            b[i + 2] == 0x4e &&
            b[i + 3] == 0x44) {
          final end = i + 8;
          return end < b.length ? Uint8List.sublistView(b, 0, end) : b;
        }
      }
      return b;
    }
    // WebP
    if (b.length >= 12 && b[0] == 0x52 && b[1] == 0x49 && b[8] == 0x57) {
      final size = b[4] | (b[5] << 8) | (b[6] << 16) | (b[7] << 24);
      final total = size + 8;
      if (total >= 12 && total < b.length) {
        return Uint8List.sublistView(b, 0, total);
      }
    }
    return b;
  }
}
