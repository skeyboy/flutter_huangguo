import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../widgets/common.dart';

/// 榜单页：热播 / 推荐 / 潜力 三个榜单切换，虚拟列表渲染。
@RoutePage()
class RankPage extends StatefulWidget {
  const RankPage({super.key});

  @override
  State<RankPage> createState() => _RankPageState();
}

class _RankPageState extends State<RankPage> {
  String _type = 'hot';
  final _items = <RankItem>[];
  bool _loading = true;
  String? _error;

  /// 请求序号：快速切换榜单时丢弃旧请求的结果
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seq = ++_seq;
    final type = _type;
    setState(() {
      _loading = true;
      _error = null;
      _items.clear();
    });
    try {
      final list = await GetIt.I<HuangguoRepository>().ranks(type);
      if (!mounted || seq != _seq) return;
      setState(() {
        _items
          ..clear()
          ..addAll(list);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _select(String type) {
    if (_type == type) return;
    setState(() => _type = type);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    final tabs = <String, String>{
      'hot': t.rank.hot,
      'recommend': t.rank.recommend,
      'potential': t.rank.potential,
    };
    final keys = tabs.keys.toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: Text(t.nav.rank)),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: keys.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final key = keys[i];
                final selected = _type == key;
                return ChoiceChip(
                  label: Text(tabs[key]!),
                  selected: selected,
                  onSelected: (_) => _select(key),
                );
              },
            ),
          ),
          Expanded(child: _buildBody(config)),
        ],
      ),
    );
  }

  Widget _buildBody(HgRuntimeConfig config) {
    if (_loading) {
      return const LoadingView();
    }
    if (_error != null) {
      return ErrorView(message: _error, onRetry: _load);
    }
    if (_items.isEmpty) {
      return const EmptyView();
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: _items.length,
      itemBuilder: (context, i) {
        final item = _items[i];
        return _RankTile(
          item: item,
          config: config,
          onTap: () => context.router.pushPath('/detail/${item.videoId}'),
        );
      },
    );
  }
}

class _RankTile extends StatelessWidget {
  const _RankTile({
    required this.item,
    required this.config,
    required this.onTap,
  });

  final RankItem item;
  final HgRuntimeConfig config;
  final VoidCallback onTap;

  String _formatMetric(num value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rank = item.rank;
    final isTop = rank >= 1 && rank <= 3;
    final Color rankColor;
    if (rank == 1) {
      rankColor = const Color(0xFFE53935);
    } else if (rank == 2) {
      rankColor = const Color(0xFFF57C00);
    } else if (rank == 3) {
      rankColor = const Color(0xFFF9A825);
    } else {
      rankColor = Colors.grey.shade500;
    }

    final cover = config.resolveCover(item.cover ?? '');
    final score = item.score ?? 0;
    final epCount = item.episodeCount ?? 0;
    final cateName = (item.cateName ?? '').trim();
    final metricLabel = (item.metricLabel ?? '').trim();
    final metricValue = item.metricValue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Center(
                    child: isTop
                        ? Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: rankColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '$rank',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          )
                        : Text(
                            '$rank',
                            style: TextStyle(
                              color: rankColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 58,
                    height: 78,
                    child: CoverImage(url: cover),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title.trim().isEmpty ? item.videoId : item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (cateName.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                cateName,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          if (cateName.isNotEmpty && epCount > 0)
                            const SizedBox(width: 6),
                          if (epCount > 0)
                            Text(
                              item.isFinished == true
                                  ? '$epCount集 · ${t.detail.finished}'
                                  : '$epCount集',
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (score > 0) ...[
                            Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: Colors.amber.shade700,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              score.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          if (metricLabel.isNotEmpty && metricValue != null)
                            Flexible(
                              child: Text(
                                '$metricLabel ${_formatMetric(metricValue)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
