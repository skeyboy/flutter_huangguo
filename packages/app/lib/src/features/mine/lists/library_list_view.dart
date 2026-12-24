import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';

import '../../../providers/home_providers.dart';
import '../../../providers/library_sync.dart';
import '../../../widgets/common.dart';

/// 由页面提供对应的本地 watch 流，避免 build 重建时反复订阅。
typedef LibraryStreamFactory = Stream<List<LibraryItem>> Function(
  LocalLibraryRepository repository,
);

/// 观看历史 / 收藏 / 点赞 / 关注共用的本地列表视图。
class LibraryListView extends StatelessWidget {
  const LibraryListView({
    required this.kind,
    required this.streamFactory,
    super.key,
  });

  final LibraryKind kind;
  final LibraryStreamFactory streamFactory;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: syncLibraryNow,
    child: CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        LibraryListSliver(kind: kind, streamFactory: streamFactory),
      ],
    ),
  );

  static Future<void> syncLibraryNow() async {
    try {
      await GetIt.I<LibrarySyncService>().syncNow();
    } catch (_) {
      // 未登录或同步失败时忽略，继续展示本地数据
    }
  }
}

/// 与 [LibraryListView] 共用筛选条与卡片网格的 sliver 版本，供「我的」页单一 CustomScrollView 使用。
class LibraryListSliver extends ConsumerStatefulWidget {
  const LibraryListSliver({
    required this.kind,
    required this.streamFactory,
    super.key,
  });

  final LibraryKind kind;
  final LibraryStreamFactory streamFactory;

  @override
  ConsumerState<LibraryListSliver> createState() => _LibraryListSliverState();
}

class _LibraryListSliverState extends ConsumerState<LibraryListSliver> {
  static const String _all = 'all';
  static const String _finished = 'finished';
  static const String _unfinished = 'unfinished';
  static const String _categoryPrefix = 'cat:';
  static const String _tagPrefix = 'tag:';

  late final Stream<List<LibraryItem>> _stream = widget.streamFactory(
    GetIt.I<LocalLibraryRepository>(),
  );
  String _filterKey = _all;

  @override
  void didUpdateWidget(covariant LibraryListSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _filterKey = _all;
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

  /// 分类 / 内容标签筛选选项（从当前列表数据聚合去重）。
  List<_FilterOption> _filterOptions(
    Translations t,
    List<LibraryItem> items,
    Map<String, String> categoryNames,
  ) {
    if (widget.kind == LibraryKind.history) {
      return [
        _FilterOption(_all, t.myList.all),
        _FilterOption(_finished, t.myList.finished),
        _FilterOption(_unfinished, t.myList.unfinished),
      ];
    }
    if (widget.kind == LibraryKind.follow) return const [];
    final options = <_FilterOption>[_FilterOption(_all, t.myList.all)];
    final seen = <String>{_all};
    for (final item in items) {
      final cat = item.category.trim();
      if (cat.isNotEmpty) {
        final key = '$_categoryPrefix$cat';
        if (seen.add(key)) {
          options.add(
            _FilterOption(key, categoryNames[cat] ?? cat),
          );
        }
      }
      for (final tag in item.tags) {
        final value = tag.trim();
        if (value.isEmpty) continue;
        final key = '$_tagPrefix$value';
        if (seen.add(key)) options.add(_FilterOption(key, value));
      }
    }
    return options;
  }

  List<LibraryItem> _applyFilter(List<LibraryItem> items, String key) {
    switch (key) {
      case _finished:
        return items.where((e) => e.finished).toList(growable: false);
      case _unfinished:
        return items.where((e) => !e.finished).toList(growable: false);
    }
    if (key.startsWith(_categoryPrefix)) {
      final cat = key.substring(_categoryPrefix.length);
      return items.where((e) => e.category == cat).toList(growable: false);
    }
    if (key.startsWith(_tagPrefix)) {
      final tag = key.substring(_tagPrefix.length);
      return items
          .where((e) => e.tags.contains(tag))
          .toList(growable: false);
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);
    final categoryNames = <String, String>{
      for (final category in categoriesAsync.value ?? const <CategoryItem>[])
        category.id: category.name,
    };
    return StreamBuilder<List<LibraryItem>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SliverFillRemaining(child: LoadingView());
        }
        final items = snapshot.data!;
        final options = _filterOptions(t, items, categoryNames);
        final effectiveKey = options.any((o) => o.key == _filterKey)
            ? _filterKey
            : _all;
        final visible = _applyFilter(items, effectiveKey);
        final slivers = <Widget>[
          if (options.length > 1)
            SliverToBoxAdapter(
              child: _LibraryFilterBar(
                options: options,
                selectedKey: effectiveKey,
                onSelected: (key) => setState(() => _filterKey = key),
              ),
            ),
          if (visible.isEmpty)
            SliverFillRemaining(
              child: _EmptyLibraryView(kind: widget.kind),
            )
          else
            _buildGrid(context, visible, categoryNames),
        ];
        return SliverMainAxisGroup(slivers: slivers);
      },
    );
  }

  Widget _buildGrid(
    BuildContext context,
    List<LibraryItem> items,
    Map<String, String> categoryNames,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: crossAxisCount >= 3 ? 0.55 : 0.54,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = items[index];
            return _LibraryCard(
              item: item,
              kind: widget.kind,
              config: GetIt.I<HgRuntimeConfig>(),
              categoryLabel: categoryNames[item.category] ?? item.category,
              onTap: () => _open(item),
              onDelete: widget.kind == LibraryKind.history
                  ? () => _removeHistory(item.targetId)
                  : null,
            );
          },
          childCount: items.length,
        ),
      ),
    );
  }
}

