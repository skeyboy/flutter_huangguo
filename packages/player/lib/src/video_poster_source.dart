import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'player_service.dart';
import 'video_poster_cache.dart';

/// 视频自身 poster 来源：HLS 元数据 poster 与 libmpv 关键帧截图。
///
/// 不依赖剧集封面图，也不依赖 Android MediaMetadataRetriever：
/// - libmpv 直接解复用 HLS / AES-128，[VideoPosterFetcher] 复用同一个解码器
///   对暂停在首帧的轻量 Player 做 `screenshot-raw`，因此 HLS 与本地文件均可工作；
/// - Android `MediaMetadataRetriever` 对 HLS URL 基本不可用，故不采用。
class VideoPosterSource {
  /// 从 HLS 播放列表解析视频自带 poster 地址；非 HLS 或没有对应标签时返回 null。
  ///
  /// 支持标准 `#EXT-X-IMAGE-STREAM-INF` 与常见自定义 `#EXT-X-POSTER` /
  /// `#EXT-VOD-POSTER` 标签。解析超时或网络失败一律返回 null。
  static Future<String?> resolvePosterUrl(
    String videoUrl, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    try {
      final uri = Uri.tryParse(videoUrl.trim());
      if (uri == null || !_isHttp(uri)) return null;
      if (!_looksLikePlaylist(uri)) return null;
      final text = await _fetchText(uri, timeout);
      if (text == null || text.isEmpty) return null;

      final lines = const LineSplitter().convert(text);
      // 1. 显式 poster 标签优先。
      for (final line in lines) {
        if (!line.startsWith('#')) continue;
        if (!_isPosterTag(line)) continue;
        final raw = _extractUri(line) ?? _extractPosterAttribute(line);
        final resolved = _resolveCandidate(uri, raw);
        if (resolved != null) return resolved.toString();
      }
      // 2. 标准 HLS 缩略图流：#EXT-X-IMAGE-STREAM-INF:URI="..." 可能是
      //    图片播放列表，继续取其首个媒体 URI。
      for (final line in lines) {
        if (!line.startsWith('#EXT-X-IMAGE-STREAM-INF:')) continue;
        final raw = _extractUri(line);
        final resolved = _resolveCandidate(uri, raw);
        if (resolved == null) continue;
        if (_looksLikePlaylist(resolved)) {
          final imageText = await _fetchText(resolved, timeout);
          if (imageText == null) continue;
          final imageUri = _firstMediaUri(resolved, imageText);
          if (imageUri != null) return imageUri.toString();
        } else {
          return resolved.toString();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// 下载 poster 图片字节；非图片或失败时返回 null。
  static Future<Uint8List?> fetchImage(
    String url, {
    Duration timeout = const Duration(seconds: 3),
  }) async {
    HttpClient? client;
    try {
      final uri = Uri.tryParse(url.trim());
      if (uri == null || !_isHttp(uri)) return null;
      client = HttpClient()..connectionTimeout = timeout;
      final request = await client.getUrl(uri).timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode != 200) return null;
      final bytes = await response.fold<List<int>>(<int>[], (acc, chunk) {
        if (acc.length < 1024 * 1024) acc.addAll(chunk);
        return acc;
      }).timeout(timeout);
      final result = Uint8List.fromList(bytes);
      return VideoPosterCache.isValidImage(result) ? result : null;
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }

  static bool _isHttp(Uri uri) =>
      (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;

  static bool _looksLikePlaylist(Uri uri) {
    final path = uri.path.toLowerCase();
    return path.endsWith('.m3u8') ||
        uri.query.toLowerCase().contains('m3u8') ||
        path.endsWith('.m3u');
  }

  static bool _isPosterTag(String line) {
    final upper = line.toUpperCase();
    return upper.startsWith('#EXT-X-POSTER') ||
        upper.startsWith('#EXT-VOD-POSTER') ||
        upper.startsWith('#EXT-X-SESSION-POSTER') ||
        (upper.startsWith('#EXT-X-MEDIA:') && upper.contains('TYPE=POSTER'));
  }

  static String? _extractUri(String line) {
    final match = RegExp(r'URI\s*=\s*"([^"]+)"', caseSensitive: false)
        .firstMatch(line);
    return match?.group(1);
  }

  static String? _extractPosterAttribute(String line) {
    final match = RegExp(r'POSTER\s*=\s*"([^"]+)"', caseSensitive: false)
        .firstMatch(line);
    return match?.group(1);
  }

  static Uri? _resolveCandidate(Uri base, String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final uri = Uri.tryParse(raw.trim());
    if (uri == null) return null;
    final resolved = base.resolveUri(uri);
    return _isHttp(resolved) ? resolved : null;
  }

  static Uri? _firstMediaUri(Uri base, String playlistText) {
    var sawExtInf = false;
    for (final line in const LineSplitter().convert(playlistText)) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      if (trimmed.startsWith('#EXTINF:')) {
        sawExtInf = true;
        continue;
      }
      if (trimmed.startsWith('#')) continue;
      if (sawExtInf) return _resolveCandidate(base, trimmed);
    }
    return null;
  }

  static Future<String?> _fetchText(Uri uri, Duration timeout) async {
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = timeout;
      final request = await client.getUrl(uri).timeout(timeout);
      final response = await request.close().timeout(timeout);
      if (response.statusCode != 200) return null;
      final bytes = await response.fold<List<int>>(<int>[], (acc, chunk) {
        if (acc.length < 256 * 1024) acc.addAll(chunk);
        return acc;
      }).timeout(timeout);
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }
}

/// 通过 libmpv 解码视频首帧并截取 JPEG 作为 poster。
///
/// Android 实现：创建暂停状态的轻量 [Player] 与无界面的 [VideoController]，
/// 后者会注册一个离屏 Surface 并把 mpv `vo` 设为 `gpu`；等待首帧渲染后调用
/// [Player.screenshot]（底层 `screenshot-raw`），拿到解码后的 RGB 帧并编码为
/// JPEG。使用 `hwdec=no`（软件解码）以保证 `screenshot-raw` 在 Android 上
/// 能稳定读回像素。截图完成后立即 dispose 播放器，避免泄漏。
class VideoPosterFetcher {
  static Future<Uint8List?> fetch(
    String videoUrl, {
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final url = videoUrl.trim();
    if (url.isEmpty) return null;
    Player? player;
    try {
      PlayerService.ensureInitialized();
      final deadline = DateTime.now().add(timeout);
      player = Player(
        configuration: const PlayerConfiguration(
          title: 'HG Poster',
          osc: false,
          muted: true,
        ),
      );
      final controller = VideoController(
        player,
        configuration: const VideoControllerConfiguration(
          enableHardwareAcceleration: false,
          androidAttachSurfaceAfterVideoParameters: true,
        ),
      );
      await player.open(Media(url), play: false).timeout(timeout);

      // 等首帧与可读视频参数；screenshot-raw 在 Android 上明显慢于 200ms，
      // 必须给独立的长超时，否则会被 200ms 等待切片反复提前切断。
      var screenshotAttempts = 0;
      var firstFrame = false;
      while (true) {
        final remaining = deadline.difference(DateTime.now());
        if (remaining <= Duration.zero || screenshotAttempts >= 3) return null;
        final slice = remaining < const Duration(milliseconds: 200)
            ? remaining
            : const Duration(milliseconds: 200);
        if (!firstFrame) {
          try {
            await controller.waitUntilFirstFrameRendered.timeout(slice);
            firstFrame = true;
          } catch (_) {}
        }
        final params = player.state.videoParams;
        if (firstFrame && (params.w ?? 0) > 0 && (params.h ?? 0) > 0) {
          screenshotAttempts++;
          final shotTimeout = remaining < const Duration(seconds: 2)
              ? remaining
              : const Duration(seconds: 2);
          try {
            final bytes = await player
                .screenshot(format: 'image/jpeg')
                .timeout(shotTimeout);
            if (VideoPosterCache.isValidImage(bytes)) return bytes;
          } catch (_) {}
        }
        await Future<void>.delayed(const Duration(milliseconds: 40));
      }
    } catch (_) {
      return null;
    } finally {
      try {
        await player?.dispose();
      } catch (_) {}
    }
  }
}
