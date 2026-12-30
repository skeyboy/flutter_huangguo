import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'episode_panel.dart';
import 'player_controls.dart';
import 'player_controller.dart';
import 'player_keys.dart';
import 'player_session.dart';

/// 桌面播放页：PC 主流播放器布局 + 可切换剧集播放。
///
/// 路由参数仍为 `/play/:id/:ep`，切集在页内完成，不 push 新路由，
/// 返回时仍回到原详情页。`controller` / `repository` 为测试注入点，
/// 生产环境通过 `tryGet` 风格安全解析 GetIt 单例。
@RoutePage()
class PlayerPage extends StatefulWidget {
  const PlayerPage({
    required this.id,
    required this.ep,
    super.key,
    this.controller,
    this.repository,
  });

  final String id;
  final int ep;

  /// 可选测试注入；默认解析 `GetIt.I<PlayerService>()`。
  final DesktopPlayerController? controller;

  /// 可选测试注入；默认解析 `GetIt.I<HuangguoRepository>()`。
  final HuangguoRepository? repository;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  late final PlayerSession _session;
  final ValueNotifier<bool> _fullscreenOpen = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = PlayerSession(
      controller: resolvePlayerController(override: widget.controller),
      repository: resolveRepository(override: widget.repository),
      id: widget.id,
      ep: widget.ep,
    );
    WidgetsBinding.instance
        .addPostFrameCallback((_) => unawaited(_session.start()));
  }

  /// 桌面端窗口失焦（切到其他应用/最小化）时暂停播放，切回后不自动续播。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _session.pauseForFocusLoss();
    }
  }

  @override
  void didUpdateWidget(covariant PlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.ep != widget.ep) {
      unawaited(_session.updateRoute(widget.id, widget.ep));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fullscreenOpen.dispose();
    _session.dispose();
    super.dispose();
  }

  void _pop() {
    try {
      context.router.maybePop();
    } catch (_) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).maybePop();
      }
    }
  }

  /// 使用独立的 Navigator 路由进入全屏，避免 auto_route 根栈冲突。
  Future<void> _openFullscreen() async {
    if (_fullscreenOpen.value || !mounted) return;
    _fullscreenOpen.value = true;
    unawaited(_setSystemUi(true));
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => _FullscreenPlayerPage(session: _session),
        ),
      );
    } finally {
      _fullscreenOpen.value = false;
      unawaited(_setSystemUi(false));
    }
  }

  Future<void> _setSystemUi(bool enabled) async {
    try {
      await SystemChrome.setEnabledSystemUIMode(
        enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return _PlayerStage(
      session: _session,
      fullscreen: false,
      videoHidden: _fullscreenOpen,
      onBack: _pop,
      onToggleFullscreen: _openFullscreen,
    );
  }
}

class _FullscreenPlayerPage extends StatelessWidget {
  const _FullscreenPlayerPage({required this.session});

  final PlayerSession session;

  @override
  Widget build(BuildContext context) {
    void close() {
      if (Navigator.of(context).canPop()) Navigator.of(context).maybePop();
    }

    return _PlayerStage(
      session: session,
      fullscreen: true,
      videoHidden: null,
      onBack: close,
      onToggleFullscreen: close,
    );
  }
}

class _PlayerStage extends StatelessWidget {
  const _PlayerStage({
    required this.session,
    required this.fullscreen,
    required this.onBack,
    required this.onToggleFullscreen,
    this.videoHidden,
  });

  final PlayerSession session;
  final bool fullscreen;
  final VoidCallback onBack;
  final VoidCallback onToggleFullscreen;
  final ValueListenable<bool>? videoHidden;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): session.togglePlay,
        const SingleActivator(LogicalKeyboardKey.escape): onBack,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            session.seekBy(const Duration(seconds: -10)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            session.seekBy(const Duration(seconds: 10)),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            session.adjustVolume(0.05),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            session.adjustVolume(-0.05),
        const SingleActivator(LogicalKeyboardKey.keyF): onToggleFullscreen,
      },
      child: Focus(
        autofocus: true,
        includeSemantics: false,
        child: Scaffold(
          backgroundColor: AppColors.stage,
          body: Column(
            children: [
              _buildTopBar(context, t),
              Expanded(
                child: Row(
                  children: [
                    Expanded(child: _buildStage(context, t)),
                    ListenableBuilder(
                      listenable: session.metadataListenable,
                      builder: (context, _) => session.panelOpen
                          ? SizedBox(
                              width: 300,
                              child: EpisodePanel(
                                session: session,
                                t: t,
                                onClose: session.togglePanel,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, Translations t) {
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            IconButton(
              key: PlayerKeys.back,
              tooltip: fullscreen ? t.desktop.exitFullscreen : t.desktop.back,
              onPressed: onBack,
              icon: Icon(
                fullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.arrow_back_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ListenableBuilder(
                listenable: session.metadataListenable,
                builder: (context, _) {
                  final title = session.detail?.title;
                  final episodeLabel =
                      '${t.desktop.episodePrefix}${session.ep}${t.desktop.episodeSuffix}';
                  final label = (title == null || title.isEmpty)
                      ? episodeLabel
                      : '$title · $episodeLabel';
                  return Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            ListenableBuilder(
              listenable: session,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t.desktop.autoNext,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                  Switch(
                    key: PlayerKeys.autoNext,
                    value: session.autoNext,
                    onChanged: session.setAutoNext,
                    activeThumbColor: AppColors.brand,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
            PlayerSpeedMenu(
              key: PlayerKeys.speedTop,
              session: session,
              tooltip: t.desktop.speed,
              compact: false,
            ),
            if (!fullscreen)
              ListenableBuilder(
                listenable: session.metadataListenable,
                builder: (context, _) => IconButton(
                  key: PlayerKeys.episodePanelToggleTop,
                  tooltip: t.desktop.episodes,
                  onPressed: session.togglePanel,
                  icon: Icon(
                    session.panelOpen
                        ? Icons.playlist_remove_rounded
                        : Icons.playlist_play_rounded,
                    color: session.panelOpen ? AppColors.brand : Colors.white,
                    size: 20,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStage(BuildContext context, Translations t) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
          return const SizedBox.shrink();
        }
        const ratio = 16 / 9;
        // 自适应可用空间，超大屏适度限幅，不做 960 固定宽度。
        final maxWidth =
            constraints.maxWidth > 1600 ? 1600.0 : constraints.maxWidth;
        var width = maxWidth;
        var height = width / ratio;
        if (height > constraints.maxHeight) {
          height = constraints.maxHeight;
          width = height * ratio;
        }
        final native = session.controller.nativeService;

        return Center(
          child: SizedBox(
            key: PlayerKeys.videoStage,
            width: width,
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(fullscreen ? 0 : 8),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _buildVideo(native, videoHidden),
                  ),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: session.controller.available
                          ? session.togglePlay
                          : null,
                    ),
                  ),
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: session,
                      builder: (context, _) =>
                          _buildStageOverlay(context, session, t),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: PlayerControlsBar(
                      session: session,
                      t: t,
                      fullscreen: fullscreen,
                      onToggleFullscreen: onToggleFullscreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVideo(
    PlayerService? native,
    ValueListenable<bool>? videoHidden,
  ) {
    Widget video = native == null
        ? const ColoredBox(color: Colors.black)
        : HgVideoView(service: native);
    final hidden = videoHidden;
    if (hidden != null) {
      return ValueListenableBuilder<bool>(
        valueListenable: hidden,
        builder: (context, isHidden, _) =>
            isHidden ? const ColoredBox(color: Colors.black) : video,
      );
    }
    return video;
  }

  Widget _buildStageOverlay(
    BuildContext context,
    PlayerSession session,
    Translations t,
  ) {
    if (!session.controller.available) {
      return Container(
        color: AppColors.stage.withValues(alpha: 0.9),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 32, color: Colors.white54),
              const SizedBox(height: 10),
              Text(
                t.desktop.playerUnavailable,
                style: const TextStyle(fontSize: 14, color: Colors.white70),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => unawaited(session.start()),
                child: Text(t.common.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (session.error != null) {
      return Container(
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
                session.error!,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => unawaited(session.playEpisode(session.ep)),
                child: Text(t.common.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (session.loading) {
      return ColoredBox(
        color: Colors.black.withValues(alpha: 0.35),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    if (session.buffering) {
      return Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.stageElevated.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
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
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
