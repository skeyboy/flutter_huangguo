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
}
