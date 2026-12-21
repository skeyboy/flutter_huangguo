import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:hg_core/hg_core.dart';
import 'package:injectable/injectable.dart';

/// 单条线路测速结果
class EndpointLatency {
  const EndpointLatency({
    required this.url,
    required this.ms,
    required this.ok,
  });

  final String url;
  final int ms;
  final bool ok;

  String get host => Uri.parse(url).host;
}

/// 线路发现与测速（对齐 Huangguo-Short-Drama-App/common/http/endpoint-probe.uts）：
/// 1. 向中转（relay.2000gallery.art/routes）拉官方线路名单，结果缓存 6 小时
/// 2. 中转失败则用内置兜底线路（CloudFront 镜像 + 主站）
/// 3. 并发探测 `GET {base}/api/site/config`，首条可用立即切线并放行业务
/// 4. 选中线路与探测时间写入本地，30 分钟内冷启动直接复用，不重复测速
@lazySingleton
class EndpointResolver {
  EndpointResolver(this._config, this._store);

  final HgRuntimeConfig _config;
  final TokenStore _store;

  Future<String>? _inflight;
  bool _ready = false;
  List<EndpointLatency> _latencies = const [];

  List<EndpointLatency> get latencies => _latencies;

  /// 业务请求前调用：有有效缓存或已选线立即返回，否则等首条可用线路。
  Future<String> ensureReady() async {
    if (_ready) return _config.baseUrl;
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastAt = _store.lastProbeAt;
    final cachedBase = _store.getCachedBase();
    if (lastAt > 0 &&
        now - lastAt < HgApiConfig.probeCacheTtlMs &&
        cachedBase != null &&
        cachedBase.isNotEmpty) {
      _config.baseUrl = cachedBase;
      _ready = true;
      return cachedBase;
    }
    return _probe();
  }

  /// 全部通道失败后强制重新测速（忽略缓存），返回新的 baseUrl。
  Future<String> forceReprobe() async {
    _ready = false;
    await _store.saveProbeAt(0);
    return _probe();
  }

  /// 手动切到指定线路
  Future<void> switchTo(String base) async {
    final normalized = _normalizeBase(base);
    if (normalized.isEmpty) return;
    _config.baseUrl = normalized;
    await _store.setBase(normalized);
    await _store.saveProbeAt(DateTime.now().millisecondsSinceEpoch);
    _ready = true;
  }

  Future<String> _probe() {
    final pending = _inflight;
    if (pending != null) return pending;
    final future = _doProbe();
    _inflight = future;
    return future.whenComplete(() {
      if (identical(_inflight, future)) _inflight = null;
    });
  }

  Future<String> _doProbe() async {
    final candidates = <String>[];
    void add(String base) {
      final b = _normalizeBase(base);
      if (b.isEmpty) return;
      final host = Uri.tryParse(b)?.host ?? '';
      if (host.isEmpty) return;
      if (candidates.any((e) => Uri.tryParse(e)?.host == host)) return;
      candidates.add(b);
    }

    final remote = await _fetchRemoteEndpoints();
    for (final b in remote) {
      add(b);
    }
    for (final b in HgApiConfig.endpoints) {
      add(b);
    }
    if (candidates.isEmpty) return _config.baseUrl;
    print('[HG EP] probing ${candidates.length} endpoints: '
        '${candidates.map((e) => Uri.parse(e).host).join(', ')}');

    final completer = Completer<String>();
    final results = <EndpointLatency>[];
    var remaining = candidates.length;
    var selected = false;

    for (final base in candidates) {
      _probeOne(base).then((r) {
        results.add(r);
        remaining--;
        if (r.ok) {
          print('[HG EP] ok ${r.host} ${r.ms}ms');
          if (!selected) {
            selected = true;
            _config.baseUrl = r.url;
            _store.setBase(r.url);
            _store.saveProbeAt(DateTime.now().millisecondsSinceEpoch);
            if (!completer.isCompleted) completer.complete(r.url);
          }
        } else {
          print('[HG EP] fail ${r.host}');
        }
        if (remaining <= 0) {
          _latencies = _sorted(results);
          if (!completer.isCompleted) {
            // 全军覆没：记录探测时间避免反复卡 4.5s，沿用当前 base 让上层走后续通道
            _store.saveProbeAt(DateTime.now().millisecondsSinceEpoch);
            completer.complete(_config.baseUrl);
          }
        }
      });
    }
    return completer.future;
  }

  List<EndpointLatency> _sorted(List<EndpointLatency> list) {
    final out = [...list];
    out.sort((a, b) {
      if (a.ok != b.ok) return a.ok ? -1 : 1;
      if (!a.ok) return 0;
      return a.ms.compareTo(b.ms);
    });
    return out;
  }

