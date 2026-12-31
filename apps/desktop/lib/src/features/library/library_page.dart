import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../di_access.dart';
import '../../providers/theme_provider.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';

@RoutePage()
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  LibraryKind _kind = LibraryKind.history;

  /// 当前分类对应的查询流；仅在首次构建、切分类或重试时重建，
  /// 避免每次 build 都调用仓库生成新流导致重复订阅与加载态闪烁。
  Stream<List<LibraryItem>>? _stream;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _bindStream();
  }

  void _bindStream() {
    final repo = tryGet<LocalLibraryRepository>();
    _stream = repo == null
        ? null
        : switch (_kind) {
            LibraryKind.history => repo.watchHistory(),
            LibraryKind.collect => repo.watchCollects(),
            LibraryKind.like => repo.watchLikes(),
            LibraryKind.follow => repo.watchFollows(),
          };
  }

  void _selectKind(LibraryKind kind) {
    if (kind == _kind) return;
    setState(() {
      _kind = kind;
      _bindStream();
      _generation++;
    });
  }

  void _retry() {
    setState(() {
      _bindStream();
      _generation++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selected = ref.watch(browseSelectionProvider);
    final config = runtimeConfigOrFallback();
    final labels = <LibraryKind, String>{
      LibraryKind.history: t.desktop.library,
      LibraryKind.collect: t.desktop.collects,
      LibraryKind.like: t.desktop.likes,
      LibraryKind.follow: t.desktop.follows,
    };

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Text(
                  t.desktop.localProfile,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const Spacer(),
                SegmentedButton<LibraryKind>(
                  segments: [
                    for (final entry in labels.entries)
                      ButtonSegment<LibraryKind>(
                        value: entry.key,
                        label: Text(entry.value),
                      ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (next) => _selectKind(next.first),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Expanded(child: _buildBody(t, config, selected)),
        ],
      ),
    );
  }

  Widget _buildBody(
    Translations t,
    HgRuntimeConfig config,
    BrowseSelection? selected,
  ) {
    final stream = _stream;
    if (stream == null) return const EmptyView();
    return StreamBuilder<List<LibraryItem>>(
      key: ValueKey('$_kind-$_generation'),
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorView(message: '${snap.error}', onRetry: _retry);
        }
        if (!snap.hasData) return const LoadingView();
        final items = snap.data!;
        if (items.isEmpty) return const EmptyView();
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 20),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            final isSelected =
                selected is VideoSelection && selected.id == item.targetId;
            final subtitle = [
              if (item.ep > 0) '${t.desktop.episodes} ${item.ep}',
              item.subtitle,
            ].where((s) => s.isNotEmpty).join(' · ');
            return VideoTile(
              title: item.title,
              coverUrl: config.resolveCover(item.cover),
              subtitle: subtitle.isEmpty ? null : subtitle,
              selected: isSelected,
              onTap: () => ref
                  .read(browseSelectionProvider.notifier)
                  .select(VideoSelection(item.targetId)),
              onPlayNow: _kind == LibraryKind.follow
                  ? null
                  : () => context.router.root.push(
                      PlayerRoute(id: item.targetId, ep: 1),
                    ),
              onShowDetail: _kind == LibraryKind.follow
                  ? null
                  : () => ref
                        .read(browseSelectionProvider.notifier)
                        .select(VideoSelection(item.targetId)),
            );
          },
        );
      },
    );
  }
}
