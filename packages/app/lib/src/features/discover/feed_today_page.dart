import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import 'paged_video_grid.dart';

/// 今日推荐信息流页（分页加载，点击进入详情）。
@RoutePage()
class FeedTodayPage extends StatefulWidget {
  const FeedTodayPage({super.key});

  @override
  State<FeedTodayPage> createState() => _FeedTodayPageState();
}

class _FeedTodayPageState extends State<FeedTodayPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('今日推荐')),
      body: PagedVideoGrid(fetchPage: (page) => _repo.feedToday(page)),
    );
  }
}
