import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';

import '../../router/app_router.dart';
import '../../widgets/common.dart';

/// 图文详情页：封面、标题、作者、标签、正文与点赞/收藏数（仅展示）。
@RoutePage()
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, @PathParam('id') required this.id});

  final String id;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  PostDetail? _detail;
  bool _loading = true;
  String? _error;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PostDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _load();
    }
  }

  Future<void> _load() async {
    final seq = ++_seq;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await GetIt.I<HuangguoRepository>().postDetail(widget.id);
      if (!mounted || seq != _seq) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final config = GetIt.I<HgRuntimeConfig>();
    return Scaffold(
      appBar: AppBar(title: Text(t.discover.posts)),
      body: _buildBody(t, config),
    );
  }

  Widget _buildBody(Translations t, HgRuntimeConfig config) {
    if (_loading) {
      return const LoadingView();
    }
    if (_error != null) {
      return ErrorView(message: _error, onRetry: _load);
    }
    final detail = _detail;
    if (detail == null) {
      return const EmptyView();
    }
    final content = _stripHtml(detail.content ?? '');
    final title = detail.title.trim();
    if (title.isEmpty && content.isEmpty && (detail.cover ?? '').trim().isEmpty) {
      return const EmptyView();
    }

    final scheme = Theme.of(context).colorScheme;
    final cover = config.resolveCover(detail.cover ?? '');
    final tags = detail.tags ?? const <String>[];
    final authorName = (detail.authorName ?? '').trim();
    final authorAvatar = config.resolveCover(detail.authorAvatar ?? '');
    final like = detail.like ?? 0;
    final collect = detail.collect ?? 0;
    final hot = detail.hot ?? 0;

    return ListView(
      padding: const EdgeInsets.only(bottom: 36),
      children: [
        if (cover.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: CoverImage(url: cover),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Text(
            title.isEmpty ? detail.id : title,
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
                        : CoverImage(url: authorAvatar),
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
              ],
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
                      onTap: () => context.router.push(TagVideosRoute(tag: tag)),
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
        if (like > 0 || collect > 0 || hot > 0) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (like > 0)
                  _StatItem(
                    icon: Icons.favorite_border,
                    label: _formatCount(like),
                  ),
                if (collect > 0)
                  _StatItem(
                    icon: Icons.bookmark_border,
                    label: _formatCount(collect),
                  ),
                if (hot > 0)
                  _StatItem(
                    icon: Icons.local_fire_department_outlined,
                    label: _formatCount(hot),
                  ),
              ],
            ),
          ),
        ],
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
          child: content.isEmpty
              ? Text(
                  t.common.empty,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                )
              : Text(
                  content,
                  style: const TextStyle(fontSize: 15, height: 1.75),
                ),
        ),
      ],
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
      padding: const EdgeInsets.only(right: 18),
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

String _formatCount(int value) {
  if (value >= 100000000) return '${(value / 100000000).toStringAsFixed(1)}亿';
  if (value >= 10000) return '${(value / 10000).toStringAsFixed(1)}万';
  return '$value';
}

/// 简单去除 HTML 标签并解码常见实体（不引入额外依赖）。
String _stripHtml(String raw) {
  if (raw.trim().isEmpty) return '';
  var s = raw;
  s = s.replaceAll(
    RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false),
    '\n',
  );
  s = s.replaceAll(
    RegExp(
      r'</\s*(p|div|h[1-6]|li|tr|section|blockquote)\s*>',
      caseSensitive: false,
    ),
    '\n',
  );
  s = s.replaceAll(RegExp(r'<[^>]*>'), '');
  s = _unescapeHtml(s);
  s = s.replaceAll(RegExp(r'[ \t]+\n'), '\n');
  s = s.replaceAll(RegExp(r'\n[ \t]+'), '\n');
  s = s.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return s.trim();
}

String _unescapeHtml(String input) {
  const named = <String, String>{
    '&nbsp;': ' ',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&apos;': "'",
    '&#39;': "'",
    '&ldquo;': '\u201C',
    '&rdquo;': '\u201D',
    '&lsquo;': '\u2018',
    '&rsquo;': '\u2019',
    '&hellip;': '\u2026',
    '&mdash;': '\u2014',
    '&ndash;': '\u2013',
    '&middot;': '\u00B7',
  };
  var out = input;
  named.forEach((key, value) {
    out = out.replaceAll(key, value);
  });
  out = out.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
    final code = int.tryParse(m.group(1)!, radix: 16);
    return code == null ? m.group(0)! : String.fromCharCode(code);
  });
  out = out.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final code = int.tryParse(m.group(1)!);
    return code == null ? m.group(0)! : String.fromCharCode(code);
  });
  return out.replaceAll('&amp;', '&');
}
