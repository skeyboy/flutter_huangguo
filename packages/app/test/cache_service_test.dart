import 'package:flutter_test/flutter_test.dart';
import 'package:hg_cache/hg_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('按集保存进度互不覆盖，并同步更新作品级最近进度', () async {
    SharedPreferences.setMockInitialValues({});
    final service = CacheService(await SharedPreferences.getInstance());

    await service.saveEpisodeProgress('v1', 1, 120000);
    await service.saveEpisodeProgress('v1', 2, 5000);

    expect(service.episodeProgressOf('v1', 1)?.positionMs, 120000);
    expect(service.episodeProgressOf('v1', 2)?.positionMs, 5000);
    expect(service.progressOf('v1')?.ep, 2);
    expect(service.progressOf('v1')?.positionMs, 5000);

    await service.clearLocalCache();
    expect(service.episodeProgressOf('v1', 1), isNull);
    expect(service.progressOf('v1'), isNull);
  });

  test('自动连播下一集：写入下一集 0 进度后最近集索引推进，第一集进度保留', () async {
    SharedPreferences.setMockInitialValues({});
    final service = CacheService(await SharedPreferences.getInstance());

    await service.saveEpisodeProgress('v2', 1, 600000);
    expect(service.progressOf('v2')?.ep, 1);

    // 第 1 集播完跳播放器前，先推进到第 2 集，避免播放页按保存集数纠正回第 1 集
    await service.saveProgress('v2', 2, 0);
    expect(service.progressOf('v2')?.ep, 2);
    expect(service.progressOf('v2')?.positionMs, 0);
    expect(service.episodeProgressOf('v2', 1)?.positionMs, 600000);

    // 第 2 集已有历史进度时，推进索引不覆盖其已有位置，仍可从上次位置续播
    SharedPreferences.setMockInitialValues({});
    final service2 = CacheService(await SharedPreferences.getInstance());
    await service2.saveEpisodeProgress('v3', 1, 600000);
    await service2.saveEpisodeProgress('v3', 2, 45000);
    await service2.saveProgress('v3', 2, 0);
    expect(service2.progressOf('v3')?.ep, 2);
    expect(service2.progressOf('v3')?.positionMs, 45000);
  });
}
