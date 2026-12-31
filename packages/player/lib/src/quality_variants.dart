/// 「自动」清晰度档位标识：播放原始 master 清单，由 libmpv 自适应选流。
const String kAutoQualityKey = 'auto';

/// 从 HLS master 清单真实解析出的清晰度档位。
///
/// 仅当远端清单确实包含 `#EXT-X-STREAM-INF` 时才存在多个档位；
/// 单流清单不会伪造清晰度。
class QualityVariant {
  const QualityVariant({
    required this.key,
    required this.url,
    required this.label,
    this.height,
    this.bandwidth,
    this.codecs,
  });

  /// 稳定标识，用于菜单选中态。
  final String key;

  /// 变体清单的绝对地址（原始地址，未经过本地代理映射）。
  final String url;

  /// 展示文案，如 `720P` 或 `2.4 Mbps`。
  final String label;

  /// 视频高度（来自 `RESOLUTION=WxH`），可能为 null。
  final int? height;

  /// 带宽（来自 `BANDWIDTH=`），可能为 null。
  final int? bandwidth;

  /// 编码信息（来自 `CODECS=`），可能为 null。
  final String? codecs;

  @override
  String toString() => 'QualityVariant($label, ${bandwidth ?? 0}, $url)';
}

final RegExp _bandwidthAttr = RegExp(r'BANDWIDTH=(\d+)');
final RegExp _resolutionAttr = RegExp(r'RESOLUTION=(\d+)x(\d+)');
final RegExp _codecsAttr = RegExp(r'CODECS="([^"]*)"');

/// 解析 HLS master 清单中的真实变体，按分辨率/带宽从高到低排序。
///
/// - 同分辨率只保留带宽最高的一条，避免菜单出现重复档位；
/// - 无 `RESOLUTION` 时按带宽降序去重；
/// - 单流清单（无 `#EXT-X-STREAM-INF`）返回空列表。
List<QualityVariant> parseQualityVariants(
  String playlistText,
  Uri baseUri,
) {
  if (!playlistText.contains('#EXT-X-STREAM-INF')) {
    return const <QualityVariant>[];
  }
  final raw = <QualityVariant>[];
  var bandwidth = 0;
  int? height;
  String? codecs;
  var expectUri = false;

  for (final line in playlistText.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.startsWith('#EXT-X-STREAM-INF')) {
      bandwidth =
          int.tryParse(_bandwidthAttr.firstMatch(trimmed)?.group(1) ?? '') ?? 0;
      final res = _resolutionAttr.firstMatch(trimmed);
      height = res == null ? null : int.tryParse(res.group(2) ?? '');
      codecs = _codecsAttr.firstMatch(trimmed)?.group(1);
      expectUri = true;
      continue;
    }
    if (!expectUri) continue;
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    expectUri = false;
    final abs = _resolveAbsoluteHttp(baseUri, trimmed);
    if (abs == null) continue;
    final label = height != null
        ? '${height}P'
        : bandwidth > 0
            ? '${(bandwidth / 1000000).toStringAsFixed(1)} Mbps'
            : '档位 ${raw.length + 1}';
    raw.add(
      QualityVariant(
        key: height != null ? '${height}p' : 'bw$bandwidth',
        url: abs,
        label: label,
        height: height,
        bandwidth: bandwidth > 0 ? bandwidth : null,
        codecs: codecs,
      ),
    );
    bandwidth = 0;
    height = null;
    codecs = null;
  }

  raw.sort((a, b) {
    final byHeight = (b.height ?? 0).compareTo(a.height ?? 0);
    if (byHeight != 0) return byHeight;
    return (b.bandwidth ?? 0).compareTo(a.bandwidth ?? 0);
  });

  final seenHeights = <int>{};
  final seenBandwidths = <int>{};
  final seenUrls = <String>{};
  final result = <QualityVariant>[];
  for (final item in raw) {
    if (!seenUrls.add(item.url)) continue;
    if (item.height != null) {
      if (!seenHeights.add(item.height!)) continue;
    } else if (item.bandwidth != null) {
      if (!seenBandwidths.add(item.bandwidth!)) continue;
    }
    result.add(item);
  }
  return List<QualityVariant>.unmodifiable(result);
}

String? _resolveAbsoluteHttp(Uri base, String raw) {
  final parsed = Uri.tryParse(raw.trim());
  if (parsed == null) return null;
  final abs = parsed.hasScheme ? parsed : base.resolveUri(parsed);
  if ((abs.scheme != 'http' && abs.scheme != 'https') || abs.host.isEmpty) {
    return null;
  }
  return abs.toString();
}

/// 根据所选档位计算实际交给播放器的地址。
///
/// [kAutoQualityKey] 或档位不存在时回退到 [masterUrl]，交给 libmpv 自适应。
String resolveQualityPlayUrl({
  required String masterUrl,
  required List<QualityVariant> variants,
  required String selectedKey,
  required String Function(String url) toPlayableUrl,
}) {
  if (selectedKey != kAutoQualityKey) {
    for (final item in variants) {
      if (item.key == selectedKey) return toPlayableUrl(item.url);
    }
  }
  return toPlayableUrl(masterUrl);
}
