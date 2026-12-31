import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/status_bar.dart';
import '../../theme/app_theme.dart';
import 'episode_panel.dart';
import 'player_controls.dart';
import 'player_controller.dart';
import 'player_gestures.dart';
import 'player_interaction_rail.dart';
import 'player_keys.dart';
import 'player_overlays.dart';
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
    this.urlResolver,
    this.qualityVariantLoader,
    this.interaction,
  });

  final String id;
  final int ep;

  /// 可选测试注入；默认解析 `GetIt.I<PlayerService>()`。
  final DesktopPlayerController? controller;

  /// 可选测试注入；默认解析 `GetIt.I<HuangguoRepository>()`。
  final HuangguoRepository? repository;

  /// 可选播放地址转换注入；默认走本地 HLS 代理补全防盗链请求头。
  final String Function(String url)? urlResolver;

  /// 可选真实 HLS 变体加载器注入；默认经 HgHlsProxy 读取主清单。
  final Future<List<QualityVariant>> Function(String rawUrl)?
      qualityVariantLoader;

  /// 可选右侧互动状态注入；默认独立创建并同步播放详情。
  final PlayerInteractionState? interaction;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with WidgetsBindingObserver {
  late final PlayerSession _session;
  late final PlayerInteractionState _interaction;
  final ValueNotifier<bool> _fullscreenOpen = ValueNotifier<bool>(false);

  /// 上次同步给原生菜单栏的播放状态，避免高频位置通知重复 invoke。
  bool? _statusActive;
  bool? _statusPlaying;

  /// 菜单栏回调注册 token，dispose 时精确注销，避免影响其他播放页实例。
  int? _statusHandlerToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _interaction = widget.interaction ?? PlayerInteractionState();
    _session = PlayerSession(
      controller: resolvePlayerController(override: widget.controller),
      repository: resolveRepository(override: widget.repository),
      id: widget.id,
      ep: widget.ep,
      urlResolver: widget.urlResolver,
      qualityVariantLoader: widget.qualityVariantLoader,
    );
    _session.addListener(_syncStatusBar);
    _session.metadataListenable.addListener(_syncInteractionDetail);
    _syncInteractionDetail();
    _statusHandlerToken = DesktopStatusBar.registerHandlers(
      onTogglePlay: _session.togglePlay,
      onPrevious: _session.playPrevious,
      onNext: _session.playNext,
    );
    _syncStatusBar();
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

  void _syncInteractionDetail() {
    _interaction.updateDetail(_session.detail, _session.ep);
  }

  /// 把播放状态同步给 macOS 菜单栏状态项（菜单项可用性与「播放/暂停」文案）。
  void _syncStatusBar() {
    final playing = _session.playing;
    if (_statusActive == true && _statusPlaying == playing) return;
    _statusActive = true;
    _statusPlaying = playing;
    unawaited(
      DesktopStatusBar.updatePlaybackState(active: true, playing: playing),
    );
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
    final token = _statusHandlerToken;
    if (token != null) DesktopStatusBar.unregisterHandlers(token);
    _statusHandlerToken = null;
    _statusActive = null;
    _statusPlaying = null;
    unawaited(DesktopStatusBar.updatePlaybackState(active: false, playing: false));
    _session.removeListener(_syncStatusBar);
    _session.metadataListenable.removeListener(_syncInteractionDetail);
    // 离开页面前落盘当前集进度，避免进度丢失。
    _session.persistProgressNow();
    _fullscreenOpen.dispose();
    _session.dispose();
    if (widget.interaction == null) _interaction.dispose();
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
          builder: (_) => _FullscreenPlayerPage(
            session: _session,
            interaction: _interaction,
          ),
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
      interaction: _interaction,
      fullscreen: false,
      videoHidden: _fullscreenOpen,
      onBack: _pop,
      onToggleFullscreen: _openFullscreen,
    );
  }
}

class _FullscreenPlayerPage extends StatelessWidget {
  const _FullscreenPlayerPage({
    required this.session,
    required this.interaction,
  });

  final PlayerSession session;
  final PlayerInteractionState interaction;

  @override
  Widget build(BuildContext context) {
    void close() {
      if (Navigator.of(context).canPop()) Navigator.of(context).maybePop();
    }

    return _PlayerStage(
      session: session,
      interaction: interaction,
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
    required this.interaction,
    required this.fullscreen,
    required this.onBack,
    required this.onToggleFullscreen,
    this.videoHidden,
  });

  final PlayerSession session;
  final PlayerInteractionState interaction;
  final bool fullscreen;
  final VoidCallback onBack;
  final VoidCallback onToggleFullscreen;
  final ValueListenable<bool>? videoHidden;

