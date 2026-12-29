import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// 轻量播放指标采集：内存聚合 + 周期性结构化日志，不引入重型埋点 SDK。
///
/// 指标用于校准地址 TTL、预取窗口、退避与熔断阈值：
/// - 起播耗时（play → 首帧），按冷起/地址缓存命中分桶；
/// - 切集耗时（触发 → 首帧），按 sameSeries/crossSeries 分桶；
/// - 地址预解析命中率；
/// - 缓冲占比；
/// - 恢复动作分布。
class PlaybackMetricsCollector {
  PlaybackMetricsCollector({this.logInterval = const Duration(seconds: 60)});

  static final PlaybackMetricsCollector instance = PlaybackMetricsCollector();

  final Duration logInterval;
  final List<_Sample> _startup = [];
  final List<_Sample> _switch = [];
  final Map<String, int> _recovery = {};
  int _urlHits = 0;
  int _urlMisses = 0;
  int _autoRetryAttempts = 0;
  int _autoRetryRecovered = 0;
  int _prefetchAttempted = 0;
  int _prefetchCacheHits = 0;
  int _prefetchBytes = 0;
  int _bufferingMs = 0;
  int _playbackMs = 0;
  Timer? _logTimer;

  void recordStartup(Duration elapsed, String bucket) {
    _startup.add(_Sample(elapsed, bucket));
    _trim(_startup);
  }

  void recordSwitch(Duration elapsed, String kind) {
    _switch.add(_Sample(elapsed, kind));
    _trim(_switch);
  }

  void recordUrlCache(bool hit) {
    if (hit) {
      _urlHits++;
    } else {
      _urlMisses++;
    }
  }

  void recordBuffering(Duration buffered, Duration total) {
    if (buffered > Duration.zero) _bufferingMs += buffered.inMilliseconds;
    if (total > Duration.zero) _playbackMs += total.inMilliseconds;
  }

  /// 自动同源重试调度次数（含后续恢复与否）。
  void recordAutoRetry() => _autoRetryAttempts++;

  /// 自动重试后成功恢复（首帧到达）次数。
  void recordAutoRetryRecovered() => _autoRetryRecovered++;

  /// 数据层（HLS 预取代理）预取统计：用于观测媒体预热命中率与流量消耗。
  void recordMediaPrefetch({
    required int attempted,
    required int cacheHits,
    required int bytesFetched,
  }) {
    if (attempted > 0) _prefetchAttempted += attempted;
    if (cacheHits > 0) _prefetchCacheHits += cacheHits;
    if (bytesFetched > 0) _prefetchBytes += bytesFetched;
  }

  void recordRecovery(String action, String category) {
    final key = '$action@$category';
    _recovery[key] = (_recovery[key] ?? 0) + 1;
  }

  void startPeriodicLogging() {
    if (_logTimer != null || logInterval <= Duration.zero) return;
    _logTimer = Timer.periodic(logInterval, (_) => debugPrint(summaryLine()));
  }

  void stopPeriodicLogging() {
    _logTimer?.cancel();
    _logTimer = null;
  }

  void reset() {
    _startup.clear();
    _switch.clear();
    _recovery.clear();
    _urlHits = 0;
    _urlMisses = 0;
    _autoRetryAttempts = 0;
    _autoRetryRecovered = 0;
    _prefetchAttempted = 0;
    _prefetchCacheHits = 0;
    _prefetchBytes = 0;
    _bufferingMs = 0;
    _playbackMs = 0;
    stopPeriodicLogging();
  }

  /// 返回可供日志/开发面板消费的聚合快照。
  Map<String, dynamic> snapshot() {
    final urlTotal = _urlHits + _urlMisses;
    return {
      'startup': _bucketStats(_startup),
      'switch': _bucketStats(_switch),
      'urlCacheHitRate':
          urlTotal == 0 ? 0.0 : double.parse((_urlHits / urlTotal).toStringAsFixed(3)),
      'urlCacheHits': _urlHits,
      'urlCacheMisses': _urlMisses,
      'autoRetry': {
        'attempts': _autoRetryAttempts,
        'recovered': _autoRetryRecovered,
        'recoveryRate': _autoRetryAttempts == 0
            ? 0.0
            : double.parse(
                (_autoRetryRecovered / _autoRetryAttempts).toStringAsFixed(3),
              ),
      },
      'mediaPrefetch': {
        'segments': _prefetchAttempted,
        'cacheHits': _prefetchCacheHits,
        'cacheHitRate': _prefetchAttempted == 0
            ? 0.0
            : double.parse(
                (_prefetchCacheHits / _prefetchAttempted).toStringAsFixed(3),
              ),
        'bytesFetched': _prefetchBytes,
      },
      'bufferingRatio': _playbackMs == 0
          ? 0.0
          : double.parse((_bufferingMs / _playbackMs).toStringAsFixed(3)),
      'recovery': Map<String, int>.from(_recovery),
    };
  }

  String summaryLine() => '[HG PlaybackMetrics] ${snapshot()}';

  static void _trim(List<_Sample> list) {
    const max = 200;
    if (list.length > max) list.removeRange(0, list.length - max);
  }

  static Map<String, dynamic> _bucketStats(List<_Sample> samples) {
    if (samples.isEmpty) return const {};
    final byBucket = <String, List<int>>{};
    for (final s in samples) {
      byBucket.putIfAbsent(s.bucket, () => []).add(s.elapsed.inMilliseconds);
    }
    return byBucket.map((key, values) {
      values.sort();
      final p50 = values[math.min(values.length - 1, (values.length * 0.5).floor())];
      final p90 = values[math.min(values.length - 1, (values.length * 0.9).floor())];
      return MapEntry(key, {
        'n': values.length,
        'p50Ms': p50,
        'p90Ms': p90,
      });
    });
  }
}

class _Sample {
  const _Sample(this.elapsed, this.bucket);

  final Duration elapsed;
  final String bucket;
}
