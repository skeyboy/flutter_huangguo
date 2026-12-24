import 'dart:ffi';
import 'dart:io';

import 'update_models.dart';

/// 与平台无关的版本比较 / ABI 匹配 / APK 缓存校验逻辑，便于单元测试。
abstract final class UpdateLogic {
  /// 去掉 tag 前缀 v/V 与构建元数据，仅保留主版本数字段。
  static String normalizeVersion(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final match = RegExp(r'^\d+(?:\.\d+)*').firstMatch(cleaned);
    return match?.group(0) ?? '';
  }

  /// 比较 `a` 是否严格新于 `b`（按数字段逐段比较，缺段按 0 处理）。
  static bool isNewerVersion(String remoteTag, String currentVersion) {
    final a = normalizeVersion(remoteTag);
    final b = normalizeVersion(currentVersion);
    if (a.isEmpty || b.isEmpty) return false;
    final av = a.split('.').map(int.tryParse).toList();
    final bv = b.split('.').map(int.tryParse).toList();
    final len = av.length > bv.length ? av.length : bv.length;
    for (var i = 0; i < len; i++) {
      final x = i < av.length ? (av[i] ?? 0) : 0;
      final y = i < bv.length ? (bv[i] ?? 0) : 0;
      if (x > y) return true;
      if (x < y) return false;
    }
    return false;
  }

  /// 当前 Dart VM 进程对应的 Android ABI 标识。
  static String currentAndroidAbi() {
    return switch (Abi.current()) {
      Abi.androidArm64 => 'arm64-v8a',
      Abi.androidArm => 'armeabi-v7a',
      Abi.androidX64 => 'x86_64',
      Abi.androidIA32 => 'x86',
      Abi.androidRiscv64 => 'riscv64',
      _ => 'unknown',
    };
  }

  /// 按 ABI 返回资产文件名关键字（优先级从高到低）。
  static List<String> assetKeywords(String abi) {
    return switch (abi) {
      'arm64-v8a' => const ['arm64-v8a', 'arm64', 'v8a', 'aarch64'],
      'armeabi-v7a' => const ['armeabi-v7a', 'armeabi', 'v7a', 'armv7'],
      'x86_64' => const ['x86_64', 'x64', 'amd64'],
      'x86' => const ['x86', 'i686'],
      _ => const [],
    };
  }

  /// 通用 APK 文件名中若含其它 ABI 关键字则不能作为当前 ABI 的包。
  static const List<String> _otherAbiTokens = [
    'arm64-v8a',
    'armeabi-v7a',
    'armeabi',
    'aarch64',
    'armv7',
    'x86_64',
    'x86',
    'v8a',
    'v7a',
    'universal',
  ];

  /// 从 Release 资产中挑选与当前 ABI 匹配的 APK。
  ///
  /// 本仓库 Release 资产命名：
  /// - `app-arm64-v8a-release.apk` / `app-armeabi-v7a-release.apk`
  /// 找不到 ABI 专属包时，回退到不含 ABI 标记的通用 APK（如 `app-release.apk`）。
  static ReleaseAsset? pickApkAsset(List<ReleaseAsset> assets, String abi) {
    final apks = assets
        .where((a) => a.name.toLowerCase().endsWith('.apk'))
        .toList(growable: false);
    if (apks.isEmpty) return null;

    final keywords = assetKeywords(abi);
    for (final keyword in keywords) {
      for (final asset in apks) {
        final name = asset.name.toLowerCase();
        // 防止 x86 误命中 x86_64（关键字 "x86" 是其子串）
        if (abi == 'x86' && name.contains('x86_64')) continue;
        if (name.contains(keyword)) return asset;
      }
    }

    // 通用包：文件名中不含任何其它架构标记
    for (final asset in apks) {
      final name = asset.name.toLowerCase();
      if (!_otherAbiTokens.any(name.contains)) return asset;
    }
    return null;
  }

  /// 生成本地 APK 缓存文件名（排除路径非法字符）。
  static String cacheFileName(String tag, String abi) {
    String sanitize(String s) =>
        s.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return 'hg_${sanitize(tag)}_${sanitize(abi)}.apk';
  }

  /// 校验 APK 文件是否完整可用（存在、非空、大小匹配、ZIP/APK 魔数）。
  static bool isValidApk(File file, {int? expectedSize}) {
    try {
      if (!file.existsSync()) return false;
      final length = file.lengthSync();
      if (length < 1024) return false;
      if (expectedSize != null && expectedSize > 0 && length != expectedSize) {
        return false;
      }
      final raf = file.openSync();
      try {
        final bytes = raf.readSync(4);
        if (bytes.length < 4) return false;
        // PK\x03\x04：标准 ZIP local file header（APK 本质为 ZIP）
        return bytes[0] == 0x50 &&
            bytes[1] == 0x4b &&
            bytes[2] == 0x03 &&
            bytes[3] == 0x04;
      } finally {
        raf.closeSync();
      }
    } catch (_) {
      return false;
    }
  }
}
