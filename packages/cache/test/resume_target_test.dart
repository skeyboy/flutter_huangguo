import 'package:flutter_test/flutter_test.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<CacheService> _newService() async {
  SharedPreferences.setMockInitialValues({});
  return CacheService(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('空进度时 resumeTarget 返回 null，progressMap 为空', () async {
    final service = await _newService();

    expect(service.progressMap('v1'), isEmpty);
    expect(service.resumeTarget('v1'), isNull);
    expect(service.resumeTarget('v1', playableEpisodes: [1, 2]), isNull);
  });

  test('仅占位进度不参与最大集选择，回退到作品级最近索引', () async {
    final service = await _newService();

    await service.saveEpisodeProgress('v1', 3, 60000);
    await service.saveEpisodeProgress('v1', 4, 0, placeholder: true);

    expect(service.progressMap('v1')[4]?.placeholder, isTrue);
    expect(service.progressOf('v1')?.ep, 3);

    final target = service.resumeTarget('v1');
    expect(target?.ep, 3);
    expect(target?.position, const Duration(seconds: 60));
    expect(target?.updatedAt, service.detailedProgressOf('v1', 3)?.updatedAt);
  });

  test('多集乱序写入时选择集数最大的有效进度', () async {
    final service = await _newService();
    final at = DateTime.fromMillisecondsSinceEpoch(1700000000000);

    await service.saveEpisodeProgress('v1', 5, 90000, updatedAt: at);
    await service.saveEpisodeProgress('v1', 2, 120000);
    await service.saveEpisodeProgress('v1', 7, 15000, updatedAt: at);

    expect(service.progressMap('v1').keys, containsAll([2, 5, 7]));
    expect(
      service.resumeTarget('v1'),
      EpisodeResumeTarget(
        ep: 7,
        position: const Duration(seconds: 15),
        updatedAt: at,
      ),
    );
  });

  test('playableEpisodes 过滤掉不可播的高集数', () async {
    final service = await _newService();

    await service.saveEpisodeProgress('v1', 1, 10000);
    await service.saveEpisodeProgress('v1', 2, 25000);
    await service.saveEpisodeProgress('v1', 3, 88000);

    expect(service.resumeTarget('v1')?.ep, 3);
    expect(
      service.resumeTarget('v1', playableEpisodes: [1, 2]),
      EpisodeResumeTarget(
        ep: 2,
        position: const Duration(seconds: 25),
        updatedAt: service.detailedProgressOf('v1', 2)?.updatedAt,
      ),
    );
    expect(service.resumeTarget('v1', playableEpisodes: [9]), isNull);
  });

  test('与 saveEpisodeProgress 单调合并联动：回退不降低续播位置，reset 可重置',
      () async {
    final service = await _newService();

    await service.saveEpisodeProgress('v1', 4, 120000);
    await service.saveEpisodeProgress('v1', 4, 30000);
    expect(service.resumeTarget('v1'), isNotNull);
    expect(service.resumeTarget('v1')?.ep, 4);
    expect(service.resumeTarget('v1')?.position, const Duration(seconds: 120));

    await service.saveEpisodeProgress('v1', 4, 2000, reset: true);
    expect(service.resumeTarget('v1')?.position, const Duration(seconds: 2));

    await service.saveEpisodeProgress('v1', 4, 0, placeholder: true);
    expect(service.resumeTarget('v1')?.position, const Duration(seconds: 2));
  });

  test('progressMap 忽略非法键与损坏数据，且不串扰其他作品', () async {
    SharedPreferences.setMockInitialValues({
      'hg_ep_progress_v1_abc': '{"ep":9,"pos":1000}',
      'hg_ep_progress_v1_0': '{"ep":0,"pos":1000}',
      'hg_ep_progress_v1_2': 'not-json',
      'hg_ep_progress_v1_3': '{"ep":3,"pos":42000}',
      'hg_ep_progress_v10_1': '{"ep":1,"pos":7000}',
    });
    final service = CacheService(await SharedPreferences.getInstance());

    expect(service.progressMap('v1').keys, [3]);
    expect(service.resumeTarget('v1')?.ep, 3);
    expect(service.resumeTarget('v1')?.position, const Duration(seconds: 42));
  });
}