class _FilterOption {
  const _FilterOption(this.key, this.label);

  final String key;
  final String label;
}

/// 顶部横向滚动的单选过滤标签。
class _LibraryFilterBar extends StatelessWidget {
  const _LibraryFilterBar({
    required this.options,
    required this.selectedKey,
    required this.onSelected,
  });

  final List<_FilterOption> options;
  final String selectedKey;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = options[index];
          return ChoiceChip(
            visualDensity: VisualDensity.compact,
            showCheckmark: false,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            selected: selectedKey == option.key,
            label: Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selectedKey == option.key
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
            selectedColor: scheme.primaryContainer,
            onSelected: (_) => onSelected(option.key),
          );
        },
      ),
    );
  }
}

/// 个人库卡片：视频为 3:4 封面 + 标题/副标题，关注为圆形头像 + 昵称/签名。
class _LibraryCard extends StatelessWidget {
  const _LibraryCard({
    required this.item,
    required this.kind,
    required this.config,
    required this.categoryLabel,
    required this.onTap,
    this.onDelete,
  });

  final LibraryItem item;
  final LibraryKind kind;
  final HgRuntimeConfig config;
  final String categoryLabel;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return kind == LibraryKind.follow
        ? _buildFollowCard(context)
        : _buildVideoCard(context);
  }

  Widget _buildVideoCard(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cover = config.resolveCover(item.cover);
    final placeholderColor = _avatarColor(item.avatarColor);
    final title = item.title.trim().isEmpty ? item.targetId : item.title.trim();
    final badge = kind == LibraryKind.history
        ? (item.finished
              ? t.myList.finished
              : '${t.myList.watchedPrefix}${item.ep}${t.myList.episodeSuffix}')
        : (item.episodeCount > 0 ? '${item.episodeCount}${t.myList.episodeSuffix}' : '');
    final meta = _buildMeta(t);

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                    child: cover.isEmpty
                        ? Container(
                            color: placeholderColor,
                            alignment: Alignment.center,
                            child: Text(
                              title.isEmpty ? '?' : title.substring(0, 1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        : CoverImage(
                            url: cover,
                            fit: BoxFit.cover,
                            placeholderColor: placeholderColor,
                          ),
                  ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x55000000),
                          Color(0x00000000),
                          Color(0x00000000),
                          Color(0x99000000),
                        ],
                        stops: [0.0, 0.3, 0.65, 1.0],
                      ),
                    ),
                  ),
                ),
                if (badge.isNotEmpty)
                  Positioned(
                    left: 7,
                    bottom: 7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: item.finished && kind == LibraryKind.history
                            ? scheme.primary.withValues(alpha: 0.86)
                            : Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.finished && kind == LibraryKind.history) ...[
                            const Icon(
                              Icons.check_circle_outline,
                              size: 11,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  right: 6,
                  top: 6,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.syncState == 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: const BoxDecoration(
                                  color: Colors.orangeAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                t.myList.pendingSync,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (onDelete != null)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 26,
                            height: 26,
                          ),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Colors.white,
                          ),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).deleteButtonTooltip,
                          onPressed: onDelete,
                        ),
                    ],
                  ),
                ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildMeta(Translations t) {
    final parts = <String>[];
    if (categoryLabel.isNotEmpty) parts.add(categoryLabel);
    if (item.tags.isNotEmpty) parts.add(item.tags.take(2).join(' · '));
    if (parts.isEmpty) {
      if (item.episodeCount > 0) {
        parts.add('${item.episodeCount}${t.myList.episodeSuffix}');
      }
      if (item.score > 0) parts.add('${t.myList.score} ${item.score.toStringAsFixed(1)}');
    }
    return parts.join(' · ');
  }

  Widget _buildFollowCard(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cover = config.resolveCover(item.cover);
    final placeholderColor = _avatarColor(item.avatarColor);
    final title = item.title.trim().isEmpty
        ? (t.myList.author)
        : item.title.trim();
    final sub = item.subtitle.trim();
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipOval(
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: cover.isEmpty
                      ? Container(
                          color: placeholderColor,
                          alignment: Alignment.center,
                          child: Text(
                            title.isEmpty ? '?' : title.substring(0, 1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : CoverImage(
                          url: cover,
                          fit: BoxFit.cover,
                          placeholderColor: placeholderColor,
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (item.syncState == 0) ...[
                const SizedBox(height: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.orangeAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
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
