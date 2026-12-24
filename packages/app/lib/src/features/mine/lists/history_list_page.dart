import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_database/hg_database.dart';

import 'library_list_view.dart';

/// 观看历史（本地 SQLite，匿名可用）
@RoutePage()
class HistoryListPage extends StatelessWidget {
  const HistoryListPage({super.key});

  @override
  Widget build(BuildContext context) => LibraryListView(
    kind: LibraryKind.history,
    streamFactory: (repo) => repo.watchHistory(),
  );
}
