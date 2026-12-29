import 'package:auto_route/auto_route.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../widgets/common.dart';

/// 图文正文的块级节点：段落（含内联样式/链接）或图片。
sealed class PostContentBlock {
  const PostContentBlock();
}

class PostParagraphBlock extends PostContentBlock {
  const PostParagraphBlock(this.spans, {this.headingLevel = 0});

  final List<PostSpan> spans;

  /// 0 表示普通段落；1-6 对应 h1-h6
  final int headingLevel;

  String get plainText => spans.map((s) => s.text).join();
}

class PostImageBlock extends PostContentBlock {
  const PostImageBlock(this.url, {this.alt});

  final String url;
  final String? alt;
}

class PostSpan {
  const PostSpan(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.href,
  });

  final String text;
  final bool bold;
  final bool italic;
  final String? href;
}

/// 轻量 HTML 正文解析器（不引入额外依赖）：
/// - 保留段落 / 换行 / 标题 / 列表 / 加粗 / 斜体 / 链接
/// - 提取 `<img src>` 作为独立图片块，供客户端走加密 CDN 解密渲染
/// - 解码常见 HTML 实体，并对非法码点保持原样
List<PostContentBlock> parsePostContent(String raw) {
  if (raw.trim().isEmpty) return const [];

  final blocks = <PostContentBlock>[];
  final spans = <PostSpan>[];
  final hrefStack = <String?>[];
  var boldDepth = 0;
  var italicDepth = 0;
  var headingLevel = 0;
  var listPrefix = '';

  void flush() {
    final text = spans.map((s) => s.text).join().trim();
    if (text.isNotEmpty) {
      final merged = <PostSpan>[];
      for (final span in spans) {
        if (span.text.isEmpty) continue;
        final last = merged.isEmpty ? null : merged.last;
        if (last != null &&
            last.bold == span.bold &&
            last.italic == span.italic &&
            last.href == span.href) {
          merged[merged.length - 1] = PostSpan(
            last.text + span.text,
            bold: last.bold,
            italic: last.italic,
            href: last.href,
          );
        } else {
          merged.add(span);
        }
      }
      final body = listPrefix.isNotEmpty
          ? [
              PostSpan(listPrefix),
              ...merged,
            ]
          : merged;
      blocks.add(
        PostParagraphBlock(body, headingLevel: listPrefix.isEmpty ? headingLevel : 0),
      );
    }
    spans.clear();
    headingLevel = 0;
    listPrefix = '';
  }

  void addText(String text) {
    if (text.isEmpty) return;
    spans.add(
      PostSpan(
        unescapeHtml(text),
        bold: boldDepth > 0,
        italic: italicDepth > 0,
        href: hrefStack.isEmpty ? null : hrefStack.last,
      ),
    );
  }

  const blockTags = <String>{
    'p',
    'div',
    'section',
    'article',
    'header',
    'footer',
    'li',
    'ul',
    'ol',
    'tr',
    'blockquote',
    'pre',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'hr',
    'table',
    'figure',
    'figcaption',
  };
  const headingTags = <String, int>{
    'h1': 1,
    'h2': 2,
    'h3': 3,
    'h4': 4,
    'h5': 5,
    'h6': 6,
  };
  const ignoredTags = <String>{
    'script',
    'style',
    'head',
    'meta',
    'link',
    'title',
    'noscript',
    'iframe',
  };

  var ignoreDepth = 0;
  final token = RegExp(r'<(/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*?)>|([^<]+)');
  for (final m in token.allMatches(raw)) {
    if (m.group(4) case final text?) {
      if (ignoreDepth == 0) addText(text);
      continue;
    }
    final closing = m.group(1) == '/';
    final tag = m.group(2)!.toLowerCase();
    final attrs = m.group(3) ?? '';

    if (ignoredTags.contains(tag)) {
      if (closing) {
        if (ignoreDepth > 0) ignoreDepth--;
      } else if (!closing) {
        ignoreDepth++;
      }
      continue;
    }
    if (ignoreDepth > 0) continue;

    if (tag == 'img' && !closing) {
      flush();
      final src = _imageSrcOf(attrs);
      if (src.isNotEmpty) {
        blocks.add(PostImageBlock(src, alt: _attr(attrs, 'alt')));
      }
      continue;
    }
    if (tag == 'br' && !closing) {
      addText('\n');
      continue;
    }
    if (tag == 'hr' && !closing) {
      flush();
      continue;
    }
    if (tag == 'a') {
      if (closing) {
        if (hrefStack.isNotEmpty) hrefStack.removeLast();
      } else {
        hrefStack.add(_attr(attrs, 'href'));
      }
      continue;
    }
    if (tag == 'b' || tag == 'strong') {
      boldDepth = (boldDepth + (closing ? -1 : 1)).clamp(0, 8);
      continue;
    }
    if (tag == 'i' || tag == 'em') {
      italicDepth = (italicDepth + (closing ? -1 : 1)).clamp(0, 8);
      continue;
    }
    if (blockTags.contains(tag)) {
      flush();
      if (!closing) {
        headingLevel = headingTags[tag] ?? 0;
        if (tag == 'li') listPrefix = '• ';
      }
    }
  }
  flush();

  // 极端脏 HTML（如未闭合标签）导致无块时，退化为纯文本，避免整篇正文丢失
  if (blocks.isEmpty) {
    final plain = stripPostHtml(raw);
    if (plain.isNotEmpty) {
      return [PostParagraphBlock([PostSpan(plain)])];
    }
  }
  return blocks;
}

