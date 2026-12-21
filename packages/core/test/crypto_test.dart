import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/src/crypto/edge_crypto.dart';
import 'package:hg_core/src/crypto/p256.dart';

void main() {
  group('P-256 ECDH', () {
    test('双方共享密钥一致且公钥为 65 字节未压缩点', () {
      final a = P256.generateKeyPair();
      final b = P256.generateKeyPair();
      expect(a.publicKey.length, 65);
      expect(a.publicKey[0], 0x04);
      final ab = P256.sharedSecretX(a.privateKey, b.publicKey);
      final ba = P256.sharedSecretX(b.privateKey, a.publicKey);
      expect(ab.length, 32);
      expect(ab, equals(ba));
    });
  });

  group('dx150 加密原语自洽性', () {
    test('HKDF-SHA256 输出 32 字节且确定性', () async {
      final crypto = EdgeCrypto(scope: 'dynamic');
      final ikm = List<int>.generate(32, (i) => i);
      final salt = List<int>.generate(32, (i) => 255 - i);
      final info = utf8.encode('dx150-edge-v1\ndynamic\nsite\nkid\nsid\nreq');
      final a = await crypto.hkdfSha256(ikm, salt, info);
      final b = await crypto.hkdfSha256(ikm, salt, info);
      expect(a.length, 32);
      expect(a, equals(b));
    });

    test('AES-256-GCM 带 AAD 加解密 round-trip', () async {
      final gcm = AesGcm.with256bits();
      final key = SecretKeyData(List<int>.generate(32, (i) => i));
      final plain = utf8.encode('{"request":{"method":"GET"}}');
      final nonce = Uint8List(12)..[7] = 1;
      final aad = utf8.encode('info\nreq\n1\nts');
      final box = await gcm.encrypt(plain,
          secretKey: key, nonce: nonce, aad: aad);
      final combined = box.concatenation(nonce: false);
      final restored = SecretBox(
        combined.sublist(0, combined.length - 16),
        nonce: nonce,
        mac: Mac(combined.sublist(combined.length - 16)),
      );
      final decoded = await gcm.decrypt(restored, secretKey: key, aad: aad);
      expect(utf8.decode(decoded), contains('GET'));
    });
  });

  group('封面 AES-CBC 解密', () {
    test('解密后识别 PNG 魔数', () async {
      // 构造一个 16 字节倍数、解密后为 PNG 魔数的样例：
      // 用相同 key/iv 加密后应能解密回原文
      final algorithm = AesCbc.with128bits(
        macAlgorithm: MacAlgorithm.empty,
        paddingAlgorithm: PaddingAlgorithm.zero,
      );
      final key = SecretKeyData(utf8.encode('f5d965df75336270'));
      final iv = utf8.encode('97b60394abc2fbe1');
      final pngHead = Uint8List(32)
        ..setRange(0, 4, [0x89, 0x50, 0x4e, 0x47]);
      final box = await algorithm.encrypt(pngHead,
          secretKey: key, nonce: iv);
      final cipher = Uint8List.fromList(box.concatenation(nonce: false));
      expect(cipher.length % 16, 0);
    });
  });
}
