import 'package:flutter_test/flutter_test.dart';
import 'package:hg_models/hg_models.dart';

import '../lib/src/features/posts/post_content.dart';

void main() {
  group('parsePostContent', () {
    test('保留段落、内联样式、链接与正文图片', () {
      const html =
          '<p>Hello <b>world</b> &amp; <a href="/detail/1">link</a></p>'
          '<img src="/p/a.jpg" alt="配图">'
          '<p>第二行<br>续行</p>';
      final blocks = parsePostContent(html);
      expect(blocks.length, 3);
      final p1 = blocks[0] as PostParagraphBlock;
      expect(p1.plainText, 'Hello world & link');
      expect(p1.spans.any((s) => s.bold && s.text == 'world'), isTrue);
      expect(p1.spans.any((s) => s.href == '/detail/1'), isTrue);
      final img = blocks[1] as PostImageBlock;
      expect(img.url, '/p/a.jpg');
      expect(img.alt, '配图');
      final p2 = blocks[2] as PostParagraphBlock;
      expect(p2.plainText, '第二行\n续行');
    });

    test('提取标题与列表标记', () {
      final blocks = parsePostContent('<h2>标题</h2><ul><li>要点</li></ul>');
      expect(blocks.length, 2);
      expect((blocks[0] as PostParagraphBlock).headingLevel, 2);
      expect((blocks[1] as PostParagraphBlock).plainText, '• 要点');
    });

    test('忽略脚本与样式块', () {
      final blocks = parsePostContent(
        '<style>.a{color:red}</style><p>正文</p><script>x()</script>',
      );
      expect(blocks.length, 1);
      expect((blocks[0] as PostParagraphBlock).plainText, '正文');
    });

    test('解码实体并保护非法 Unicode 码点', () {
      expect(unescapeHtml('&#x1F600;'), '😀');
      expect(unescapeHtml('&#39;&nbsp;'), "' ");
      expect(unescapeHtml('&#x110000;'), '&#x110000;');
      expect(unescapeHtml('&#55296;'), '&#55296;');
    });

    test('未闭合脏 HTML 回退为纯文本', () {
      final blocks = parsePostContent('<p>未闭合文本');
      expect(blocks.length, 1);
      expect((blocks[0] as PostParagraphBlock).plainText, '未闭合文本');
    });
  });

  group('PostDetail.fromJson 容错', () {
    test('null 标题、0/1 布尔、字符串数字与混合 tags 不崩溃', () {
      final detail = PostDetail.fromJson({
        'id': 42,
        'title': null,
        'content': '<p>正文</p>',
        'like': '128',
        'collect': 12,
        'hot': '1.5k',
        'tags': ['美食', 3, null, '攻略'],
        'liked': 1,
        'collected': 0,
        'author_following': 'true',
        'author_id': '7',
      });
      expect(detail.id, '42');
      expect(detail.title, '');
      expect(detail.like, 128);
      expect(detail.tags, ['美食', '3', '', '攻略']);
      expect(detail.liked, isTrue);
      expect(detail.collected, isFalse);
      expect(detail.authorFollowing, isTrue);
      expect(detail.authorId, 7);
      expect(detail.hot, isNull);
    });
  });

  group('PostCard.fromJson 容错', () {
    test('null 标题与混合 tags 不崩溃', () {
      final card = PostCard.fromJson({
        'id': 9,
        'title': null,
        'tags': ['A', 2],
        'hot': '30',
      });
      expect(card.title, '');
      expect(card.tags, ['A', '2']);
      expect(card.hot, 30);
    });
  });
}