String? _attr(String attrs, String name) {
  final pattern = r'\b' +
      name +
      r'\s*=\s*(?:"([^"]*)"|' +
      "'([^']*)'" +
      r'|([^\s>]+))';
  final m = RegExp(pattern, caseSensitive: false).firstMatch(attrs);
  if (m == null) return null;
  return m.group(1) ?? m.group(2) ?? m.group(3);
}

/// 懒加载图片属性（真实地址优先于占位 `src`）。
const List<String> _lazyImageAttrs = [
  'data-src',
  'data-original',
  'data-lazy-src',
  'data-actualsrc',
  'data-url',
];

/// 从 `<img>` 属性取真实图片地址：站点正文图片懒加载，`src` 常是占位图，
/// 真实地址在 `data-src` / `data-original` 等属性中；最后才回退非占位 `src`。
String _imageSrcOf(String attrs) {
  for (final name in _lazyImageAttrs) {
    final v = (_attr(attrs, name) ?? '').trim();
    if (v.isNotEmpty && !_isPlaceholderImage(v)) return unescapeHtml(v);
  }
  for (final name in const ['data-srcset', 'srcset']) {
    final raw = (_attr(attrs, name) ?? '').trim();
    if (raw.isEmpty) continue;
    final candidate = raw.split(',').first.trim().split(RegExp(r'\s+')).first;
    if (candidate.isNotEmpty && !_isPlaceholderImage(candidate)) {
      return unescapeHtml(candidate);
    }
  }
  final src = (_attr(attrs, 'src') ?? '').trim();
  if (src.isEmpty || _isPlaceholderImage(src)) return '';
  return unescapeHtml(src);
}

/// 判断是否为站内占位图（如 `/static/web/images/cover-placeholder.png`）。
bool _isPlaceholderImage(String url) {
  final s = url.trim().toLowerCase();
  if (s.isEmpty) return true;
  if (s.startsWith('data:') || s.startsWith('javascript:') || s.startsWith('about:')) {
    return true;
  }
  final path = s.split('?').first;
  const markers = [
    'placeholder',
    '/blank.',
    'spacer.',
    'transparent.',
    'lazyload.',
    'loading.',
  ];
  return markers.any(path.contains);
}

/// 解析图文正文图片的最终请求地址：
/// - `https/http` 绝对地址原样使用（真实图片域名由接口返回，不再套用封面 CDN）；
/// - `//` 协议相对补 `https:`；
/// - 其余相对路径补站点 `baseUrl`。
String resolvePostImageUrl(String raw, HgRuntimeConfig config) {
  var s = raw.trim();
  if (s.isEmpty) return '';
  while (s.contains('&amp;')) {
    s = s.replaceAll('&amp;', '&');
  }
  if (s.startsWith('//')) return 'https:$s';
  final lower = s.toLowerCase();
  if (lower.startsWith('http://') || lower.startsWith('https://')) return s;
  if (s.startsWith('/')) return '${config.baseUrl}$s';
  return '${config.baseUrl}/$s';
}