  Future<EndpointLatency> _probeOne(String base) async {
    final sw = Stopwatch()..start();
    final timeout = const Duration(milliseconds: HgApiConfig.probeTimeoutMs);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req =
          await client.getUrl(Uri.parse('$base${HgApiConfig.probePath}')).timeout(timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.headers.set('Referer', HgApiConfig.referer);
      final resp = await req.close().timeout(timeout);
      final text = await resp.transform(utf8.decoder).join().timeout(timeout);
      final ok =
          resp.statusCode >= 200 && resp.statusCode < 300 && _isApiConfigBody(text);
      return EndpointLatency(
        url: base,
        ms: ok ? sw.elapsedMilliseconds : 0,
        ok: ok,
      );
    } catch (_) {
      return EndpointLatency(url: base, ms: 0, ok: false);
    } finally {
      client.close(force: true);
    }
  }

  /// 发布页/静态站也会对任意路径回 200 HTML，必须确认是 API JSON
  bool _isApiConfigBody(String text) {
    final s = text.trim();
    if (s.isEmpty || !s.startsWith('{')) return false;
    try {
      final obj = jsonDecode(s);
      if (obj is! Map) return false;
      return obj['data'] != null || obj['status'] != null;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> _fetchRemoteEndpoints() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cached = _store.cachedEndpoints;
    final cachedAt = _store.cachedEndpointsAt;
    if (cached.isNotEmpty &&
        cachedAt > 0 &&
        now - cachedAt < HgApiConfig.remoteEndpointsTtlMs) {
      return cached;
    }
    for (final relay in HgApiConfig.routeRelays) {
      final list = await _fetchRelay(relay);
      if (list.isNotEmpty) {
        await _store.saveEndpoints(list, now);
        return list;
      }
    }
    return cached;
  }

  Future<List<String>> _fetchRelay(String url) async {
    final timeout = const Duration(milliseconds: HgApiConfig.relayTimeoutMs);
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final req = await client.getUrl(Uri.parse(url)).timeout(timeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.headers.set('Referer', HgApiConfig.referer);
      // 中转 /routes 用浏览器 UA，避免被网关按非浏览器 UA 拦截
      req.headers.set(
        HttpHeaders.userAgentHeader,
        'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      );
      final resp = await req.close().timeout(timeout);
      if (resp.statusCode < 200 || resp.statusCode >= 300) return const [];
      final text = await resp.transform(utf8.decoder).join().timeout(timeout);
      final decoded = jsonDecode(text);
      if (decoded is! Map) return const [];
      // 精简格式：{"endpoints":["https://...", ...]}
      final eps = decoded['endpoints'];
      if (eps is List) {
        final out = <String>[];
        for (final v in eps) {
          if (v is String) _pushUnique(out, _domainToBase(v));
        }
        if (out.isNotEmpty) return out;
      }
      // 官方 go-home 格式：{"data":{"routes":[{domain|url,label,note}],"permanent":[...]}}
      final data = decoded['data'];
      if (data is Map) {
        final out = <String>[];
        for (final key in const ['routes', 'permanent']) {
          final arr = data[key];
          if (arr is! List) continue;
          for (final it in arr) {
            if (it is! Map) continue;
            final raw = (it['domain'] as String?)?.isNotEmpty == true
                ? it['domain'] as String
                : (it['url'] as String? ?? '');
            final base = _domainToBase(raw);
            if (base.isEmpty) continue;
            final host = Uri.tryParse(base)?.host ?? '';
            final label = '${it['label'] ?? ''}${it['note'] ?? ''}';
            if (label.contains('发布页') || label.contains('中转页')) continue;
            if (host.contains('.pages.dev')) continue;
            if (host == 'huangguoai.ai' || host == 'www.huangguoai.ai') continue;
            if (host.startsWith('hgai') && host.contains('.com')) continue;
            _pushUnique(out, base);
          }
        }
        return out;
      }
      return const [];
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  void _pushUnique(List<String> out, String base) {
    if (base.isEmpty) return;
    final host = Uri.tryParse(base)?.host ?? '';
    if (out.any((e) => Uri.tryParse(e)?.host == host)) return;
    out.add(base);
  }

  String _domainToBase(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) {
      return _normalizeBase(s);
    }
    final slash = s.indexOf('/');
    if (slash >= 0) s = s.substring(0, slash);
    if (s.isEmpty) return '';
    return 'https://$s';
  }

  String _normalizeBase(String raw) {
    var s = raw.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }
}
