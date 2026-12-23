import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_network/hg_network.dart';
import 'package:material_ui/material_ui.dart';

import 'paged_video_grid.dart';

/// 长视频列表页（分页加载，点击进入详情）。
@RoutePage()
class LongVideosPage extends StatefulWidget {
  const LongVideosPage({super.key});

  @override
  State<LongVideosPage> createState() => _LongVideosPageState();
}

class _LongVideosPageState extends State<LongVideosPage> {
  HuangguoRepository get _repo => GetIt.I<HuangguoRepository>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('长视频')),
      body: PagedVideoGrid(fetchPage: (page) => _repo.longVideos(page)),
    );
  }
}
