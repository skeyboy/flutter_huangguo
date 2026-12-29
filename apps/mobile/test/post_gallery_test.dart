import 'package:flutter_test/flutter_test.dart';
import 'package:hg_core/hg_core.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/src/features/posts/post_content.dart';
import '../lib/src/widgets/common.dart';

void main() {
  testWidgets('图片浏览模式支持左右滑动切换并显示页码', (tester) async {
    final config = HgRuntimeConfig(baseUrl: 'https://api.example.com');
    const urls = [
      'https://pic.example.cn/1.jpg',
      'https://pic.example.cn/2.jpg',
      'https://pic.example.cn/3.jpg',
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showPostImageViewer(
                  context,
                  urls: urls,
                  initialIndex: 1,
                  config: config,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(500, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
  });

  testWidgets('从封面点击进入画廊后正文图片定位到对应页码', (tester) async {
    final config = HgRuntimeConfig(baseUrl: 'https://api.example.com');
    const content = '<p><img data-src="https://pic.example.cn/2.jpg"></p>'
        '<p><img data-src="https://pic.example.cn/3.jpg"></p>';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PostContentWidget(
              content: content,
              config: config,
              galleryUrls: extractPostGalleryUrls(
                cover: 'https://pic.example.cn/1.jpg',
                content: content,
                config: config,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final second = find.byType(CoverImage).last;
    expect(find.byType(CoverImage), findsNWidgets(2));
    await tester.ensureVisible(second);
    // 正文第二张（画廊第 3 张）点击后应直接定位到 3 / 3
    await tester.tap(second);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  });
}
