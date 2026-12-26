import 'package:material_ui/material_ui.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';

import 'player_widgets.dart';

const Color _kDrawerBg = Color(0xFF16171A);

/// 剧集选集抽屉（横竖屏复用）：
/// - 竖屏：从底部弹出，高度 60% 屏高，顶部圆角 16dp；
/// - 横屏：从右侧滑出，宽度 320dp（或 40% 屏宽取小）。
///
/// 返回用户点选的集数；关闭 / 点击遮罩返回 null。
/// 每项 56dp：集号 + 时长（或「已看」标签），当前集高亮（主题色 3dp 左边条 +
/// 8% 主题色背景），打开时自动滚动到当前集居中。
Future<int?> showEpisodeDrawer(
  BuildContext context, {
  required List<EpisodeItem> items,
  required int currentEp,
  required bool landscape,
  Set<int> watched = const {},
}) {
  if (items.isEmpty) return Future<int?>.value();
  if (landscape) {
    return showGeneralDialog<int>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, _, _) {
        final screen = MediaQuery.sizeOf(dialogContext);
        final width = (screen.width * 0.4).clamp(260.0, 320.0);
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: _kDrawerBg,
            child: SizedBox(
              width: width,
              height: screen.height,
              child: SafeArea(
                left: false,
                child: _EpisodePanel(
                  items: items,
                  currentEp: currentEp,
                  watched: watched,
                  onClose: () => Navigator.of(dialogContext).pop(),
                  onPick: (ep) => Navigator.of(dialogContext).pop(ep),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final height = MediaQuery.sizeOf(sheetContext).height * 0.6;
      return Container(
        height: height,
        decoration: const BoxDecoration(
          color: _kDrawerBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: _EpisodePanel(
            items: items,
            currentEp: currentEp,
            watched: watched,
            onClose: () => Navigator.of(sheetContext).pop(),
            onPick: (ep) => Navigator.of(sheetContext).pop(ep),
          ),
        ),
      );
    },
  );
}

class _EpisodePanel extends StatefulWidget {
  const _EpisodePanel({
    required this.items,
    required this.currentEp,
    required this.watched,
    required this.onClose,
    required this.onPick,
  });

  final List<EpisodeItem> items;
  final int currentEp;
  final Set<int> watched;
  final VoidCallback onClose;
  final ValueChanged<int> onPick;

  @override
  State<_EpisodePanel> createState() => _EpisodePanelState();
}

class _EpisodePanelState extends State<_EpisodePanel> {
  static const double _itemHeight = 56;

  final ScrollController _controller = ScrollController();

  int get _currentIndex {
    final i = widget.items.indexWhere((e) => e.epNum == widget.currentEp);
    return i < 0 ? 0 : i;
  }

  @override
  void initState() {
    super.initState();
    // 布局完成后把当前集滚动到可视区居中
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      final viewport = position.viewportDimension;
      final target =
          _currentIndex * _itemHeight - (viewport - _itemHeight) / 2;
      final clamped = target.clamp(0.0, position.maxScrollExtent);
      _controller.jumpTo(clamped);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final total = widget.items.length;
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 4),
            child: Row(
              children: [
                Text(
                  t.detail.episodes,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${t.player.episodesPrefix}$total${t.player.episodesSuffix}',
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
                IconButton(
                  color: Colors.white70,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFF23252B)),
        Expanded(
          child: ListView.builder(
            controller: _controller,
            itemExtent: _itemHeight,
            itemCount: total,
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemBuilder: (context, index) {
              final item = widget.items[index];
              final ep = item.epNum;
              final selected = ep == widget.currentEp;
              final locked = item.locked;
              final watched = widget.watched.contains(ep);
              final duration = item.durationSec;
              return Material(
                color: selected
                    ? accent.withValues(alpha: 0.08)
                    : Colors.transparent,
                child: InkWell(
                  onTap: locked ? null : () => widget.onPick(ep),
                  child: Row(
                    children: [
                      Container(
                        width: 3,
                        height: _itemHeight,
                        color: selected ? accent : Colors.transparent,
                      ),
                      const SizedBox(width: 13),
                      if (selected) ...[
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 16,
                          color: accent,
                        ),
                        const SizedBox(width: 2),
                      ],
                      Expanded(
                        child: Text(
                          '${t.myList.episodePrefix} $ep ${t.myList.episodeSuffix}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: locked
                                ? Colors.white30
                                : (selected ? accent : Colors.white),
                            fontSize: 14,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (locked)
                        const Padding(
                          padding: EdgeInsets.only(right: 16),
                          child: Icon(
                            Icons.lock_rounded,
                            size: 15,
                            color: Colors.white30,
                          ),
                        )
                      else if (watched && !selected)
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Text(
                            t.player.watched,
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else if (duration != null && duration > 0)
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Text(
                            formatPlayerClock(Duration(seconds: duration)),
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 16),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
