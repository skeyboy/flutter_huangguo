/// 播放错误分层恢复与退避状态机已下沉到 `hg_player`，移动端与桌面端共用同一套策略。
library;

export 'package:hg_player/hg_player.dart'
    show
        RecoveryAction,
        PlaybackRecoveryPlan,
        isRetryablePlaybackError,
        classifyPlaybackError,
        RecoveryBackoff;
