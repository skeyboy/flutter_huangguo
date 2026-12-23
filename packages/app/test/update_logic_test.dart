import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hg_app/src/features/update/update_logic.dart';
import 'package:hg_app/src/features/update/update_models.dart';

ReleaseAsset _asset(String name, {int size = 1024}) => ReleaseAsset(
      name: name,
      url: 'https://github.com/example/app/releases/download/v1.1.4/$name',
      size: size,
    );

void main() {
  group('UpdateLogic.isNewerVersion', () {
    test('v 前缀与多段版本号比较', () {
      expect(UpdateLogic.isNewerVersion('v1.1.4', '1.0.0'), isTrue);
      expect(UpdateLogic.isNewerVersion('V1.0.1', '1.0.0'), isTrue);
      expect(UpdateLogic.isNewerVersion('1.10.0', '1.9.9'), isTrue);
      expect(UpdateLogic.isNewerVersion('1.0.10', '1.0.9'), isTrue);
      expect(UpdateLogic.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(UpdateLogic.isNewerVersion('v0.9.9', '1.0.0'), isFalse);
      expect(UpdateLogic.isNewerVersion('', '1.0.0'), isFalse);
      expect(UpdateLogic.isNewerVersion('v1.2.0-beta.1', '1.2.0'), isFalse);
    });
  });

  group('UpdateLogic.pickApkAsset', () {
    const splitApks = [
      'app-arm64-v8a-release.apk',
      'app-armeabi-v7a-release.apk',
      'app-x86_64-release.apk',
    ];

    test('Flutter split-per-abi 命名', () {
      final assets = splitApks.map(_asset).toList();
      expect(UpdateLogic.pickApkAsset(assets, 'arm64-v8a')?.name,
          'app-arm64-v8a-release.apk');
      expect(UpdateLogic.pickApkAsset(assets, 'armeabi-v7a')?.name,
          'app-armeabi-v7a-release.apk');
      expect(UpdateLogic.pickApkAsset(assets, 'x86_64')?.name,
          'app-x86_64-release.apk');
    });

    test('HGV8a / HGV7a 命名', () {
      final assets = [_asset('HGV7a.apk'), _asset('HGV8a.apk')];
      expect(UpdateLogic.pickApkAsset(assets, 'arm64-v8a')?.name, 'HGV8a.apk');
      expect(UpdateLogic.pickApkAsset(assets, 'armeabi-v7a')?.name, 'HGV7a.apk');
      expect(UpdateLogic.pickApkAsset(assets, 'x86_64'), isNull);
    });

    test('通用 APK 兜底与非 APK 资产忽略', () {
      final assets = [
        _asset('SHA256SUMS'),
        _asset('release-notes.md'),
        _asset('app-release.apk'),
      ];
      expect(UpdateLogic.pickApkAsset(assets, 'arm64-v8a')?.name,
          'app-release.apk');
      expect(UpdateLogic.pickApkAsset([_asset('SHA256SUMS')], 'arm64-v8a'),
          isNull);
    });
  });

  group('UpdateLogic.cacheFileName', () {
    test('清理路径非法字符', () {
      expect(UpdateLogic.cacheFileName('v1.1.4+beta/1', 'arm64-v8a'),
          'hg_v1.1.4_beta_1_arm64-v8a.apk');
    });
  });

  group('UpdateLogic.isValidApk', () {
    test('校验 ZIP/APK 魔数与大小', () {
      final dir = Directory.systemTemp.createTempSync('hg_update_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.apk');
      file.writeAsBytesSync(List<int>.filled(2048, 0));
      expect(UpdateLogic.isValidApk(file), isFalse);

      file.writeAsBytesSync([
        0x50, 0x4b, 0x03, 0x04,
        ...List<int>.filled(2044, 0),
      ]);
      expect(UpdateLogic.isValidApk(file, expectedSize: 2048), isTrue);
      expect(UpdateLogic.isValidApk(file, expectedSize: 4096), isFalse);
      expect(UpdateLogic.isValidApk(File('${dir.path}/missing.apk')), isFalse);
    });
  });
}