  /// 清屏/锁屏不展示顶栏与控制条，其余状态由 controlsVisible 与
  /// 暂停/缓冲/抽屉/不可用共同决定。
  bool get _chromeVisible =>
      !session.cleanScreen &&
      !session.locked &&
      (session.controlsVisible ||
          !session.playing ||
          session.buffering ||
          session.panelOpen ||
          !session.controller.available ||
          session.error != null);

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);

    void revealChrome({bool exitCleanScreen = false}) {
      if (exitCleanScreen && session.cleanScreen) {
        session.setCleanScreen(false);
      }
      if (session.cleanScreen || session.locked) return;
      session.showControls();
      session.scheduleControlsHide();
    }

    void onToggleCleanScreen() {
      session.toggleCleanScreen();
      revealChrome();
    }

    void onToggleLocked() {
      session.toggleLocked();
      revealChrome();
    }

    void onEscape() {
      if (session.panelOpen) {
        session.closePanel();
      } else if (session.locked) {
        session.setLocked(false);
        revealChrome();
      } else if (session.cleanScreen) {
        session.setCleanScreen(false);
        revealChrome();
      } else if (fullscreen) {
        onToggleFullscreen();
      } else {
        onBack();
      }
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): session.togglePlay,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            session.seekBy(const Duration(seconds: -10)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            session.seekBy(const Duration(seconds: 10)),
        const SingleActivator(
          LogicalKeyboardKey.arrowLeft,
          shift: true,
        ): session.playPrevious,
        const SingleActivator(
          LogicalKeyboardKey.arrowRight,
          shift: true,
        ): session.playNext,
        const SingleActivator(LogicalKeyboardKey.pageUp): session.playPrevious,
        const SingleActivator(LogicalKeyboardKey.pageDown): session.playNext,
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            session.adjustVolume(0.05),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            session.adjustVolume(-0.05),
        const SingleActivator(LogicalKeyboardKey.keyM): session.toggleMute,
        const SingleActivator(LogicalKeyboardKey.keyP): session.togglePanel,
        const SingleActivator(LogicalKeyboardKey.keyE): session.togglePanel,
        const SingleActivator(LogicalKeyboardKey.keyF): onToggleFullscreen,
        const SingleActivator(LogicalKeyboardKey.keyC): onToggleCleanScreen,
        const SingleActivator(LogicalKeyboardKey.keyL): onToggleLocked,
        const SingleActivator(LogicalKeyboardKey.keyK): () =>
            unawaited(interaction.toggleLike(t)),
        const SingleActivator(LogicalKeyboardKey.keyB): () =>
            unawaited(interaction.toggleCollect(t)),
        const SingleActivator(LogicalKeyboardKey.keyR): () {
          if (interaction.detail != null) {
            unawaited(interaction.openComments(context));
          }
        },
        const SingleActivator(LogicalKeyboardKey.escape): onEscape,
      },
      child: Focus(
        autofocus: true,
        includeSemantics: false,
        child: Scaffold(
          backgroundColor: AppColors.stage,
          body: Stack(
            children: [
              Column(
                children: [
                  _buildTopBar(
                    context,
                    t,
                    onToggleCleanScreen,
                    onToggleLocked,
                  ),
                  Expanded(child: _buildStage(context, t)),
                ],
              ),
              // 清屏时鼠标移入屏幕顶部即可退出清屏并恢复控制层；非清屏态不放置热区，
              // 避免遮挡顶栏按钮的点击。
              ListenableBuilder(
                listenable: session,
                builder: (context, _) => session.cleanScreen
                    ? Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 28,
                        child: MouseRegion(
                          onEnter: (_) => revealChrome(exitCleanScreen: true),
                          onHover: (_) => revealChrome(exitCleanScreen: true),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 全屏打开时隐藏底层页面的抽屉，避免同一会话渲染两份。
  Widget _buildDrawerSlot(double stageWidth, Translations t) {
    final hidden = videoHidden;
    if (hidden == null) return _buildEpisodeDrawer(t, stageWidth);
    return ValueListenableBuilder<bool>(
      valueListenable: hidden,
      builder: (context, isHidden, _) => isHidden
          ? const SizedBox.shrink()
          : _buildEpisodeDrawer(t, stageWidth),
    );
  }

  /// 右侧滑出的分屏选集抽屉：覆盖视频区右侧，不挤压视频、不遮挡底部控制条。
  Widget _buildEpisodeDrawer(Translations t, double stageWidth) {
    final width = (stageWidth * 0.38).clamp(260.0, 340.0);
    return Focus(
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          if (session.panelOpen) {
            session.closePanel();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }
        // 在搜索框输入时避免空格/方向键被播放器全局快捷键抢占。
        final primary = FocusManager.instance.primaryFocus;
        final editing = primary?.context
                ?.findAncestorWidgetOfExactType<EditableText>() !=
            null;
        return editing
            ? KeyEventResult.skipRemainingHandlers
            : KeyEventResult.ignored;
      },
      child: ListenableBuilder(
        listenable: session.metadataListenable,
        builder: (context, _) => AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
          child: session.panelOpen
              ? EpisodePanel(
                  key: PlayerKeys.episodePanel,
                  session: session,
                  t: t,
                  onClose: session.closePanel,
                  width: width,
                )
              : const SizedBox.shrink(key: ValueKey('episode-panel-closed')),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    Translations t,
    VoidCallback onToggleCleanScreen,
    VoidCallback onToggleLocked,
  ) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => AnimatedOpacity(
        opacity: _chromeVisible ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: IgnorePointer(
          ignoring: !_chromeVisible,
          child: SizedBox(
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
                          style:
                              const TextStyle(fontSize: 12, color: Colors.white70),
                        ),
                        Switch(
                          key: PlayerKeys.autoNext,
                          value: session.autoNext,
                          onChanged: session.setAutoNext,
                          activeThumbColor: AppColors.brand,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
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
                  IconButton(
                    key: PlayerKeys.cleanScreen,
                    tooltip: session.cleanScreen ? '退出清屏 (C)' : '清屏 (C)',
                    onPressed: onToggleCleanScreen,
                    icon: Icon(
                      session.cleanScreen
                          ? Icons.fullscreen_exit_rounded
                          : Icons.clean_hands_rounded,
                      color:
                          session.cleanScreen ? AppColors.brand : Colors.white,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    key: PlayerKeys.lockScreen,
                    tooltip: session.locked ? t.player.unlock : t.player.lock,
                    onPressed: onToggleLocked,
                    icon: Icon(
                      session.locked
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      color: session.locked ? AppColors.brand : Colors.white,
                      size: 20,
                    ),
                  ),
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
                        color:
                            session.panelOpen ? AppColors.brand : Colors.white,
                        size: 20,
                      ),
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

  Widget _buildStage(BuildContext context, Translations t) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
          return const SizedBox.shrink();
        }
        final native = session.controller.nativeService;
        final stageWidth = constraints.maxWidth;

        return MouseRegion(
          onHover: (_) {
            if (session.cleanScreen || session.locked || !session.playing) {
              return;
            }
            if (!session.controlsVisible) {
              session.showControls();
            } else {
              session.scheduleControlsHide();
            }
          },
          child: Center(
            child: SizedBox(
              key: PlayerKeys.videoStage,
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(fullscreen ? 0 : 8),
                child: Stack(
                  children: [
                    // 手势层包裹视频区，位于浮层之下；由 PlayerGestures 统一
                    // 处理单击/双击/右键长按/滚轮。
                    Positioned.fill(
                      child: PlayerGestures(
                        session: session,
                        onToggleFullscreen: onToggleFullscreen,
                        child: _buildVideo(native, videoHidden),
                      ),
                    ),
                    Positioned.fill(
                      child: ListenableBuilder(
                        listenable: session,
                        builder: (context, _) => PlayerOverlays(
                          session: session,
                          t: t,
                          onRetry: () => unawaited(session.retry()),
                          onRetryEngine: () => unawaited(session.start()),
                          onSwitchLine: () => unawaited(session.retry()),
                          onBack: onBack,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: _buildControlsBar(t),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 52,
                      width: 96,
                      child: _buildInteractionRail(t),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 52,
                      child: _buildDrawerSlot(stageWidth, t),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 右侧互动浮层：清屏/锁屏/抽屉展开/异常态隐藏，避免遮挡画面与选集。
  Widget _buildInteractionRail(Translations t) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => ListenableBuilder(
        listenable: interaction,
        builder: (context, _) {
          final visible = _chromeVisible &&
              !session.panelOpen &&
              session.error == null &&
              !session.loading &&
              interaction.detail != null;
          return AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: IgnorePointer(
              ignoring: !visible,
              child: visible
                  ? Align(
                      alignment: Alignment.topRight,
                      child: PlayerInteractionRail(
                        state: interaction,
                        t: t,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildControlsBar(Translations t) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => AnimatedOpacity(
        opacity: _chromeVisible ? 1 : 0,
        duration: const Duration(milliseconds: 180),
        child: IgnorePointer(
          ignoring: !_chromeVisible,
          child: MouseRegion(
            onEnter: (_) {
              if (!session.cleanScreen && !session.locked) {
                session.showControls();
              }
            },
            onHover: (_) {
              if (session.playing &&
                  !session.cleanScreen &&
                  !session.locked) {
                if (!session.controlsVisible) {
                  session.showControls();
                } else {
                  session.scheduleControlsHide();
                }
              }
            },
            child: PlayerControlsBar(
              session: session,
              t: t,
              fullscreen: fullscreen,
              onToggleFullscreen: onToggleFullscreen,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideo(
    PlayerService? native,
    ValueListenable<bool>? videoHidden,
  ) {
    // 不写死 16:9：容器填满舞台，HgVideoView 按真实比例由 resolveVideoFit
    // 自适应；桌面端无独立 poster 数据源，使用其默认首帧门控。
    Widget video = native == null
        ? const ColoredBox(color: Colors.black)
        : HgVideoView(
            service: native,
            landscape: true,
            mediaKey: '${session.id}#${session.ep}#${native.playGeneration}',
            holdPreviousFrame: session.holdPreviousFrame,
            onFirstFrame: session.onFirstFrame,
          );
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
}
