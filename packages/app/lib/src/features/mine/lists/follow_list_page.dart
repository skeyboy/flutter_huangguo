import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_database/hg_database.dart';

import 'library_list_view.dart';

/// 我的关注（本地 SQLite，匿名可用）
@RoutePage()
class FollowListPage extends StatelessWidget {
  const FollowListPage({super.key});

  @override
  Widget build(BuildContext context) => LibraryListView(
    kind: LibraryKind.follow,
    streamFactory: (repo) => repo.watchFollows(),
  );
}
