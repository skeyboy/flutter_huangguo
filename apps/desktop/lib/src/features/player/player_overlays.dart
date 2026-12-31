import 'dart:async';

import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'player_keys.dart';
import 'player_session.dart';

/// 播放器阶段挂件（对齐红果交互）：
///
/// 按优先级渲染引擎不可用 / 播放错误 / loading / 缓冲 / 临时倍速 / 锁屏提示 /
/// 清屏 / 片尾下一集轻提示。失败与加载态在清屏下依然保留，避免用户看不到异常。
class PlayerOverlays extends StatelessWidget {
  const PlayerOverlays({
    super.key,
    required this.session,
    required this.t,
    required this.onRetry,
    required this.onRetryEngine,
    required this.onSwitchLine,
    required this.onBack,
  });

  final PlayerSession session;
  final Translations t;
  final VoidCallback onRetry;
  final VoidCallback onRetryEngine;
  final VoidCallback onSwitchLine;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        if (!session.controller.available) {
          return SizedBox.expand(
            child: Container(
              color: AppColors.stage.withValues(alpha: 0.9),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 32,
                      color: Colors.white54,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      t.desktop.playerUnavailable,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: onRetryEngine,
                      child: Text(t.common.retry),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final error = session.error;
        if (error != null) {
          final retryable = session.errorActionable;
          final hasNext = session.canNext;
          return SizedBox.expand(
            child: Container(
              color: Colors.black.withValues(alpha: 0.72),
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      t.desktop.playbackError,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (retryable)
                      FilledButton(
                        key: PlayerKeys.retry,
                        onPressed: onRetry,
                        child: Text(t.common.retry),
                      )
                    else if (hasNext)
                      FilledButton(
                        key: PlayerKeys.errorNext,
                        onPressed: session.playNext,
                        child: Text(t.player.next),
                      ),
                    if (retryable) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        key: PlayerKeys.switchLineRetry,
                        onPressed: onSwitchLine,
                        child: Text(t.player.switchLineRetry),
                      ),
                    ],
                    if (!retryable) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        key: PlayerKeys.errorBack,
                        onPressed: onBack,
                        child: Text(t.desktop.back),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }

        if (session.loading) {
          return SizedBox.expand(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: 0.35),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
          );
        }

        if (session.buffering) {
          return Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: IgnorePointer(
                child: _pill(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        t.common.loading,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (session.tempBoost) {
          return Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: IgnorePointer(
                child: _pill(
                  key: PlayerKeys.boostCapsule,
                  color: AppColors.amber.withValues(alpha: 0.22),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.fast_forward_rounded,
                        size: 16,
                        color: AppColors.amber,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${session.effectiveSpeed.toStringAsFixed(1)}x ${t.player.tempBoost}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (session.locked) {
          return Center(
            child: IgnorePointer(
              child: _pill(
                key: PlayerKeys.lockHint,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_open_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      t.player.unlock,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // 清屏模式隐藏所有文字挂件（失败与加载态已在上方提前返回）。
        if (session.cleanScreen) return const SizedBox.shrink();

        if (session.autoNextActive) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 68),
              child: AutoNextCountdownBar(
                t: t,
                remaining: session.autoNextRemaining,
                onPlayNow: session.playNextNow,
                onCancel: session.cancelAutoNext,
              ),
            ),
          );
        }

        if (session.endGuidanceVisible) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 68),
              child: PlayerEndGuidanceBar(
                t: t,
                hasNext: session.endGuidanceHasNext,
                onNext: session.endGuidanceNext,
                onReplay: () => unawaited(session.replayCurrentEpisode()),
              ),
            ),
          );
        }

        if (session.nextEpisodeHint) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 64),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: session.playNextNow,
                  child: _pill(
                    key: PlayerKeys.nextEpisodeHint,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.skip_next_rounded,
                          size: 15,
                          color: AppColors.brand,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          t.desktop.nextEp,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _pill({
    Key? key,
    Color? color,
    required Widget child,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color ?? Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: child,
    );
  }
}
