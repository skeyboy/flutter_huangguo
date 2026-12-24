import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_database/hg_database.dart';

import 'library_list_view.dart';

/// 我的收藏（本地 SQLite，匿名可用）
@RoutePage()
class CollectListPage extends StatelessWidget {
  const CollectListPage({super.key});

  @override
  Widget build(BuildContext context) => LibraryListView(
    kind: LibraryKind.collect,
    streamFactory: (repo) => repo.watchCollects(),
  );
}
