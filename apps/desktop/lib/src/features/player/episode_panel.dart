import 'dart:async';

import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import 'player_controls.dart' show formatPlayerDuration;
import 'player_keys.dart';
import 'player_session.dart';

/// 每段选集范围阈值与每页集数：超过 [_kRangeThreshold] 集时展示范围筛选。
const int _kRangeThreshold = 24;
const int _kRangeSize = 30;

/// 从播放器右侧滑出的分屏剧集选择面板。
///
/// 以浮层形式停靠在视频区右侧，不遮挡顶部栏与底部控制条，播放器主体仍可点击操作；
/// 支持当前集高亮、锁定集置灰、搜索与分段范围筛选，并在打开 / 切集时自动滚动到当前集。
class EpisodePanel extends StatefulWidget {
  const EpisodePanel({
    super.key,
    required this.session,
    required this.t,
    required this.onClose,
    this.width = 320,
  });

  final PlayerSession session;
  final Translations t;
  final VoidCallback onClose;
  final double width;

  @override
  State<EpisodePanel> createState() => _EpisodePanelState();
}

class _EpisodePanelState extends State<EpisodePanel> {
  static const double _headerHeight = 48;
  static const double _searchHeight = 44;
  static const double _tileHeight = 56;
  static const double _tileSpacing = 8;
  static const int _crossAxisCount = 4;

  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  int? _rangeStart;

  List<EpisodeItem> get _episodes => widget.session.episodes;

  List<EpisodeItem> get _filtered {
    final query = _search.text.trim().toLowerCase();
    final all = _episodes;
    return [
      for (var i = 0; i < all.length; i++)
        if (_rangeStart == null ||
            (i >= _rangeStart! - 1 && i < _rangeStart! - 1 + _kRangeSize))
          if (query.isEmpty ||
              all[i].epNum.toString().contains(query) ||
              (all[i].title ?? '').toLowerCase().contains(query))
            all[i],
    ];
  }

