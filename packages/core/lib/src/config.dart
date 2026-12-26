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

  /// 封面 CDN 兜底：
  /// 旧域名 `pic.hfdqcn.cn` 已无法解析（设备侧 Failed host lookup），
  /// 封面统一走站点配置同源的 webp 投递域名，由 [HgRuntimeConfig] 改写路径。
  static const picCdn = 'https://new2.bnghgs.cn';

  /// 封面 webp 投递兜底域名（可被 /api/site/config 的 webp.base 覆盖）
  static const webpCdn = 'https://new2.bnghgs.cn';

  /// 可改写为 webp 投递的封面源域名兜底（含历史域名与站点配置下发域名）
  static const List<String> coverSourceHosts = [
    'pic.hfdqcn.cn',
    'new.hfdqcn.cn',
    'pic.aluxvl.cn',
    'pic.bnghgs.cn',
    'new2.bnghgs.cn',
    'new.bnghgs.cn',
    'image.bnghgs.cn',
    'huangguoai.com',
  ];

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

  /// 封面 webp 投递域名：源图路径加 `.webp` 后缀挂在该域名下，
  /// 返回的是现有密钥（CoverImageCrypto）可解的 AES-128-CBC 密文。
  String webpBase = HgApiConfig.webpCdn;

  /// 允许改写为 webp 投递的源域名（小写）。
  Set<String> webpHosts = HgApiConfig.coverSourceHosts.toSet();

  /// 站点配置 `webp.enabled`；关闭时不做 webp 改写，保留原始封面地址。
  bool webpEnabled = true;

  static final RegExp _rasterCoverPath = RegExp(
    r'\.(jpe?g|png|bmp)$',
    caseSensitive: false,
  );

  /// 应用站点配置下发的 webp 投递参数（/api/site/config 的 `webp` 节点）。
  ///
  /// [base] 必须是合法 https 源（无 userinfo/query/fragment），否则忽略。
  void applyWebpDelivery({
    required String base,
    Iterable<String> hosts = const [],
    bool enabled = true,
  }) {
    webpEnabled = enabled;
    if (!enabled) return;
    final normalized = _normalizeOrigin(base);
    if (normalized == null) return;
    webpBase = normalized;
    coverCdn = normalized;
    webpHosts = {
      ...HgApiConfig.coverSourceHosts,
      for (final h in hosts)
        if (h.trim().isNotEmpty) h.trim().toLowerCase(),
    };
  }

  static String? _normalizeOrigin(String raw) {
    final s = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (s.isEmpty) return null;
    final uri = Uri.tryParse(s);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    return s;
  }

  /// 解析封面地址：相对路径补 CDN 前缀，并把栅格封面改写为 webp 投递地址。
  ///
  /// 改写规则（与参考端 webpDeliveryUrl 对齐）：
  /// - 仅处理 https、无 query/fragment、路径以 jpg/jpeg/png/bmp 结尾且不在 `/static/` 下；
  /// - 相对路径一律改写；绝对地址仅当域名属于 [webpHosts] 时改写，外链保持原样；
  /// - 目标为 `{webpBase}{path}.webp`，其内容是现有密钥可解的密文图片。
  String resolveCover(String raw) {
    var s = raw.trim();
    while (s.contains('&amp;')) {
      s = s.replaceAll('&amp;', '&');
    }
    if (s.isEmpty) return '';
    final isAbsolute = s.startsWith('http://') || s.startsWith('https://');
    final candidate = isAbsolute
        ? s
        : (s.startsWith('/') ? '$coverCdn$s' : '$coverCdn/$s');
    final uri = Uri.tryParse(candidate);
    if (uri == null) return candidate;
    final rewritten = _preferWebpDelivery(uri, isAbsolute: isAbsolute);
    return rewritten ?? candidate;
  }

  String? _preferWebpDelivery(Uri source, {required bool isAbsolute}) {
    if (!webpEnabled) return null;
    if (source.scheme != 'https' || source.host.isEmpty) return null;
    if (source.userInfo.isNotEmpty || source.hasQuery || source.hasFragment) {
      return null;
    }
    final host = source.host.toLowerCase();
    if (isAbsolute && !webpHosts.contains(host)) return null;
    final path = source.path;
    if (path.isEmpty || path.startsWith('/static/')) return null;
    if (!_rasterCoverPath.hasMatch(path)) return null;
    return '$webpBase$path.webp';
  }
}
