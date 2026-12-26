import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';

void main() {
  group('HgRuntimeConfig.resolveCover', () {
    test('相对路径改写为 webp 投递地址（默认域名可用）', () {
      final config = HgRuntimeConfig();
      expect(
        config.resolveCover('/upload_01/upload/20261220/a.jpeg'),
        'https://new2.bnghgs.cn/upload_01/upload/20261220/a.jpeg.webp',
      );
      expect(
        config.resolveCover('upload_01/upload/b.jpg'),
        'https://new2.bnghgs.cn/upload_01/upload/b.jpg.webp',
      );
      expect(
        config.resolveCover('/upload_01/xiao/c.png'),
        'https://new2.bnghgs.cn/upload_01/xiao/c.png.webp',
      );
    });

    test('历史/已失效封面域名改写为 webp 投递地址', () {
      final config = HgRuntimeConfig();
      expect(
        config.resolveCover('https://pic.hfdqcn.cn/upload_01/upload/a.jpeg'),
        'https://new2.bnghgs.cn/upload_01/upload/a.jpeg.webp',
      );
      expect(
        config.resolveCover('https://huangguoai.com/upload_01/upload/a.jpg'),
        'https://new2.bnghgs.cn/upload_01/upload/a.jpg.webp',
      );
    });

    test('静态资源、外链域名、带 query 或 http 地址保持原样', () {
      final config = HgRuntimeConfig();
      expect(
        config.resolveCover('https://pic.hfdqcn.cn/static/a.jpeg'),
        'https://pic.hfdqcn.cn/static/a.jpeg',
      );
      expect(
        config.resolveCover('https://example.com/a.jpg'),
        'https://example.com/a.jpg',
      );
      expect(
        config.resolveCover('https://pic.hfdqcn.cn/upload_01/a.jpg?auth=1'),
        'https://pic.hfdqcn.cn/upload_01/a.jpg?auth=1',
      );
      expect(
        config.resolveCover('http://pic.hfdqcn.cn/upload_01/a.jpg'),
        'http://pic.hfdqcn.cn/upload_01/a.jpg',
      );
    });

    test('HTML 转义 &amp; 先还原再判断', () {
      final config = HgRuntimeConfig();
      expect(
        config.resolveCover(
          'https://pic.hfdqcn.cn/upload_01/a.jpg?x=1&amp;y=2',
        ),
        'https://pic.hfdqcn.cn/upload_01/a.jpg?x=1&y=2',
      );
    });

    test('applying site config base/hosts overrides delivery target', () {
      final config = HgRuntimeConfig();
      config.applyWebpDelivery(
        base: 'https://img.example.com/',
        hosts: ['cdn.example.com'],
      );
      expect(
        config.resolveCover('/upload_01/a.jpeg'),
        'https://img.example.com/upload_01/a.jpeg.webp',
      );
      expect(
        config.resolveCover('https://cdn.example.com/upload_01/a.jpeg'),
        'https://img.example.com/upload_01/a.jpeg.webp',
      );
      // 配置同时保留内置历史域名
      expect(
        config.resolveCover('https://pic.hfdqcn.cn/upload_01/a.jpeg'),
        'https://img.example.com/upload_01/a.jpeg.webp',
      );
    });

    test('invalid webp base ignored and enabled=false disables rewrite', () {
      final config = HgRuntimeConfig();
      config.applyWebpDelivery(base: 'http://insecure.example.com');
      expect(
        config.resolveCover('/upload_01/a.jpeg'),
        'https://new2.bnghgs.cn/upload_01/a.jpeg.webp',
      );
      config.applyWebpDelivery(
        base: 'https://img.example.com',
        enabled: false,
      );
      expect(
        config.resolveCover('/upload_01/a.jpeg'),
        'https://new2.bnghgs.cn/upload_01/a.jpeg',
      );
    });
  });
}
