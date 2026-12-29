import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../discover/paged_video_grid.dart';

/// 顶部筛选：中文名与分类 route 的映射（原创走独立接口）
class _DramaFilter {
  const _DramaFilter(this.label, this.route);

  final String label;
  final String route;
}

const _filters = [
  _DramaFilter('短剧', 'ai-duanju'),
  _DramaFilter('漫剧', 'ai-manju'),
  _DramaFilter('原创', 'origin'),
];

/// 短剧：顶部筛选 Chips + 3 列分页作品网格（主壳嵌套 Tab 路由 `DramaRoute`）
@RoutePage()
class DramaPage extends StatefulWidget {
  const DramaPage({super.key});

  @override
  State<DramaPage> createState() => _DramaPageState();
}

class _DramaPageState extends State<DramaPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  int _selected = 0;
  int? _total;

  Future<Paged<VideoCard>> _fetch(String route, int page) {
    if (route == 'origin') {
      return _repo.originalVideos(page);
    }
    return _repo.categoryVideos(route, page);
  }

  void _onTotal(int total) {
    if (!mounted || total <= 0 || _total == total) return;
    setState(() => _total = total);
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final current = _filters[_selected];
    return Scaffold(
      appBar: AppBar(
        title: Text(t.nav.drama),
        actions: [
          IconButton(
            tooltip: t.search.result,
            icon: const Icon(Icons.search),
            onPressed: () => context.router.pushPath('/search'),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final filter = _filters[i];
                return ChoiceChip(
                  label: Text(filter.label),
                  selected: i == _selected,
                  onSelected: (_) {
                    if (i == _selected) return;
                    setState(() {
                      _selected = i;
                      _total = null;
                    });
                  },
                );
              },
            ),
          ),
          if (_total != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '共 $_total 部',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ),
            ),
          Expanded(
            child: PagedVideoGrid(
              key: ValueKey(current.route),
              fetchPage: (page) => _fetch(current.route, page),
              onTotal: _onTotal,
            ),
          ),
        ],
      ),
    );
  }
}
