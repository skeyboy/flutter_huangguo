import 'dart:convert';

import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:injectable/injectable.dart';

import 'account_session.dart';
import 'edge_client.dart';
import 'fallback_client.dart';

/// 业务数据仓库：把四级回退拿到的 JSON 映射为 freezed 模型。
@lazySingleton
class HuangguoRepository {
  HuangguoRepository(this._fallback, this._edge, this._config, this._session);

  final FallbackClient _fallback;
  final EdgeClient _edge;
  final HgRuntimeConfig _config;
  final AccountSession _session;

  Future<HomeData> home() async {
    try {
      final data = await _fallback.getData(
        '/api/home',
        scope: 'dynamic',
        workerPath: '/api/all',
      );
      final parsed = HomeData.fromJson(data);
      // 原创 / 热播是首页扩展分区，单独拉取失败不影响主内容；并发拉取缩短首页耗时
      final results = await Future.wait<List<VideoCard>>([
        _safeOriginal(),
        _safeHot(),
      ]);
      return parsed.copyWith(original: results[0], hot: results[1]);
    } catch (_) {
      // 官网内容解析失败时，用榜单 + 推荐兜底补齐首页
      return _homeFromFallback();
    }
  }

  Future<List<VideoCard>> _safeOriginal() async {
    try {
      return (await originalVideos(1)).items;
    } catch (_) {
      return const [];
    }
  }

  Future<List<VideoCard>> _safeHot() async {
    try {
      return (await ranks('hot')).map(_rankToCard).toList();
    } catch (_) {
      return const [];
    }
  }

  VideoCard _rankToCard(RankItem r) => VideoCard(
    id: r.videoId,
    title: r.title,
    cover: r.cover ?? '',
    score: r.score,
    episodeCount: r.episodeCount,
    isFinished: r.isFinished,
    tags: r.tags,
    hot: r.metricValue?.toInt(),
  );

  Future<T?> _try<T>(Future<T> Function() task) async {
    try {
      return await task();
    } catch (_) {
      return null;
    }
  }

  Future<HomeData> _homeFromFallback() async {
    // 五个兜底接口并发执行，弱网下总耗时由 5×RTT 降为 ~1×RTT
    final results = await Future.wait<Object?>([
      _try<Paged<VideoCard>>(() => recommends(1)),
      _try<Paged<VideoCard>>(() => latest(1)),
      _try<Paged<VideoCard>>(() => originalVideos(1)),
      _try<List<RankItem>>(() => ranks('hot')),
      _try<List<TopicItem>>(() => topics()),
    ]);
    final rec = results[0] as Paged<VideoCard>?;
    final latestPage = results[1] as Paged<VideoCard>?;
    final original =
        (results[2] as Paged<VideoCard>?)?.items ?? const <VideoCard>[];
    final hot =
        (results[3] as List<RankItem>?)?.map(_rankToCard).toList() ??
        const <VideoCard>[];
    final topicList = results[4] as List<TopicItem>? ?? const <TopicItem>[];
    if (rec == null && latestPage == null && hot.isEmpty) {
      throw const NetworkFailure('home unavailable');
    }
    return HomeData(
      featured: rec?.items ?? const [],
      latest:
          latestPage?.items ??
          (rec?.items ?? const <VideoCard>[]).take(10).toList(),
      original: original,
      hot: hot,
      topicRec: topicList
          .take(6)
          .map(
            (t) => TopicLite(
              id: t.id,
              title: t.title,
              slug: t.slug,
              cover: t.cover,
              intro: t.intro,
              videoCount: t.videoCount,
            ),
          )
          .toList(),
    );
  }

