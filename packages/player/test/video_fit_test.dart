import 'package:flutter/painting.dart' show BoxFit, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:hg_player/hg_player.dart';

void main() {
  group('resolveVideoDisplaySize 真实展示尺寸', () {
    test('优先使用 dw/dh（已含像素宽高比校正）', () {
      expect(
        resolveVideoDisplaySize(
          width: 720,
          height: 576,
          displayWidth: 1440,
          displayHeight: 1080,
        ),
        const Size(1440, 1080),
      );
    });

    test('dw/dh 缺失时退回 w/h', () {
      expect(
        resolveVideoDisplaySize(width: 1080, height: 1920),
        const Size(1080, 1920),
      );
    });

    test('dw/dh 只有一项可用时整对退回 w/h，不混用', () {
      expect(
        resolveVideoDisplaySize(
          width: 720,
          height: 576,
          displayWidth: 1440,
          displayHeight: 0,
        ),
        const Size(720, 576),
      );
      expect(
        resolveVideoDisplaySize(width: 720, height: 576, displayWidth: 1440),
        const Size(720, 576),
      );
    });

    test('rotate 90/270 交换宽高（与原生 rect 一致）', () {
      expect(
        resolveVideoDisplaySize(
          width: 1920,
          height: 1080,
          displayWidth: 1920,
          displayHeight: 1080,
          rotationDegrees: 90,
        ),
        const Size(1080, 1920),
      );
      expect(
        resolveVideoDisplaySize(
          width: 1920,
          height: 1080,
          displayWidth: 1920,
          displayHeight: 1080,
          rotationDegrees: 270,
        ),
        const Size(1080, 1920),
      );
    });

    test('rotate 0/180/360 不交换宽高', () {
      for (final rotate in <int?>[null, 0, 180, 360]) {
        expect(
          resolveVideoDisplaySize(
            width: 1920,
            height: 1080,
            displayWidth: 1920,
            displayHeight: 1080,
            rotationDegrees: rotate,
          ),
          const Size(1920, 1080),
          reason: 'rotate=$rotate 不应交换宽高',
        );
      }
    });

    test('负数/超过 360 的旋转角度先归一化', () {
      // -90 → 270，交换宽高
      expect(
        resolveVideoDisplaySize(
          width: 1920,
          height: 1080,
          rotationDegrees: -90,
        ),
        const Size(1080, 1920),
      );
      // 450 → 90，交换宽高
      expect(
        resolveVideoDisplaySize(
          width: 1920,
          height: 1080,
          rotationDegrees: 450,
        ),
        const Size(1080, 1920),
      );
      // -180 → 180，不交换
      expect(
        resolveVideoDisplaySize(
          width: 1920,
          height: 1080,
          rotationDegrees: -180,
        ),
        const Size(1920, 1080),
      );
      expect(normalizeRotationDegrees(-90), 270);
      expect(normalizeRotationDegrees(720), 0);
      expect(isQuarterTurnRotation(90), isTrue);
      expect(isQuarterTurnRotation(270), isTrue);
      expect(isQuarterTurnRotation(180), isFalse);
      expect(isQuarterTurnRotation(null), isFalse);
    });

    test('尺寸缺失或非正时返回 null（走未知兜底）', () {
      expect(resolveVideoDisplaySize(), isNull);
      expect(resolveVideoDisplaySize(width: 1080), isNull);
      expect(resolveVideoDisplaySize(width: 0, height: 1920), isNull);
      expect(resolveVideoDisplaySize(width: -1080, height: 1920), isNull);
      expect(
        resolveVideoDisplaySize(
          width: 1080,
          height: 1920,
          displayWidth: 0,
          displayHeight: -1,
        ),
        const Size(1080, 1920),
      );
    });
  });

  group('resolveVideoFit 填充方式', () {
    // 常见竖屏手机全面屏容器（9:19.5），宽高比约 0.4615。
    const portraitPhone = Size(1080, 2340);
    // 常见横屏手机容器（19.5:9），宽高比约 2.1667。
    const landscapePhone = Size(2340, 1080);

    test('竖屏视频 9:16 + 竖屏全面屏容器 → contain（不裁切左右画面）', () {
      // 旧实现竖屏固定 cover：1080x1920 视频在 1080x2340 容器上会被放大到
      // 1316x2340，左右各裁掉约 118px —— 用户反馈的竖屏裁切问题。
      expect(
        resolveVideoFit(
          videoSize: const Size(1080, 1920),
          containerSize: portraitPhone,
          isLandscape: false,
        ),
        BoxFit.contain,
      );
    });

    test('竖屏视频 + 同比例竖屏容器 → contain（与 cover 等价且不裁边）', () {
      expect(
        resolveVideoFit(
          videoSize: const Size(1080, 1920),
          containerSize: const Size(1080, 1920),
          isLandscape: false,
        ),
        BoxFit.contain,
      );
    });

    test('横屏视频 16:9 + 竖屏容器 → contain（完整显示，不裁切）', () {
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: portraitPhone,
          isLandscape: false,
        ),
        BoxFit.contain,
      );
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: const Size(1080, 1920),
          isLandscape: false,
        ),
        BoxFit.contain,
      );
    });

    test('横屏视频 + 同比例横屏容器 + 横屏沉浸布局 → cover 铺满', () {
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: const Size(1920, 1080),
          isLandscape: true,
        ),
        BoxFit.cover,
      );
    });

    test('横屏视频 16:9 + 更长横屏手机容器 → contain（比例差超容差，不裁切）', () {
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: landscapePhone,
          isLandscape: true,
        ),
        BoxFit.contain,
      );
    });

    test('横屏沉浸布局开启但视频/容器方向不一致时仍 contain', () {
      // 竖屏视频放在横屏容器：contain
      expect(
        resolveVideoFit(
          videoSize: const Size(1080, 1920),
          containerSize: const Size(1920, 1080),
          isLandscape: true,
        ),
        BoxFit.contain,
      );
      // 旋转过渡期：isLandscape 已翻转但容器仍是竖屏 → contain
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: const Size(1080, 1920),
          isLandscape: true,
        ),
        BoxFit.contain,
      );
    });

    test('容器为横屏但非横屏沉浸布局（isLandscape=false）→ 不 cover', () {
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: const Size(1920, 1080),
          isLandscape: false,
        ),
        BoxFit.contain,
      );
    });

    test('比例在容差内（横屏沉浸）→ cover；超出容差 → contain', () {
      // 容器 2340x1080（2.1667）；视频 2.15 → 相对差约 0.77% < 2% → cover
      expect(
        resolveVideoFit(
          videoSize: const Size(2150, 1000),
          containerSize: landscapePhone,
          isLandscape: true,
        ),
        BoxFit.cover,
      );
      // 视频 2225x1000（2.225）→ 相对差约 2.69% > 2% → contain
      expect(
        resolveVideoFit(
          videoSize: const Size(2225, 1000),
          containerSize: landscapePhone,
          isLandscape: true,
        ),
        BoxFit.contain,
      );
      // 容差可显式放宽
      expect(
        resolveVideoFit(
          videoSize: const Size(2225, 1000),
          containerSize: landscapePhone,
          isLandscape: true,
          tolerance: 0.05,
        ),
        BoxFit.cover,
      );
    });

    test('竖屏容器即使比例一致也不使用 cover（永不主动裁切）', () {
      // 竖屏容器 1080x1920 与视频 9:16 完全一致，仍返回 contain。
      expect(
        resolveVideoFit(
          videoSize: const Size(1080, 1920),
          containerSize: const Size(1080, 1920),
          isLandscape: true,
        ),
        BoxFit.contain,
      );
    });

    test('视频尺寸未知/非法 → contain 兜底（不按方向猜 cover）', () {
      for (final container in <Size>[
        portraitPhone,
        landscapePhone,
        const Size(1920, 1080),
      ]) {
        for (final landscape in <bool>[false, true]) {
          expect(
            resolveVideoFit(
              videoSize: null,
              containerSize: container,
              isLandscape: landscape,
            ),
            BoxFit.contain,
          );
          expect(
            resolveVideoFit(
              videoSize: Size.zero,
              containerSize: container,
              isLandscape: landscape,
            ),
            BoxFit.contain,
          );
          expect(
            resolveVideoFit(
              videoSize: const Size(double.nan, 1080),
              containerSize: container,
              isLandscape: landscape,
            ),
            BoxFit.contain,
          );
        }
      }
    });

    test('容器尺寸非法（0/无穷）→ contain 兜底', () {
      expect(
        resolveVideoFit(
          videoSize: const Size(1080, 1920),
          containerSize: Size.zero,
          isLandscape: false,
        ),
        BoxFit.contain,
      );
      expect(
        resolveVideoFit(
          videoSize: const Size(1920, 1080),
          containerSize: const Size(double.infinity, double.infinity),
          isLandscape: true,
        ),
        BoxFit.contain,
      );
    });

    test('旋转元数据端到端：竖拍 1920x1080 + rotate=90 视为 9:16 竖屏视频', () {
      final size = resolveVideoDisplaySize(
        width: 1920,
        height: 1080,
        displayWidth: 1920,
        displayHeight: 1080,
        rotationDegrees: 90,
      );
      expect(size, const Size(1080, 1920));
      // 9:16 竖屏视频在竖屏全面屏上不得 cover 裁切
      expect(
        resolveVideoFit(
          videoSize: size,
          containerSize: portraitPhone,
          isLandscape: false,
        ),
        BoxFit.contain,
      );
      // 同一视频旋转后放进横屏沉浸容器也不 cover（比例不一致）
      expect(
        resolveVideoFit(
          videoSize: size,
          containerSize: landscapePhone,
          isLandscape: true,
        ),
        BoxFit.contain,
      );
      // 反过来：1080x1920 + rotate=90 → 视为 16:9 横屏视频，横屏沉浸铺满
      final rotated = resolveVideoDisplaySize(
        width: 1080,
        height: 1920,
        displayWidth: 1080,
        displayHeight: 1920,
        rotationDegrees: 270,
      );
      expect(rotated, const Size(1920, 1080));
      expect(
        resolveVideoFit(
          videoSize: rotated,
          containerSize: const Size(1920, 1080),
          isLandscape: true,
        ),
        BoxFit.cover,
      );
    });
  });
}
