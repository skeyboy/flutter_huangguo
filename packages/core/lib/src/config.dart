/// 站点与线路常量（来自三项目实测文档）
/// 所有域名可被 /api/site/config 动态覆盖，硬编码值仅作兜底默认值。
class HgApiConfig {
  /// 默认源站：首选实测可达的 CloudFront 镜像（huangguoai.com 在部分网络不可达，
  /// 仅在探测与中转均失败时兜底）。
  static const defaultBase = 'https://d2prlw64zv3q3a.cloudfront.net';

  /// 测速兜底线路（与 Huangguo-Short-Drama-App/common/http/config.uts 保持一致）
  static const List<String> endpoints = [
    'https://d2prlw64zv3q3a.cloudfront.net',
    'https://d2f1636icqru0f.cloudfront.net',
    'https://huangguoai.com',
  ];

  /// 直连 CloudFront 镜像（兼容旧命名）
  static const List<String> directOrigins = endpoints;

  /// 线路名单中转（优先拉取官方线路后测速选最快）
  static const List<String> routeRelays = [
    'https://relay.2000gallery.art/routes',
    'https://hg-gohome-relay.zhibei66.workers.dev/routes',
  ];

  /// 线路探测路径
  static const probePath = '/api/site/config';

  /// 单线路探测超时（毫秒）
  static const probeTimeoutMs = 4500;

  /// 中转名单拉取超时（毫秒）
  static const relayTimeoutMs = 2800;

  /// 探测结果缓存 TTL（30 分钟）
  static const probeCacheTtlMs = 30 * 60 * 1000;

  /// 中转线路缓存 TTL（6 小时）
  static const remoteEndpointsTtlMs = 6 * 60 * 60 * 1000;

  /// 封面 CDN 兜底
  static const picCdn = 'https://pic.hfdqcn.cn';

  /// CDN 图片 / 接口请求头（文档约定）
  static const referer = 'https://huangguoai.com/';

  /// 自建 Worker base（占位，部署后替换；勿用演示端点）
  static const workerBase = 'https://your-worker.example.workers.dev';

  /// 每批大小
  static const pageSize = 20;

  /// 倍速档位
  static const playbackSpeeds = [0.75, 1.0, 1.25, 1.5, 2.0];
}

/// 可运行时覆盖的配置（由线路探测 / /api/site/config 写入，注入到各服务）
class HgRuntimeConfig {
  HgRuntimeConfig({
    String? baseUrl,
    String? coverCdn,
    this.workerUrl = HgApiConfig.workerBase,
  })  : baseUrl = baseUrl ?? HgApiConfig.defaultBase,
        coverCdn = coverCdn ?? HgApiConfig.picCdn;

  String baseUrl;
  String coverCdn;
  String workerUrl;

  /// 相对封面路径补 CDN 前缀
  String resolveCover(String raw) {
    var s = raw.trim();
    while (s.contains('&amp;')) {
      s = s.replaceAll('&amp;', '&');
    }
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('/')) return coverCdn + s;
    return '$coverCdn/$s';
  }
}
