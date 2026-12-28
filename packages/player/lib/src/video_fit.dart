/// 视频填充方式判定：把「视频真实展示比例」与「容器比例 / 横竖屏」放在一起决策。
///
/// 背景：播放页曾经按屏幕方向直接决定 fit（横屏 `contain` / 竖屏 `cover`），
/// 但屏幕方向只代表容器形状，不能代表视频本身的比例：竖屏手机上 9:16 的竖屏
/// 短剧在更长的全面屏（如 9:19.5）上会被 `cover` 左右裁切，横屏视频在竖屏容器
/// 里更是被大幅裁切。必须以 `videoParams` 给出的真实尺寸（含旋转元数据）为准，
/// 结合容器比例共同判断，并优先完整显示真实画面。
library;

import 'package:flutter/painting.dart' show BoxFit, Size;

/// 判定「视频比例与容器比例一致」的相对容差（相对容器宽高比，2%）。
///
/// 容差内 `cover` 带来的裁切不超过画面单边约 2%，肉眼不可见；超出容差一律
/// `contain`，优先完整显示真实画面（允许留黑边）。
const double kVideoFitAspectTolerance = 0.02;

/// 归一化旋转角度到 `[0, 360)`（mpv `video-params/rotate`，顺时针角度）。
int normalizeRotationDegrees(int? rotationDegrees) {
  final value = rotationDegrees ?? 0;
  return ((value % 360) + 360) % 360;
}

/// 旋转元数据是否让画面宽高互换（90° / 270°）。
bool isQuarterTurnRotation(int? rotationDegrees) {
  final normalized = normalizeRotationDegrees(rotationDegrees);
  return normalized == 90 || normalized == 270;
}

/// 由解码参数计算视频的「真实展示尺寸」：已应用像素宽高比校正与旋转元数据。
///
/// - 宽高优先成对取 `displayWidth/displayHeight`（mpv 的 `dw/dh`，已按像素
///   宽高比校正），两者任一缺失/非法时整体退回原始 `width/height`（`w/h`），
///   不混用，避免拼出错误比例。
/// - `rotationDegrees`（mpv `rotate`）为 90°/270° 的奇数倍时交换宽高，与
///   media_kit_video 原生侧把 surface `rect` 宽高交换的行为一致（iOS
///   `VideoOutput.videoSize` 与 Android/iOS `VideoController` 均按 rotate 交换
///   `dw/dh`）；否则 `rect` 与参数比例长期不匹配，首帧确认会退化到 1200ms
///   宽限兜底，并以未旋转的错误比例显示画面。
/// - 宽高任一缺失或非正时返回 null，由调用方按「尺寸未知」兜底。
Size? resolveVideoDisplaySize({
  int? width,
  int? height,
  int? displayWidth,
  int? displayHeight,
  int? rotationDegrees,
}) {
  final hasDisplay =
      displayWidth != null &&
      displayHeight != null &&
      displayWidth > 0 &&
      displayHeight > 0;
  var w = hasDisplay ? displayWidth : width;
  var h = hasDisplay ? displayHeight : height;
  if (w == null || h == null || w <= 0 || h <= 0) return null;
  if (isQuarterTurnRotation(rotationDegrees)) {
    final swap = w;
    w = h;
    h = swap;
  }
  return Size(w.toDouble(), h.toDouble());
}

/// 结合视频真实展示尺寸、容器尺寸与横竖屏布局，决定视频的 [BoxFit]。
///
/// 策略（以不裁切真实画面为优先）：
/// 1. 视频尺寸未知/非法，或容器尺寸非法 → [BoxFit.contain] 兜底；不再按屏幕
///    方向猜测 `cover`。
/// 2. 视频比例与容器比例相对差异超过 [tolerance] → [BoxFit.contain]：留黑边
///    完整显示，竖屏/横屏容器与横视频/竖视频的任意组合都不裁切。
/// 3. 比例一致（容差内）→ 竖屏布局用 [BoxFit.contain]（与 `cover` 视觉等价，
///    且不会因取整误差裁掉边缘像素）；仅当 [isLandscape] 为真且视频、容器同为
///    横屏（横屏沉浸全屏播放）时用 [BoxFit.cover] 铺满，容差内的裁切不可见。
BoxFit resolveVideoFit({
  required Size? videoSize,
  required Size containerSize,
  required bool isLandscape,
  double tolerance = kVideoFitAspectTolerance,
}) {
  final videoValid =
      videoSize != null &&
      videoSize.width.isFinite &&
      videoSize.height.isFinite &&
      videoSize.width > 0 &&
      videoSize.height > 0;
  if (!videoValid) return BoxFit.contain;
  final containerValid =
      containerSize.width.isFinite &&
      containerSize.height.isFinite &&
      containerSize.width > 0 &&
      containerSize.height > 0;
  if (!containerValid) return BoxFit.contain;

  final videoAspect = videoSize.width / videoSize.height;
  final containerAspect = containerSize.width / containerSize.height;
  final relativeDiff = (videoAspect - containerAspect).abs() / containerAspect;
  if (relativeDiff > tolerance) return BoxFit.contain;

  final videoIsLandscape = videoSize.width >= videoSize.height;
  final containerIsLandscape = containerSize.width >= containerSize.height;
  if (isLandscape && videoIsLandscape && containerIsLandscape) {
    return BoxFit.cover;
  }
  return BoxFit.contain;
}
