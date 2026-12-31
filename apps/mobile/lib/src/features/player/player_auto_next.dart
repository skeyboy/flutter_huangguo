/// 兼容导出：红果式片尾连播状态机与组件已上提到 `hg_player` 共享层，
/// 供 mobile 与 desktop 两端复用。
export 'package:hg_player/hg_player.dart'
    show
        AutoNextController,
        AutoNextCountdownBar,
        CompletionOutcome,
        PlayerEndGuidanceBar,
        decideCompletionOutcome;
