import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/common.dart';

/// 推荐页「热播榜单」更多入口：对应移动端 RankPage。
///
/// 支持热播 / 推荐 / 潜力三榜切换，点击榜单项在右侧详情列打开作品详情。
@RoutePage()
class RankPage extends ConsumerStatefulWidget {
  const RankPage({super.key});

  @override
  ConsumerState<RankPage> createState() => _RankPageState();
}

class _RankPageState extends ConsumerState<RankPage> {
  static const _types = ['hot', 'recommend', 'potential'];

  String _type = 'hot';
  final List<RankItem> _items = [];
  bool _loading = true;
  String? _error;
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
      final repo = tryGet<HuangguoRepository>();
      if (repo == null) {
        throw StateError('HuangguoRepository is not registered');
      }
      final list = await repo.ranks(type);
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
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _selectType(String type) {
    if (type == _type) return;
    setState(() => _type = type);
    _load();
  }

  void _back() => ref.read(browseSelectionProvider.notifier).pop();

  void _openVideo(String id) {
    ref.read(browseSelectionProvider.notifier).select(VideoSelection(id));
  }

  String _labelOf(Translations t, String type) => switch (type) {
        'recommend' => t.rank.recommend,
        'potential' => t.rank.potential,
        _ => t.rank.hot,
      };

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final config = runtimeConfigOrFallback();

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailHeader(title: t.nav.rank, onBack: _back),
          Divider(height: 1, color: scheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final type in _types) ...[
                    ChoiceChip(
                      label: Text(_labelOf(t, type)),
                      selected: _type == type,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => _selectType(type),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error, onRetry: _load)
                    : _items.isEmpty
                        ? EmptyView(onRetry: _load)
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                            itemCount: _items.length,
                            itemBuilder: (context, index) =>
                                _RankTile(
                              item: _items[index],
                              config: config,
                              onTap: () => _openVideo(_items[index].videoId),
                            ),
                          ),
          ),
        ],
      ),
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

  static String _formatMetric(num value) =>
      value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final rank = item.rank;
    final isTop = rank >= 1 && rank <= 3;
    final Color rankColor = switch (rank) {
      1 => const Color(0xFFE53935),
      2 => const Color(0xFFF57C00),
      3 => const Color(0xFFF9A825),
      _ => scheme.onSurfaceVariant,
    };

    final score = item.score ?? 0;
    final epCount = item.episodeCount ?? 0;
    final cateName = (item.cateName ?? '').trim();
    final metricLabel = (item.metricLabel ?? '').trim();
    final metricValue = item.metricValue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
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
                    child: CoverImage(url: config.resolveCover(item.cover ?? '')),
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
                            Flexible(
                              child: Container(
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ),
                          if (cateName.isNotEmpty && epCount > 0)
                            const SizedBox(width: 6),
                          if (epCount > 0)
                            Flexible(
                              child: Text(
                                item.isFinished == true
                                    ? '$epCount集 · ${t.desktop.finished}'
                                    : '$epCount集',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
                                ),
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
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
