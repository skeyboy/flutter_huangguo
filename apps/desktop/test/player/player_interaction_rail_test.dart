import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_desktop/src/features/detail/comment_dialog.dart';
import 'package:hg_desktop/src/features/player/player_controller.dart';
import 'package:hg_desktop/src/features/player/player_interaction_rail.dart';
import 'package:hg_desktop/src/features/player/player_page.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:hg_models/hg_models.dart';
import 'package:hg_network/hg_network.dart';
import 'package:hg_player/hg_player.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fake_desktop_repo.dart';

class _RailRepo extends HuangguoRepository {
  _RailRepo(super.fallback, super.edge, super.config);

  final List<String> calls = <String>[];
  Future<void> Function(String, bool, int?)? onSetLike;
  Future<void> Function(String, bool, int?)? onSetCollect;

  @override
  Future<VideoDetail> detail(String id) async => VideoDetail(
        id: id,
        title: '互动浮层测试作品',
        cover: '',
        like: 10,
        collect: 5,
        liked: false,
        collected: false,
        commentCount: 3,
        episodes: [
          EpisodeItem(epNum: 1, title: '第一集', status: 1, durationSec: 120),
        ],
      );

  @override
  Future<PlaybackInfo> playback(String id, int ep) async =>
      PlaybackInfo(url: 'https://cdn.example.com/$id/$ep.m3u8');

  @override
  Future<Map<String, dynamic>> playbackViaWorker(String id, int ep) async =>
      {'url': 'https://cdn.example.com/$id/$ep.m3u8'};

  @override
  Future<void> setLike(String videoId, bool liked, {int? ep}) async {
    calls.add('setLike:$videoId:$liked');
    await onSetLike?.call(videoId, liked, ep);
  }

  @override
  Future<void> setCollect(String videoId, bool collected, {int? ep}) async {
    calls.add('setCollect:$videoId:$collected');
    await onSetCollect?.call(videoId, collected, ep);
  }
}

class _RailController implements DesktopPlayerController {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _buffering = StreamController<bool>.broadcast();
  final _completed = StreamController<bool>.broadcast();
  final _error = StreamController<String>.broadcast();

  @override
  bool get available => true;
  @override
  PlayerService? get nativeService => null;
  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration> get durationStream => _duration.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<bool> get bufferingStream => _buffering.stream;
  @override
  Stream<bool> get completedStream => _completed.stream;
  @override
  Stream<String> get errorStream => _error.stream;

  @override
  Future<void> ensureInitialized() async {}
  @override
  Future<void> play(String url, {Duration? startAt}) async {}
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setSpeed(double speed) async {}
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> playOrPause() async {}

  void dispose() {
    _position.close();
    _duration.close();
    _playing.close();
    _buffering.close();
    _completed.close();
    _error.close();
  }
}

Future<_RailRepo> _makeRepo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final config = HgRuntimeConfig();
  final store = TokenStore(const FlutterSecureStorage(), prefs);
  final endpoints = EndpointResolver(config, store);
  final dio = Dio();
  final crypto = EdgeCrypto(scope: 'public');
  final edge = EdgeClient(dio, store, endpoints, crypto, crypto, crypto, crypto);
  final fallback = FallbackClient(dio, config, edge, endpoints);
  return _RailRepo(fallback, edge, config);
}

Future<void> _pumpPlayer(
  WidgetTester tester, {
  required _RailRepo repo,
  required _RailController controller,
}) async {
  final interaction = PlayerInteractionState(repository: repo);
  addTearDown(interaction.dispose);
  tester.view.physicalSize = const Size(1100, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PlayerPage(
          id: 'v1',
          ep: 1,
          controller: controller,
          repository: repo,
          interaction: interaction,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async => await LocaleSettings.setLocale(AppLocale.zh));
  setUp(() async => await registerDesktopTestDeps());
  tearDown(() async => await GetIt.I.reset());

  testWidgets('右侧互动浮层点击与 K/B/R 快捷键均可点赞、收藏、打开评论并轻提示',
      (tester) async {
    final repo = await _makeRepo();
    final controller = _RailController();
    addTearDown(controller.dispose);
    await _pumpPlayer(tester, repo: repo, controller: controller);

    expect(find.byKey(PlayerInteractionKeys.rail), findsOneWidget);
    expect(find.descendant(
      of: find.byKey(PlayerInteractionKeys.like),
      matching: find.text('10'),
    ), findsOneWidget);
    expect(find.descendant(
      of: find.byKey(PlayerInteractionKeys.collect),
      matching: find.text('5'),
    ), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.pumpAndSettle();
    expect(repo.calls, contains('setLike:v1:true'));
    expect(find.byKey(PlayerInteractionKeys.toast), findsOneWidget);
    expect(find.text('已点赞'), findsOneWidget);
    expect(find.descendant(
      of: find.byKey(PlayerInteractionKeys.like),
      matching: find.text('11'),
    ), findsOneWidget);

    await tester.tap(find.byKey(PlayerInteractionKeys.collect));
    await tester.pumpAndSettle();
    expect(repo.calls, contains('setCollect:v1:true'));
    expect(find.text('已收藏'), findsOneWidget);
    expect(find.descendant(
      of: find.byKey(PlayerInteractionKeys.collect),
      matching: find.text('6'),
    ), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.pumpAndSettle();
    expect(find.byKey(DesktopCommentKeys.dialog), findsOneWidget);
  });

  testWidgets('互动远端失败时回滚计数并显示失败轻提示', (tester) async {
    final repo = await _makeRepo();
    final completer = Completer<void>();
    repo.onSetLike = (_, __, ___) => completer.future;
    final controller = _RailController();
    addTearDown(controller.dispose);
    await _pumpPlayer(tester, repo: repo, controller: controller);

    await tester.tap(find.byKey(PlayerInteractionKeys.like));
    await tester.pump();
    expect(find.descendant(
      of: find.byKey(PlayerInteractionKeys.like),
      matching: find.text('11'),
    ), findsOneWidget);

    completer.completeError(StateError('network down'));
    await tester.pumpAndSettle();
    expect(find.descendant(
      of: find.byKey(PlayerInteractionKeys.like),
      matching: find.text('10'),
    ), findsOneWidget);
    expect(find.text('操作失败，请稍后重试'), findsOneWidget);
  });

  testWidgets('清屏态隐藏互动浮层，退出清屏后恢复', (tester) async {
    final repo = await _makeRepo();
    final controller = _RailController();
    addTearDown(controller.dispose);
    await _pumpPlayer(tester, repo: repo, controller: controller);

    expect(find.byKey(PlayerInteractionKeys.rail), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerInteractionKeys.rail), findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.pumpAndSettle();
    expect(find.byKey(PlayerInteractionKeys.rail), findsOneWidget);
  });
}