/// 提取图文可浏览的全部图片：封面（已解析的可选 [cover]）在前，随后是正文图片，
/// 按首次出现顺序去重，供图片浏览模式左右滑动查看。
List<String> extractPostGalleryUrls({
  String? cover,
  String? content,
  required HgRuntimeConfig config,
}) {
  final urls = <String>[];
  void add(String resolved) {
    if (resolved.isNotEmpty && !urls.contains(resolved)) urls.add(resolved);
  }

  add((cover ?? '').trim());
  for (final block in parsePostContent(content ?? '')) {
    if (block is PostImageBlock) {
      add(resolvePostImageUrl(block.url, config));
    }
  }
  return urls;
}

/// 纯文本兜底：去标签并解码实体（用于空态判定与脏 HTML 回退）。
String stripPostHtml(String raw) {
  if (raw.trim().isEmpty) return '';
  var s = raw;
  s = s.replaceAll(RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false), '\n');
  s = s.replaceAll(
    RegExp(
      r'</\s*(p|div|h[1-6]|li|tr|section|blockquote)\s*>',
      caseSensitive: false,
    ),
    '\n',
  );
  s = s.replaceAll(RegExp(r'<[^>]*>'), '');
  s = unescapeHtml(s);
  s = s.replaceAll(RegExp(r'[ \t]+\n'), '\n');
  s = s.replaceAll(RegExp(r'\n[ \t]+'), '\n');
  s = s.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return s.trim();
}

/// 解码常见 HTML 实体；数值实体校验 Unicode 码点范围，非法值保留原文。
String unescapeHtml(String input) {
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
  String decodeCode(int? code, String original) {
    if (code == null || code < 0 || code > 0x10FFFF) return original;
    if (code >= 0xD800 && code <= 0xDFFF) return original;
    return String.fromCharCode(code);
  }

  out = out.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (m) {
    return decodeCode(int.tryParse(m.group(1)!, radix: 16), m.group(0)!);
  });
  out = out.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    return decodeCode(int.tryParse(m.group(1)!), m.group(0)!);
  });
  return out.replaceAll('&amp;', '&');
}

/// 图文正文渲染：按块展示段落与图片，图片可点击查看大图。
class PostContentWidget extends StatefulWidget {
  const PostContentWidget({
    super.key,
    required this.content,
    required this.config,
    this.maxImageWidth,
    this.galleryUrls,
  });

  final String content;
  final HgRuntimeConfig config;
  final int? maxImageWidth;

  /// 图片浏览模式的完整图集（封面 + 正文图片，已解析）；不传则只提取正文图片。
  final List<String>? galleryUrls;

  @override
  State<PostContentWidget> createState() => _PostContentWidgetState();
}