  List<int> get _rangeStarts {
    final count = _episodes.length;
    final result = <int>[];
    for (var start = 1; start <= count; start += _kRangeSize) {
      result.add(start);
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrent();
    });
  }

  @override
  void didUpdateWidget(covariant EpisodePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.ep != widget.session.ep ||
        oldWidget.session.episodes != widget.session.episodes) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToCurrent(animated: true);
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// 按行计算目标偏移，把当前集滚动到可视区中央，避免依赖懒加载 tile 已构建。
  void _scrollToCurrent({bool animated = false}) {
    if (!_scroll.hasClients) return;
    final index = _filtered.indexWhere(
      (item) => item.epNum == widget.session.ep,
    );
    if (index < 0) return;
    final row = index ~/ _crossAxisCount;
    final rowExtent = _tileHeight + _tileSpacing;
    final position = _scroll.position;
    final target =
        (row * rowExtent - (position.viewportDimension - _tileHeight) / 2)
            .clamp(0.0, position.maxScrollExtent);
    if (animated) {
      unawaited(
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        ),
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrent(animated: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    final total = _episodes.length;
    final playable = _episodes.where((item) => !item.locked).length;

    return ListenableBuilder(
      listenable: widget.session.metadataListenable,
      builder: (context, _) {
        final visible = _filtered;
        return Container(
          width: widget.width,
          decoration: BoxDecoration(
            color: AppColors.stageElevated,
            border: Border(
              left: BorderSide(
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 24,
                offset: const Offset(-6, 0),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: _headerHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Text(
                        total == 0
                            ? t.desktop.episodes
                            : '${t.desktop.episodes} · 全$playable集',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      if (total > _kRangeThreshold) _buildRangeMenu(accent),
                      IconButton(
                        key: PlayerKeys.episodePanelClose,
                        tooltip:
                            MaterialLocalizations.of(context).closeButtonTooltip,
                        onPressed: widget.onClose,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        color: Colors.white70,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ),
              if (total > 1) _buildSearchBar(accent, t, visible.length),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
              Expanded(
                child: total == 0
                    ? Center(
                        child: widget.session.detailLoading
                            ? CircularProgressIndicator(
                                color: accent,
                                strokeWidth: 2.5,
                              )
                            : Text(
                                t.desktop.noEpisodes,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white54,
                                ),
                              ),
                      )
                    : visible.isEmpty
                        ? Center(
                            child: Text(
                              t.desktop.searchEmpty,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white54,
                              ),
                            ),
                          )
                        : Scrollbar(
                            controller: _scroll,
                            child: GridView.builder(
                              controller: _scroll,
                              padding: const EdgeInsets.all(12),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: _crossAxisCount,
                                mainAxisExtent: _tileHeight,
                                mainAxisSpacing: _tileSpacing,
                                crossAxisSpacing: _tileSpacing,
                              ),
                              itemCount: visible.length,
                              itemBuilder: (context, index) {
                                final item = visible[index];
                                return ListenableBuilder(
                                  listenable: widget.session,
                                  builder: (context, _) => _EpisodeTile(
                                    epNum: item.epNum,
                                    title: item.title,
                                    durationSec: item.durationSec,
                                    current: item.epNum == widget.session.ep,
                                    locked: item.locked,
                                    watched: widget.session.watchedEpisodes
                                        .contains(item.epNum),
                                    accent: accent,
                                    onTap: () => unawaited(
                                      widget.session.playEpisode(item.epNum),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRangeMenu(Color accent) {
    final starts = _rangeStarts;
    final label = _rangeStart == null
        ? '${_rangeStarts.first}-${_episodes.length}'
        : '$_rangeStart-${(_rangeStart! + _kRangeSize - 1).clamp(1, _episodes.length)}';
    return PopupMenuButton<int?>(
      key: PlayerKeys.episodeRangeMenu,
      tooltip: label,
      padding: EdgeInsets.zero,
      color: AppColors.stageElevated,
      onSelected: (value) {
        setState(() {
          _rangeStart = value;
          _search.clear();
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToCurrent(animated: true);
        });
      },
      itemBuilder: (context) => [
        PopupMenuItem<int?>(
          value: null,
          child: Text(widget.t.desktop.episodes),
        ),
        for (final start in starts)
          PopupMenuItem<int?>(
            value: start,
            child: Text(
              '$start-${(start + _kRangeSize - 1).clamp(1, _episodes.length)}',
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: SizedBox(
          key: PlayerKeys.episodeGroupMenu,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: accent),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(Color accent, Translations t, int visibleCount) {
    return SizedBox(
      height: _searchHeight + 8,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: TextField(
          key: PlayerKeys.episodeSearch,
          controller: _search,
          onChanged: _onSearchChanged,
          style: const TextStyle(fontSize: 12.5, color: Colors.white),
          cursorColor: accent,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.07),
            hintText: '${t.desktop.search} ${t.desktop.episodes}',
            hintStyle: const TextStyle(fontSize: 12, color: Colors.white38),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 16,
              color: Colors.white54,
            ),
            suffixIcon: _search.text.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      '$visibleCount',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white38,
                      ),
                    ),
                  )
                : IconButton(
                    key: PlayerKeys.episodeSearchClear,
                    tooltip: t.desktop.clear,
                    icon: const Icon(Icons.close_rounded, size: 15),
                    color: Colors.white54,
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      _search.clear();
                      _onSearchChanged('');
                    },
                  ),
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: accent),
            ),
          ),
        ),
      ),
    );
  }
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.epNum,
    required this.title,
    required this.durationSec,
    required this.current,
    required this.locked,
    required this.watched,
    required this.accent,
    required this.onTap,
  });

  final int epNum;
  final String? title;
  final int? durationSec;
  final bool current;
  final bool locked;
  final bool watched;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final background = current
        ? accent
        : (locked
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white.withValues(alpha: 0.10));
    final foreground = current
        ? Colors.white
        : (locked
            ? Colors.white.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.88));
    final duration = durationSec != null && durationSec! > 0
        ? formatPlayerDuration(Duration(seconds: durationSec!))
        : null;
    final tooltip = [
      if (title != null && title!.trim().isNotEmpty) title,
      if (duration != null) duration,
      if (watched && !locked && !current) '已看',
    ].join(' · ');

    return Tooltip(
      message: tooltip.isEmpty ? '$epNum' : tooltip,
      child: Material(
        key: PlayerKeys.episodeTile(epNum),
        color: background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: locked ? null : onTap,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$epNum',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
                if (locked)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 11,
                      color: foreground,
                    ),
                  )
                else if (current)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 12,
                      color: foreground,
                    ),
                  )
                else if (watched)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Container(
                      key: PlayerKeys.episodeWatched(epNum),
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