  /// 原创作品（分页）
  Future<Paged<VideoCard>> originalVideos(int page, {int size = 12}) async {
    final data = await _fallback.getData(
      '/api/videos',
      scope: 'public',
      query: {'is_original': '1', 'page': '$page', 'size': '$size'},
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 图文列表（分页）
  Future<Paged<PostCard>> posts(int page, {int size = 20}) async {
    final data = await _fallback.getData(
      '/api/posts',
      scope: 'public',
      query: {'page': '$page', 'size': '$size'},
    );
    return Paged.from(data: data, decoder: (j) => PostCard.fromJson(j));
  }

  /// 图文详情
  Future<PostDetail> postDetail(String id) async {
    final data = await _fallback.getData('/api/posts/$id', scope: 'public');
    return PostDetail.fromJson(data);
  }

  /// 专题详情（按 slug，含作品列表）
  ///
  /// 接口实际返回结构：
  /// `{topic: {...}, related: [...], videos: {items: [...], pagination: {page,pages,size,total}}}`
  /// 模型期望 `videos` 为数组且 `page/pages/total` 在顶层，这里做兼容归一化
  /// （同时兼容旧版/平铺结构）。
  Future<TopicDetail> topicDetail(String slug, int page) async {
    final data = await _fallback.getData(
      '/api/topics/$slug',
      scope: 'public',
      query: {'page': '$page', 'size': '20'},
    );
    final normalized = Map<String, dynamic>.from(data);
    final rawVideos = normalized['videos'];
    if (rawVideos is Map) {
      final videos = Map<String, dynamic>.from(rawVideos);
      normalized['videos'] = videos['items'] ?? const [];
      final pagination = videos['pagination'];
      if (pagination is Map) {
        final pg = Map<String, dynamic>.from(pagination);
        normalized['page'] ??= pg['page'];
        normalized['pages'] ??= pg['pages'];
        normalized['total'] ??= pg['total'];
      }
    }
    return TopicDetail.fromJson(normalized);
  }

  /// 站内消息（需登录态）
  Future<Paged<MessageItem>> messages(int page) async {
    final data = await _fallback.getData(
      '/api/users/me/messages',
      scope: 'user',
      query: {'page': '$page', 'size': '20'},
    );
    return Paged.from(data: data, decoder: (j) => MessageItem.fromJson(j));
  }

  // ==================== 账号 / 个人中心（user 通道） ====================

  Future<Map<String, dynamic>> _userData(
    String method,
    String path, {
    String? body,
  }) async {
    final text = await _edge.call('user', method, path, body: body);
    final decoded = _edge.decodeJson(text);
    final data = decoded['data'] ?? decoded;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw ParseFailure('empty user response: $path');
  }

  UserProfile _parseUser(dynamic raw) {
    if (raw is Map<String, dynamic>) return UserProfile.fromJson(raw);
    if (raw is Map) return UserProfile.fromJson(Map<String, dynamic>.from(raw));
    throw const ParseFailure('invalid user profile');
  }

  Future<UserProfile> loginByPassword(String username, String password) async {
    final data = await _userData(
      'POST',
      '/api/account/loginByPassword',
      body: jsonEncode({'username': username, 'password': password}),
    );
    final token = (data['token'] as String?)?.trim() ?? '';
    if (token.isEmpty || data['user'] == null) {
      throw const AuthFailure('登录响应缺少凭证');
    }
    final user = _parseUser(data['user']);
    await _session.saveSession(token, user);
    return user;
  }

  Future<UserProfile> registerByPassword(
    String username,
    String password,
    String confirm,
  ) async {
    final data = await _userData(
      'POST',
      '/api/account/registerByPassword',
      body: jsonEncode({
        'username': username,
        'password': password,
        'confirm_password': confirm,
      }),
    );
    final token = (data['token'] as String?)?.trim() ?? '';
    if (token.isEmpty || data['user'] == null) {
      throw const AuthFailure('注册响应缺少凭证');
    }
    final user = _parseUser(data['user']);
    await _session.saveSession(token, user);
    return user;
  }

  Future<UserProfile> me() async {
    final data = await _userData('GET', '/api/account/me');
    final user = _parseUser(data['user'] ?? data);
    await _session.updateUser(user);
    return user;
  }

  Future<void> logout() async {
    try {
      await _userData('POST', '/api/account/logout', body: '{}');
    } catch (_) {
      // 网络失败也要清本地登录态
    }
    await _session.clear();
  }

  Future<UserProfile> updateProfile({
    required String nickname,
    required String sign,
    required String desc,
  }) async {
    final data = await _userData(
      'PATCH',
      '/api/account/profile',
      body: jsonEncode({'nickname': nickname, 'sign': sign, 'desc': desc}),
    );
    final user = _parseUser(data['user'] ?? data);
    await _session.updateUser(user);
    return user;
  }

  Future<void> changePassword(
    String oldPassword,
    String newPassword,
    String confirm,
  ) async {
    final data = await _userData(
      'POST',
      '/api/account/password',
      body: jsonEncode({
        'old_password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirm,
      }),
    );
    final token = (data['token'] as String?)?.trim() ?? '';
    if (token.isEmpty) return;
    final user = await me();
    await _session.saveSession(token, user);
  }

  Future<int> unreadCount() async {
    final data = await _userData('GET', '/api/users/me/messages/unread-count');
    return (data['unread'] as num?)?.toInt() ?? 0;
  }

  Future<Paged<HistoryItem>> myHistory(int page) async {
    final data = await _userData(
      'GET',
      '/api/users/me/history?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => HistoryItem.fromJson(j));
  }

  Future<Paged<HistoryItem>> myCollects(int page) async {
    final data = await _userData(
      'GET',
      '/api/users/me/collects?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => HistoryItem.fromJson(j));
  }

  Future<Paged<VideoCard>> myLikes(int page) async {
    final data = await _userData(
      'GET',
      '/api/users/me/likes?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<Paged<FollowUser>> myFollows(int page) async {
    final data = await _userData(
      'GET',
      '/api/users/me/follows?page=$page&size=30',
    );
    return Paged.from(
      data: data,
      decoder: (j) {
        // 关注列表可能是 {user:{...}} 或平铺用户对象
        final embedded = j['user'];
        final src = embedded is Map<String, dynamic> ? embedded : j;
        final id =
            (src['id'] as num?)?.toInt() ??
            (j['user_id'] as num?)?.toInt() ??
            0;
        return FollowUser.fromJson(Map<String, dynamic>.from(src)..['id'] = id);
      },
    );
  }

  Future<bool> setCollect(String videoId, int ep, bool on) async {
    final path = '/api/videos/${Uri.encodeComponent(videoId)}/collect?ep=$ep';
    final data = await _userData(
      on ? 'POST' : 'DELETE',
      path,
      body: on ? '{}' : null,
    );
    return data['collected'] as bool? ?? on;
  }

  Future<bool> setLike(String videoId, int ep, bool on) async {
    final path = '/api/videos/${Uri.encodeComponent(videoId)}/like?ep=$ep';
    final data = await _userData(
      on ? 'POST' : 'DELETE',
      path,
      body: on ? '{}' : null,
    );
    return data['liked'] as bool? ?? on;
  }

  Future<bool> setFollow(int uid, bool on) async {
    final data = await _userData(
      on ? 'POST' : 'DELETE',
      '/api/users/$uid/follow',
      body: on ? '{}' : null,
    );
    return data['following'] as bool? ?? on;
  }

  /// 登录后把本地观看进度同步到云端（失败静默，不影响播放）
  Future<void> syncHistory(String videoId, int ep) async {
    if (!_session.isLoggedIn) return;
    final vid = int.tryParse(videoId) ?? 0;
    if (vid <= 0 || ep <= 0) return;
    try {
      await _userData(
        'POST',
        '/api/users/me/history',
        body: jsonEncode({'video_id': vid, 'ep': ep}),
      );
    } catch (_) {
      // 同步失败保留本地进度
    }
  }

  Future<Paged<VideoCard>> latest(int page) async {
    final data = await _fallback.getData(
      '/api/home/latest',
      scope: 'public',
      query: {'page': '$page'},
      workerPath: '/api/category/ai-duanju?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 精选推荐更多（分页，来自 /api/home/recommends）
  Future<Paged<VideoCard>> recommends(int page) async {
    final data = await _fallback.getData(
      '/api/home/recommends',
      scope: 'public',
      query: {'page': '$page'},
      workerPath: '/api/all?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 按分类 id 分页取作品（首页 cate_rec 区块的“更多”）
  Future<Paged<VideoCard>> videosByCate(String cateId, int page) async {
    final data = await _fallback.getData(
      '/api/videos',
      scope: 'public',
      query: {'cate_id': cateId, 'page': '$page', 'size': '20'},
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<List<CategoryItem>> categories() async {
    final data = await _fallback.getData(
      '/api/site/categories/video',
      scope: 'public',
    );
    final raw = _extractList(data);
    return raw.map((e) => CategoryItem.fromJson(e)).toList();
  }

  Future<List<RankItem>> ranks(String type) async {
    final data = await _fallback.getData(
      '/api/ranks/$type',
      scope: 'public',
      workerPath: '/api/ranks/$type?page=1&size=20',
    );
    return _extractList(data).map((e) => RankItem.fromJson(e)).toList();
  }

  Future<List<TopicItem>> topics() async {
    final data = await _fallback.getData(
      '/api/topics',
      scope: 'public',
      workerPath: '/api/topics?page=1&size=20',
    );
    return _extractList(data).map((e) => TopicItem.fromJson(e)).toList();
  }

  Future<Paged<VideoCard>> categoryVideos(String route, int page) async {
    final data = await _fallback.getData(
      '/api/videos/category/$route',
      scope: 'public',
      query: {'page': '$page', 'size': '20'},
      workerPath: '/api/category/$route?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<Paged<VideoCard>> search(String q, int page) async {
    final data = await _fallback.getData(
      '/api/search',
      scope: 'dynamic',
      query: {'q': q, 'page': '$page'},
      workerPath: '/api/search/${Uri.encodeComponent(q)}?page=$page&size=20',
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<VideoDetail> detail(String id) async {
    final data = await _fallback.getData(
      '/api/videos/$id',
      scope: 'dynamic',
      workerPath: '/api/detail/$id',
    );
    return VideoDetail.fromJson(data);
  }

  /// 相关推荐（分页）：`/api/videos/{id}/related` → `{items, pagination}`
  Future<Paged<VideoCard>> related(String id, int page, {int size = 12}) async {
    final data = await _fallback.getData(
      '/api/videos/$id/related',
      scope: 'public',
      query: {'page': '$page', 'size': '$size'},
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 按标签筛选作品（分页）：`/api/videos/tag/{tag}?page=&size=`
  ///
  /// 注意：路径参数 `tag` 需为标签名称（如「超能力」），传 slug 会返回空列表。
  Future<Paged<VideoCard>> videosByTag(
    String tag,
    int page, {
    int size = 20,
  }) async {
    final data = await _fallback.getData(
      '/api/videos/tag/${Uri.encodeComponent(tag)}',
      scope: 'public',
      query: {'page': '$page', 'size': '$size'},
    );
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 播放地址：走 playback 加密通道，返回原始 m3u8（优先直连）。
  Future<PlaybackInfo> playback(String id, int ep) async {
    final text = await _edge.call(
      'playback',
      'POST',
      '/api/videos/$id/episodes/$ep/playback',
      body: '{}',
    );
    final decoded = _edge.decodeJson(text);
    final data = (decoded['data'] as Map<String, dynamic>?) ?? decoded;
    return _parsePlayback(data);
  }

  /// Worker 播放兜底（直连失败时使用）
  Future<Map<String, dynamic>> playbackViaWorker(String id, int ep) async {
    final data = await _fallback.getData(
      '/api',
      scope: 'public',
      query: {'url': id, 'ep': '$ep'},
      workerPath: '/api/play?url=$id&ep=$ep',
    );
    return data;
  }

  PlaybackInfo _parsePlayback(Map<String, dynamic> data) {
    final streams = data['streams'] as Map<String, dynamic>? ?? {};
    final url = (streams['main'] as String?) ?? (data['url'] as String?) ?? '';
    return PlaybackInfo(
      url: url,
      timestamp: (data['timestamp'] as num?)?.toInt(),
      manifestMethod: data['manifest_method'] as String?,
      hevc: streams['hevc'] as String?,
      cdn: data['cdn'] as Map<String, dynamic>?,
    );
  }

  /// 动态应用站点配置（域名/封面 CDN）
  /// 注意：/api/site/config 返回的 cdn_host 固定为主站 huangguoai.com，
  /// 该域名在部分网络不可达，直接覆盖会导致封面全部裂图；仅当它不是主站时才应用。
  Future<void> applySiteConfig() async {
    try {
      final data = await _fallback.getData('/api/site/config', scope: 'public');
      final config = SiteConfig.fromJson(data);
      final apiBase = config.apiBase;
      if (apiBase != null &&
          apiBase.isNotEmpty &&
          !apiBase.contains('huangguoai.com')) {
        _config.baseUrl = apiBase.endsWith('/')
            ? apiBase.substring(0, apiBase.length - 1)
            : apiBase;
      }
      final cdnHost = config.cdnHost;
      if (cdnHost != null &&
          cdnHost.isNotEmpty &&
          !cdnHost.contains('huangguoai.com')) {
        _config.coverCdn = cdnHost.startsWith('http')
            ? cdnHost
            : 'https://$cdnHost';
      }
    } catch (_) {
      // 配置拉取失败则用默认值
    }
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> data) {
    final items = data['items'] ?? data['list'] ?? data['videos'];
    if (items is List) {
      return items.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }
}

/// 受 query/page 影响的轻量分页封装（避免与 models 的 PageResult 命名冲突）
class Paged<T> {
  const Paged({
    required this.items,
    required this.page,
    required this.pages,
    required this.total,
  });

  final List<T> items;
  final int page;
  final int pages;
  final int total;
  bool get hasNext => page < pages;

  factory Paged.from({
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) decoder,
  }) {
    final rawItems = (data['items'] as List?) ?? const [];
    final pagination = (data['pagination'] as Map<String, dynamic>?) ?? {};
    final page =
        (pagination['page'] as num?)?.toInt() ??
        (data['page'] as num?)?.toInt() ??
        1;
    final total =
        (pagination['total'] as num?)?.toInt() ??
        (data['total'] as num?)?.toInt() ??
        0;
    final size =
        (pagination['size'] as num?)?.toInt() ??
        (data['size'] as num?)?.toInt() ??
        (rawItems.isEmpty ? 20 : rawItems.length);
    final pages =
        (pagination['pages'] as num?)?.toInt() ??
        (total > 0 && size > 0 ? (total + size - 1) ~/ size : 1);
    return Paged(
      items: rawItems.whereType<Map<String, dynamic>>().map(decoder).toList(),
      page: page,
      pages: pages,
      total: total,
    );
  }
}
