/// 双实例槽位池 P0 平台验证的纯数据统计工具。
///
/// 不依赖 Flutter / media_kit，便于在单测中验证分位数与汇总口径。
library;

/// 单次切换试验的采集记录。
class BenchSample {
  const BenchSample({
    required this.scenario,
    required this.trial,
    required this.episode,
    required this.readyMs,
    this.openDoneMs,
    this.paramsMs,
    this.rectMs,
    this.positionMs,
    this.bufferingDoneMs,
    this.playingMs,
    this.preloadMs,
    this.timedOut = false,
    this.fallbackUsed = false,
    this.errorCount = 0,
    this.detector = '',
  });

  /// `single`（单实例 open）或 `dual`（双实例切槽位）。
  final String scenario;
  final int trial;
  final int episode;

  /// 触发切换 -> 判定新画面就绪的耗时（毫秒）。
  final double readyMs;
  final double? openDoneMs;
  final double? paramsMs;
  final double? rectMs;
  final double? positionMs;
  final double? bufferingDoneMs;
  final double? playingMs;

  /// 仅为 dual 场景：后台预热备槽位（open -> 首帧就绪）耗时。
  final double? preloadMs;
  final bool timedOut;
  final bool fallbackUsed;
  final int errorCount;
  final String detector;

  Map<String, Object?> toJson() => {
        'scenario': scenario,
        'trial': trial,
        'episode': episode,
        'readyMs': _round(readyMs),
        if (openDoneMs != null) 'openDoneMs': _round(openDoneMs!),
        if (paramsMs != null) 'paramsMs': _round(paramsMs!),
        if (rectMs != null) 'rectMs': _round(rectMs!),
        if (positionMs != null) 'positionMs': _round(positionMs!),
        if (bufferingDoneMs != null) 'bufferingDoneMs': _round(bufferingDoneMs!),
        if (playingMs != null) 'playingMs': _round(playingMs!),
        if (preloadMs != null) 'preloadMs': _round(preloadMs!),
        'timedOut': timedOut,
        'fallbackUsed': fallbackUsed,
        'errorCount': errorCount,
        'detector': detector,
      };

  static double _round(double v) => (v * 10).roundToDouble() / 10;
}

/// 毫秒样本的汇总（均值 / 中位 / P90 / 极值）。
class BenchSummary {
  const BenchSummary({
    required this.count,
    required this.min,
    required this.mean,
    required this.p50,
    required this.p90,
    required this.max,
  });

  final int count;
  final double min;
  final double mean;
  final double p50;
  final double p90;
  final double max;

  factory BenchSummary.fromMs(Iterable<double> values) {
    final sorted = values.where((v) => v.isFinite).toList()..sort();
    if (sorted.isEmpty) {
      return const BenchSummary(
        count: 0,
        min: 0,
        mean: 0,
        p50: 0,
        p90: 0,
        max: 0,
      );
    }
    final sum = sorted.fold<double>(0, (a, b) => a + b);
    return BenchSummary(
      count: sorted.length,
      min: sorted.first,
      mean: sum / sorted.length,
      p50: _percentile(sorted, 0.5),
      p90: _percentile(sorted, 0.9),
      max: sorted.last,
    );
  }

  /// 线性插值分位数（与 numpy 默认口径一致）。
  static double _percentile(List<double> sorted, double p) {
    if (sorted.length == 1) return sorted.first;
    final pos = (sorted.length - 1) * p;
    final lo = pos.floor();
    final hi = pos.ceil();
    if (lo == hi) return sorted[lo];
    final frac = pos - lo;
    return sorted[lo] * (1 - frac) + sorted[hi] * frac;
  }

  Map<String, Object?> toJson() => {
        'n': count,
        'minMs': BenchSample._round(min),
        'meanMs': BenchSample._round(mean),
        'p50Ms': BenchSample._round(p50),
        'p90Ms': BenchSample._round(p90),
        'maxMs': BenchSample._round(max),
      };
}
