import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../../providers/library_sync.dart';
import '../../../widgets/common.dart';

/// 由页面提供对应的本地 watch 流，避免 build 重建时反复订阅。
typedef LibraryStreamFactory = Stream<List<LibraryItem>> Function(
  LocalLibraryRepository repository,
);

/// 观看历史 / 收藏 / 点赞 / 关注共用的本地列表视图。
class LibraryListView extends StatefulWidget {
  const LibraryListView({
    required this.kind,
    required this.streamFactory,
    super.key,
  });

  final LibraryKind kind;
  final LibraryStreamFactory streamFactory;

  @override
  State<LibraryListView> createState() => _LibraryListViewState();
}

class _LibraryListViewState extends State<LibraryListView> {
  late final Stream<List<LibraryItem>> _stream = widget.streamFactory(
    GetIt.I<LocalLibraryRepository>(),
  );

  Future<void> _onRefresh() async {
    try {
      await GetIt.I<LibrarySyncService>().syncNow();
    } catch (_) {
      // 未登录或同步失败时忽略，继续展示本地数据
    }
  }

  void _open(LibraryItem item) {
    final id = item.targetId.trim();
    if (id.isEmpty || id == '0') return;
    final path = widget.kind == LibraryKind.follow
        ? '/author/$id'
        : '/detail/$id';
    context.router.pushPath(path);
  }

  Future<void> _removeHistory(String targetId) async {
    try {
      await GetIt.I<LocalLibraryRepository>().removeHistory(targetId);
    } catch (_) {
      // 删除失败时保持列表原状
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: StreamBuilder<List<LibraryItem>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const LoadingView();
          final items = snapshot.data!;
          if (items.isEmpty) return _EmptyLibraryView(kind: widget.kind);
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
            itemCount: items.length,
            itemBuilder: (context, index) => _buildItem(context, items[index]),
          );
        },
      ),
    );
  }

  Widget _buildItem(BuildContext context, LibraryItem item) {
    final row = _LibraryRow(
      item: item,
      kind: widget.kind,
      config: GetIt.I<HgRuntimeConfig>(),
      onTap: () => _open(item),
      onDelete: widget.kind == LibraryKind.history
          ? () => _removeHistory(item.targetId)
          : null,
    );
    if (widget.kind != LibraryKind.history) return row;
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('history-${item.targetId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
      ),
      onDismissed: (_) => _removeHistory(item.targetId),
      child: row,
    );
  }
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({
    required this.item,
    required this.kind,
    required this.config,
    required this.onTap,
    this.onDelete,
  });

  final LibraryItem item;
  final LibraryKind kind;
  final HgRuntimeConfig config;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isFollow = kind == LibraryKind.follow;
    final cover = config.resolveCover(item.cover);
    final placeholderColor = _avatarColor(item.avatarColor);
    final title = item.title.trim().isEmpty
        ? (isFollow ? t.myList.author : item.targetId)
        : item.title.trim();
    final sub = item.subtitle.trim().isNotEmpty
        ? item.subtitle.trim()
        : _fallbackSubtitle(t);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: isFollow
                      ? BorderRadius.circular(28)
                      : BorderRadius.circular(8),
                  child: cover.isEmpty
                      ? Container(
                          width: 56,
                          height: isFollow ? 56 : 72,
                          color: placeholderColor,
                          alignment: Alignment.center,
                          child: Text(
                            title.isEmpty ? '?' : title.substring(0, 1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : SizedBox(
                          width: 56,
                          height: isFollow ? 56 : 72,
                          child: CoverImage(
                            url: cover,
                            placeholderColor: placeholderColor,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (item.syncState == 0) _PendingSyncBadge(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (onDelete != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 28,
                              height: 28,
                            ),
                            icon: Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: scheme.onSurfaceVariant,
                            ),
                            onPressed: onDelete,
                          ),
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _fallbackSubtitle(Translations t) => switch (kind) {
    LibraryKind.history =>
      '${t.myList.watchedPrefix}${item.ep}${t.myList.episodeSuffix}',
    LibraryKind.collect || LibraryKind.like =>
      '${item.episodeCount}${t.myList.episodeSuffix}'
          ' · ${t.myList.score} ${item.score.toStringAsFixed(1)}',
    LibraryKind.follow => t.myList.author,
  };
}

class _PendingSyncBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = LocaleSettings.currentLocale == AppLocale.en
        ? 'Pending sync'
        : '待同步';
    final color = Colors.orange.shade700;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10, color: color)),
        ],
      ),
    );
  }
}

class _EmptyLibraryView extends StatelessWidget {
  const _EmptyLibraryView({required this.kind});

  final LibraryKind kind;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            kind == LibraryKind.follow
                ? Icons.person_off_outlined
                : Icons.playlist_play,
            size: 48,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            t.myList.empty,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

Color _avatarColor(String? raw) {
  if (raw != null && raw.startsWith('#') && raw.length == 7) {
    final value = int.tryParse(raw.substring(1), radix: 16);
    if (value != null) return Color(0xFF000000 | value);
  }
  return const Color(0xFF8C8C8C);
}