class _PostContentWidgetState extends State<PostContentWidget> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  void _openLink(BuildContext context, String href) {
    final url = href.trim();
    if (url.isEmpty) return;
    if (url.startsWith('/')) {
      context.router.pushPath(url);
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      Clipboard.setData(ClipboardData(text: url));
      final t = Translations.of(context);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(t.posts.linkCopied), duration: const Duration(seconds: 2)),
      );
    }
  }

  void _openImage(BuildContext context, String resolvedUrl) {
    final gallery = widget.galleryUrls ??
        extractPostGalleryUrls(
          cover: '',
          content: widget.content,
          config: widget.config,
        );
    if (gallery.isEmpty) return;
    final index = gallery.indexOf(resolvedUrl);
    showPostImageViewer(
      context,
      urls: gallery,
      initialIndex: index < 0 ? 0 : index,
      config: widget.config,
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocks = parsePostContent(widget.content);
    if (blocks.isEmpty) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final baseStyle = TextStyle(
      fontSize: 15,
      height: 1.75,
      color: scheme.onSurface,
    );
    final width = (widget.maxImageWidth ?? 1080).clamp(320, 1440).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final block in blocks)
          switch (block) {
            PostParagraphBlock(:final spans, :final headingLevel) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildParagraph(spans, headingLevel, baseStyle, scheme),
              ),
            PostImageBlock(:final url, :final alt) => _buildImage(
                context,
                url,
                alt,
                scheme,
                width,
              ),
          },
      ],
    );
  }

  Widget _buildImage(
    BuildContext context,
    String rawUrl,
    String? alt,
    ColorScheme scheme,
    int width,
  ) {
    final url = resolvePostImageUrl(rawUrl, widget.config);
    if (url.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        label: alt ?? '',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: GestureDetector(
            onTap: () => _openImage(context, url),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: CoverImage(
                url: url,
                fit: BoxFit.contain,
                memCacheWidth: width,
                useOldImageOnUrlChange: false,
                placeholderColor: scheme.surfaceContainerHighest,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParagraph(
    List<PostSpan> spans,
    int headingLevel,
    TextStyle baseStyle,
    ColorScheme scheme,
  ) {
    final style = headingLevel > 0
        ? baseStyle.copyWith(
            fontSize: 20 - headingLevel * 1.2,
            fontWeight: FontWeight.w700,
            height: 1.4,
          )
        : baseStyle;
    final children = <InlineSpan>[];
    for (final span in spans) {
      final effective = style.copyWith(
        fontWeight: span.bold ? FontWeight.w700 : null,
        fontStyle: span.italic ? FontStyle.italic : null,
        color: span.href != null ? scheme.primary : null,
        decoration: span.href != null ? TextDecoration.underline : null,
      );
      if (span.href != null) {
        final recognizer = TapGestureRecognizer()
          ..onTap = () => _openLink(context, span.href!);
        _recognizers.add(recognizer);
        children.add(
          TextSpan(text: span.text, style: effective, recognizer: recognizer),
        );
      } else {
        children.add(TextSpan(text: span.text, style: effective));
      }
    }
    return RichText(text: TextSpan(children: children));
  }
}

/// 打开图文图片浏览模式：全部图片组成画廊，左右滑动切换、双指缩放查看。
void showPostImageViewer(
  BuildContext context, {
  required List<String> urls,
  required HgRuntimeConfig config,
  int initialIndex = 0,
}) {
  if (urls.isEmpty) return;
  Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => _PostImageViewer(
        urls: urls,
        config: config,
        initialIndex: initialIndex,
      ),
    ),
  );
}

class _PostImageViewer extends StatefulWidget {
  const _PostImageViewer({
    required this.urls,
    required this.config,
    required this.initialIndex,
  });

  final List<String> urls;
  final HgRuntimeConfig config;
  final int initialIndex;

  @override
  State<_PostImageViewer> createState() => _PostImageViewerState();
}

class _PostImageViewerState extends State<_PostImageViewer> {
  late final PageController _controller;
  late int _index;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.urls.length - 1).toInt();
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onZoomChanged(bool zoomed) {
    if (_zoomed == zoomed) return;
    setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final decodeWidth =
        (media.size.width * media.devicePixelRatio).round().clamp(320, 2400).toInt();

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(
          '${_index + 1} / ${widget.urls.length}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            shadows: [Shadow(offset: Offset(0, 1), blurRadius: 4)],
          ),
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        physics: _zoomed
            ? const NeverScrollableScrollPhysics()
            : const PageScrollPhysics(),
        itemCount: widget.urls.length,
        onPageChanged: (i) => setState(() {
          _index = i;
          _zoomed = false;
        }),
        itemBuilder: (context, i) => _ZoomablePostImage(
          url: widget.urls[i],
          memCacheWidth: decodeWidth,
          onZoomChanged: _onZoomChanged,
        ),
      ),
    );
  }
}

/// 单张可缩放图片：未放大时横向滑动交给 PageView 翻页，放大后可拖动查看细节。
class _ZoomablePostImage extends StatefulWidget {
  const _ZoomablePostImage({
    required this.url,
    required this.memCacheWidth,
    required this.onZoomChanged,
  });

  final String url;
  final int memCacheWidth;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePostImage> createState() => _ZoomablePostImageState();
}

class _ZoomablePostImageState extends State<_ZoomablePostImage> {
  final _transform = TransformationController();
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transform.removeListener(_onTransformChanged);
    _transform.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    widget.onZoomChanged(zoomed);
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transform,
      minScale: 1,
      maxScale: 4,
      panEnabled: _zoomed,
      child: SizedBox.expand(
        child: CoverImage(
          url: widget.url,
          fit: BoxFit.contain,
          memCacheWidth: widget.memCacheWidth,
          useOldImageOnUrlChange: false,
          placeholderColor: const Color(0xFF222222),
        ),
      ),
    );
  }
}
