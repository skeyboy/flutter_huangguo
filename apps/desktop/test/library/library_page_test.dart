import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_database/hg_database.dart';
import 'package:hg_desktop/src/features/library/library_page.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_desktop_repo.dart';

Future<LocalLibraryRepository> _registerLibraryDb() async {
  final dir = await Directory.systemTemp.createTemp('hg_desktop_library_');
  // drift_flutter 打开主库时会用 path_provider 取临时目录，
  // widget 测试没有平台实现，这里为 path_provider 通道提供测试替身。
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(pathProviderChannel, (call) async {
    return dir.path;
  });
  addTearDown(() async {
    messenger.setMockMethodCallHandler(pathProviderChannel, null);
    if (dir.existsSync()) await dir.delete(recursive: true);
  });
  await configureDatabaseDependencies(
    GetIt.I,
    resolveDatabasePath: () async => '${dir.path}/library.sqlite',
  );
  return GetIt.I<LocalLibraryRepository>();
}

Future<void> _pumpLibrary(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1100, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    TranslationProvider(
      child: ProviderScope(
        child: MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocaleUtils.supportedLocales,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const LibraryPage(),
        ),
      ),
    ),
  );
  await _settleDbStream(tester);
}

/// drift 在后台 isolate 执行查询，widget 测试的 fake async 无法推进真实 I/O，
/// 需在 runAsync 中让出真实事件循环，再 pump 渲染结果。
Future<void> _settleDbStream(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump();
  }
}

void main() {
  setUpAll(() async {
    await LocaleSettings.setLocale(AppLocale.zh);
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  testWidgets('片库包含历史/收藏/点赞/关注分类，关注分类展示关注的作者', (tester) async {
    await registerDesktopTestDeps();
    // 目录创建/建库是真实 I/O，必须在 runAsync 中执行，否则 fake async 永不完成。
    final library = (await tester.runAsync(_registerLibraryDb))!;

    await tester.runAsync(() async {
      await library.setFollowed(
        authorId: 7,
        value: true,
        nickname: '关注作者甲',
        enqueue: false,
      );
      await library.setCollected(
        videoId: 'v-collect',
        value: true,
        ep: 1,
        title: '收藏作品',
        enqueue: false,
      );
      await library.setLiked(
        videoId: 'v-like',
        value: true,
        ep: 1,
        title: '点赞作品',
        enqueue: false,
      );
    });

    await _pumpLibrary(tester);

    // 四个分类全部渲染
    for (final label in ['片库', '收藏', '点赞', '关注']) {
      expect(find.text(label), findsOneWidget, reason: '缺少分类 $label');
    }

    // 关注分类：展示关注作者
    await tester.tap(find.text('关注'));
    await _settleDbStream(tester);
    expect(find.text('关注作者甲'), findsOneWidget);

    // 收藏分类仍按既有逻辑展示
    await tester.tap(find.text('收藏'));
    await _settleDbStream(tester);
    expect(find.text('收藏作品'), findsOneWidget);

    // 点赞分类
    await tester.tap(find.text('点赞'));
    await _settleDbStream(tester);
    expect(find.text('点赞作品'), findsOneWidget);

    // 回到关注
    await tester.tap(find.text('关注'));
    await _settleDbStream(tester);
    expect(find.text('关注作者甲'), findsOneWidget);

    // 卸载页面以释放 drift 流订阅，并冲刷其取消订阅时的零延迟定时器。
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 20));
  });
}
