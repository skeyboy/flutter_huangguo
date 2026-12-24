import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/common.dart';
import 'paged_video_grid.dart';

/// 排序筛选页：加载排序方式 Chips，按所选 route 分页展示作品。
@RoutePage()
class SortVideosPage extends StatefulWidget {
  const SortVideosPage({super.key});

  @override
  State<SortVideosPage> createState() => _SortVideosPageState();
}

class _SortVideosPageState extends State<SortVideosPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  List<SortItem> _options = const [];
  String? _route;
  bool _loading = true;
  String? _error;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final options = await _repo.sortOptions();
      if (!mounted || gen != _gen) return;
      final usable = options
          .where((item) => item.route.trim().isNotEmpty)
          .toList(growable: false);
      setState(() {
        _options = usable;
        _route = usable.isEmpty ? null : usable.first.route;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('排序筛选')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingView();
    if (_error != null) {
      return ErrorView(message: _error, onRetry: _loadOptions);
    }
    final route = _route;
    if (_options.isEmpty || route == null) {
      return const EmptyView();
    }
    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            itemCount: _options.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final item = _options[i];
              final name = item.name.trim().isEmpty ? item.route : item.name;
              return FilterPill(
                label: name,
                selected: item.route == route,
                onTap: () {
                  if (item.route == route) return;
                  setState(() => _route = item.route);
                },
              );
            },
          ),
        ),
        Expanded(
          child: PagedVideoGrid(
            key: ValueKey(route),
            fetchPage: (page) => _repo.sortVideos(route, page),
          ),
        ),
      ],
    );
  }
}
