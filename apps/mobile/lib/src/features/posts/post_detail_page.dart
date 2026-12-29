import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';

import '../../providers/detail_providers.dart';
import '../../router/app_router.dart';
import '../../widgets/common.dart';
import '../../widgets/comment_sheet.dart';
import '../../widgets/interaction_bar.dart';
import 'post_content.dart';

/// 图文详情页：封面、标题、作者、标签、互动条与富文本正文（含图片）。
@RoutePage()
class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({super.key, @PathParam('id') required this.id});

  final String id;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  void _refresh() => ref.invalidate(postDetailProvider(widget.id));

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    final asyncDetail = ref.watch(postDetailProvider(widget.id));
    final title = asyncDetail.asData?.value.title.trim() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(title.isEmpty ? t.discover.posts : title),
      ),
      body: asyncDetail.when(
        loading: () => const LoadingView(),
        error: (e, _) {
          debugPrint('PostDetail load failed: $e');
          return ErrorView(message: t.common.error, onRetry: _refresh);
        },
        data: (detail) => _buildBody(context, detail, config, t),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PostDetail detail,
    HgRuntimeConfig config,
    Translations t,
  ) {
    final blocks = parsePostContent(detail.content ?? '');
    final title = detail.title.trim();
    final cover = config.resolveCover(detail.cover ?? '');
    final gallery = extractPostGalleryUrls(
      cover: cover,
      content: detail.content,
      config: config,
    );
    if (title.isEmpty && blocks.isEmpty && cover.isEmpty) {
      return Center(child: Text(t.posts.empty));
    }

    final scheme = Theme.of(context).colorScheme;
    final tags = (detail.tags ?? const <String>[])
        .where((tag) => tag.trim().isNotEmpty)
        .toList();
    final authorName = (detail.authorName ?? '').trim();
    final authorAvatar = config.resolveCover(detail.authorAvatar ?? '');
    final hot = detail.hot ?? 0;
    final media = MediaQuery.of(context);
    final imageCacheWidth = (media.size.width * media.devicePixelRatio).round();
    final authorId = detail.authorId;

    return RefreshIndicator(
      onRefresh: () async => _refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 36),
        children: [
          if (cover.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: GestureDetector(
                onTap: gallery.isEmpty
                    ? null
                    : () => showPostImageViewer(
                          context,
                          urls: gallery,
                          config: config,
                        ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: CoverImage(
                      url: cover,
                      memCacheWidth: imageCacheWidth,
                      useOldImageOnUrlChange: false,
                    ),
                  ),
                ),
              ),
            ),
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  height: 1.35,
                ),
              ),
            ),
          if (authorName.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: InkWell(
                onTap: authorId == null || authorId <= 0
                    ? null
                    : () => context.router.pushPath('/author/$authorId'),
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  children: [
                    ClipOval(
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: authorAvatar.isEmpty
                            ? Container(
                                color: scheme.surfaceContainerHighest,
                                child: Icon(
                                  Icons.person_outline,
                                  size: 18,
                                  color: scheme.onSurfaceVariant,
                                ),
                              )
                            : CoverImage(
                                url: authorAvatar,
                                memCacheWidth: 96,
                                memCacheHeight: 96,
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        authorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (authorId != null && authorId > 0)
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: tags
                    .map(
                      (tag) => InkWell(
                        onTap: () {
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                            SnackBar(
                              content: Text(t.posts.tagHint),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                          context.router.push(TagVideosRoute(tag: tag));
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Expanded(
                  child: InteractionBar(
                    target: InteractionTarget.post,
                    videoId: detail.id,
                    initialLiked: detail.liked ?? false,
                    initialCollected: detail.collected ?? false,
                    likeCount: detail.like,
                    collectCount: detail.collect,
                    showRating: false,
                    onCommentTap: () => showCommentSheet(
                      context,
                      videoId: detail.id,
                      target: InteractionTarget.post,
                    ),
                  ),
                ),
                if (hot > 0)
                  _StatItem(
                    icon: Icons.local_fire_department_outlined,
                    label: formatCompactCount(context, hot),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: scheme.outlineVariant,
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: blocks.isEmpty
                ? Text(
                    t.posts.empty,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  )
                : PostContentWidget(
                    content: detail.content ?? '',
                    config: config,
                    maxImageWidth: imageCacheWidth,
                    galleryUrls: gallery,
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}
