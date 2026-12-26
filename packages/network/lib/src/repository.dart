import 'dart:convert';

import 'package:hg_core/hg_core.dart';
import 'package:hg_models/hg_models.dart';
import 'package:injectable/injectable.dart';

import 'edge_client.dart';
import 'fallback_client.dart';

/// 业务数据仓库：把四级回退拿到的 JSON 映射为 freezed 模型。
@lazySingleton
class HuangguoRepository {
  HuangguoRepository(this._fallback, this._edge, this._config);

  final FallbackClient _fallback;
  final EdgeClient _edge;
  final HgRuntimeConfig _config;

  Future<HomeData> home() async {
    try {
      final data = await _fallback.getData('/api/home',
          scope: 'dynamic', workerPath: '/api/all');
      final parsed = HomeData.fromJson(data);
      // 原创 / 热播是首页扩展分区，并发拉取缩短首页耗时，单独失败不影响主内容。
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

  Future<HomeData> _homeFromFallback() async {
    Paged<VideoCard>? rec;
    Paged<VideoCard>? latestPage;
    List<VideoCard> original = const [];
    List<VideoCard> hot = const [];
    List<TopicItem> topicList = const [];
    try {
      rec = await recommends(1);
    } catch (_) {}
    try {
      latestPage = await latest(1);
    } catch (_) {}
    try {
      original = (await originalVideos(1)).items;
    } catch (_) {}
    try {
      hot = (await ranks('hot')).map(_rankToCard).toList();
    } catch (_) {}
    try {
      topicList = await topics();
    } catch (_) {}
    if (rec == null && latestPage == null && hot.isEmpty) {
      throw const NetworkFailure('home unavailable');
    }
    return HomeData(
      featured: rec?.items ?? const [],
      latest: latestPage?.items ??
          (rec?.items ?? const <VideoCard>[]).take(10).toList(),
      original: original,
      hot: hot,
      topicRec: topicList
          .take(6)
          .map((t) => TopicLite(
                id: t.id,
                title: t.title,
                slug: t.slug,
                cover: t.cover,
                intro: t.intro,
                videoCount: t.videoCount,
              ))
          .toList(),
    );
  }

  /// 原创作品（分页）
  Future<Paged<VideoCard>> originalVideos(int page, {int size = 12}) async {
    final data = await _fallback.getData('/api/videos',
        scope: 'public',
        query: {'is_original': '1', 'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 图文列表（分页）
  Future<Paged<PostCard>> posts(int page, {int size = 20}) async {
    final data = await _fallback.getData('/api/posts',
        scope: 'public', query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: (j) => PostCard.fromJson(j));
  }

  /// 图文详情
  Future<PostDetail> postDetail(String id) async {
    final data = await _fallback.getData(
      '/api/posts/${Uri.encodeComponent(id)}',
      scope: 'public',
      failFastOnNotFound: true,
    );
    return PostDetail.fromJson(data);
  }

  /// 图文评论列表（分页，public）
  Future<Paged<CommentItem>> postComments(String postId, int page,
      {int size = 20}) async {
    final data = await _fallback.getData(
      '/api/posts/${Uri.encodeComponent(postId)}/comments',
      scope: 'public',
      query: {'page': '$page', 'size': '$size'},
    );
    return Paged.from(data: data, decoder: CommentItem.fromJson);
  }

  /// 专题详情（按 slug，含作品列表）
  ///
  /// 接口实际返回结构：
  /// `{topic: {...}, related: [...], videos: {items: [...], pagination: {page,pages,size,total}}}`
  /// 模型期望 `videos` 为数组且 `page/pages/total` 在顶层，这里做兼容归一化
  /// （同时兼容旧版/平铺结构）。
  Future<TopicDetail> topicDetail(String slug, int page) async {
    final data = await _fallback.getData('/api/topics/$slug',
        scope: 'public', query: {'page': '$page', 'size': '20'});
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
    final data = await _fallback.getData('/api/users/me/messages',
        scope: 'user', query: {'page': '$page', 'size': '20'});
    return Paged.from(data: data, decoder: (j) => MessageItem.fromJson(j));
  }

  Future<Paged<VideoCard>> latest(int page) async {
    final data = await _fallback.getData('/api/home/latest',
        scope: 'public',
        query: {'page': '$page'},
        workerPath: '/api/category/ai-duanju?page=$page&size=20');
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 精选推荐更多（分页，来自 /api/home/recommends）
  Future<Paged<VideoCard>> recommends(int page) async {
    final data = await _fallback.getData('/api/home/recommends',
        scope: 'public',
        query: {'page': '$page'},
        workerPath: '/api/all?page=$page&size=20');
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 按分类 id 分页取作品（首页 cate_rec 区块的“更多”）
  Future<Paged<VideoCard>> videosByCate(String cateId, int page) async {
    final data = await _fallback.getData('/api/videos',
        scope: 'public',
        query: {'cate_id': cateId, 'page': '$page', 'size': '20'});
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<List<CategoryItem>> categories() async {
    final data = await _fallback.getData('/api/site/categories/video',
        scope: 'public');
    final raw = _extractList(data);
    return raw.map((e) => CategoryItem.fromJson(e)).toList();
  }

  /// 可用分类：站点配置可能保留已下架的分类（接口返回 HTTP 410 内容已下线），
  /// 这里并发探测每个分类首页（`size=1`）并过滤掉不可用分类，避免界面展示
  /// 必然空白的页签、首屏就发出 410 请求。
  Future<List<CategoryItem>> availableCategories() async {
    final list = await categories();
    if (list.length <= 1) return list;
    final available = await Future.wait([
      for (final cate in list) _categoryAvailable(cate.route),
    ]);
    return [
      for (var i = 0; i < list.length; i++)
        if (available[i]) list[i],
    ];
  }

  /// 分类是否仍可用：仅明确的 410（已下线）返回 false；普通网络抖动不隐藏分类。
  Future<bool> _categoryAvailable(String route) async {
    try {
      await _fallback.getData(
        '/api/videos/category/${Uri.encodeComponent(route)}',
        scope: 'public',
        query: {'page': '1', 'size': '1'},
        failOnGone: true,
      );
      return true;
    } on NetworkFailure catch (e) {
      return e.statusCode != 410;
    } catch (_) {
      return true;
    }
  }

  Future<List<RankItem>> ranks(String type) async {
    final data = await _fallback.getData('/api/ranks/$type',
        scope: 'public', workerPath: '/api/ranks/$type?page=1&size=20');
    return _extractList(data).map((e) => RankItem.fromJson(e)).toList();
  }

  Future<List<TopicItem>> topics() async {
    final data = await _fallback.getData('/api/topics',
        scope: 'public', workerPath: '/api/topics?page=1&size=20');
    return _extractList(data).map((e) => TopicItem.fromJson(e)).toList();
  }

  Future<Paged<VideoCard>> categoryVideos(String route, int page) async {
    final data = await _fallback.getData('/api/videos/category/$route',
        scope: 'public',
        query: {'page': '$page', 'size': '20'},
        workerPath: '/api/category/$route?page=$page&size=20');
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<Paged<VideoCard>> search(String q, int page) async {
    final data = await _fallback.getData('/api/search',
        scope: 'dynamic',
        query: {'q': q, 'page': '$page'},
        workerPath: '/api/search/${Uri.encodeComponent(q)}?page=$page&size=20');
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  Future<List<String>> searchHotWords() async {
    final data = await _fallback.getData('/api/search/hot',
        scope: 'public', workerPath: '/api/search/hot');
    return _extractList(data)
        .map((e) => e['word']?.toString().trim() ?? '')
        .where((word) => word.isNotEmpty)
        .toList();
  }

  Future<List<String>> searchHotTags() async {
    final data = await _fallback.getData('/api/search/tags/hot',
        scope: 'public', workerPath: '/api/search/tags/hot');
    return _extractList(data)
        .map((e) => e['name']?.toString().trim() ?? '')
        .where((tag) => tag.isNotEmpty)
        .toList();
  }

  Future<SuggestResult> searchSuggest(String q) async {
    final data = await _fallback.getData('/api/search/suggest',
        scope: 'public',
        query: {'q': q},
        workerPath: '/api/search/suggest?q=${Uri.encodeComponent(q)}');
    return SuggestResult.fromJson({
      'words': data['items'] ?? const <String>[],
      'tags': data['tags'] ?? const <String>[],
      'content': data['content'] ?? const <Map<String, dynamic>>[],
    });
  }

  Future<VideoDetail> detail(String id) async {
    final data = await _fallback.getData('/api/videos/$id',
        scope: 'dynamic', workerPath: '/api/detail/$id');
    return VideoDetail.fromJson(data);
  }

  /// 相关推荐（分页）：`/api/videos/{id}/related` → `{items, pagination}`
  Future<Paged<VideoCard>> related(String id, int page, {int size = 12}) async {
    final data = await _fallback.getData('/api/videos/$id/related',
        scope: 'public', query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 按标签筛选作品（分页）：`/api/videos/tag/{tag}?page=&size=`
  ///
  /// 注意：路径参数 `tag` 需为标签名称（如「超能力」），传 slug 会返回空列表。
  Future<Paged<VideoCard>> videosByTag(String tag, int page,
      {int size = 20}) async {
    final data = await _fallback.getData(
        '/api/videos/tag/${Uri.encodeComponent(tag)}',
        scope: 'public',
        query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: (j) => VideoCard.fromJson(j));
  }

  /// 评论列表：`/api/videos/{id}/comments?page&size`（dynamic）
  Future<Paged<CommentItem>> comments(String videoId, int page,
      {int size = 20}) async {
    final data = await _fallback.getData(
      '/api/videos/$videoId/comments',
      scope: 'dynamic',
      query: {'page': '$page', 'size': '$size'},
    );
    return Paged.from(data: data, decoder: CommentItem.fromJson);
  }

  /// 作者资料：`/api/users/{uid}`（dynamic）
  Future<AuthorProfile> author(String uid) async {
    final data = await _fallback.getData('/api/users/$uid', scope: 'dynamic');
    return AuthorProfile.fromJson(data);
  }

  /// 作者统计：`/api/users/{uid}/stats`（public）
  Future<AuthorStats> authorStats(String uid) async {
    final data =
        await _fallback.getData('/api/users/$uid/stats', scope: 'public');
    return AuthorStats.fromJson(data);
  }

  /// 作者帖子：`/api/posts/user/{uid}?page&size`（public）
  Future<Paged<PostCard>> authorPosts(String uid, int page,
      {int size = 20}) async {
    final data = await _fallback.getData('/api/posts/user/$uid',
        scope: 'public', query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: PostCard.fromJson);
  }

  /// 作者作品：`/api/videos/user/{uid}?page&size`（public）
  Future<Paged<VideoCard>> authorVideos(String uid, int page,
      {int size = 20}) async {
    final data = await _fallback.getData('/api/videos/user/$uid',
        scope: 'public', query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: VideoCard.fromJson);
  }

  /// 排序枚举：`/api/site/sorts/video`（public）
  Future<List<SortItem>> sortOptions() async {
    final data =
        await _fallback.getData('/api/site/sorts/video', scope: 'public');
    return _extractList(data, const ['sorts', 'items', 'list', 'data'])
        .map(SortItem.fromJson)
        .toList();
  }

  /// 排序列表：`/api/videos/sort/{route}?page&size`（public）
  Future<Paged<VideoCard>> sortVideos(String route, int page,
      {int size = 20}) async {
    final data = await _fallback.getData('/api/videos/sort/$route',
        scope: 'public', query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: VideoCard.fromJson);
  }

  /// 长视频：`/api/videos/long?page&size`（public）
  Future<Paged<VideoCard>> longVideos(int page, {int size = 20}) async {
    final data = await _fallback.getData('/api/videos/long',
        scope: 'public', query: {'page': '$page', 'size': '$size'});
    return Paged.from(data: data, decoder: VideoCard.fromJson);
  }

  /// 今日信息流：`/api/feed/today?page=`（public，失败退回 feed(page)）
  Future<Paged<VideoCard>> feedToday(int page) async {
    try {
      final data = await _fallback.getData('/api/feed/today',
          scope: 'public', query: {'page': '$page'});
      return Paged.from(data: data, decoder: VideoCard.fromJson);
    } catch (_) {
      return feed(page);
    }
  }

  /// 下一集/下一个视频：`/api/videos/{id}/next`（dynamic，失败返回 null）
  Future<VideoCard?> nextVideo(String videoId) async {
    try {
      final data = await _fallback.getData('/api/videos/$videoId/next',
          scope: 'dynamic');
      Map<String, dynamic>? card;
      if (data.containsKey('id') || data.containsKey('title')) {
        card = data;
      } else {
        card = _asMap(data['video']) ??
            _asMap(data['next']) ??
            _asMap(data['item']);
        final rawItems = data['items'] as List?;
        if (card == null && rawItems != null && rawItems.isNotEmpty) {
          card = _asMap(rawItems.first);
        }
      }
      if (card == null || card.isEmpty) return null;
      return VideoCard.fromJson(card);
    } catch (_) {
      return null;
    }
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
    final data = await _fallback.getData('/api',
        scope: 'public',
        query: {'url': id, 'ep': '$ep'},
        workerPath: '/api/play?url=$id&ep=$ep');
    return data;
  }

  PlaybackInfo _parsePlayback(Map<String, dynamic> data) {
    final streams = data['streams'] as Map<String, dynamic>? ?? {};
    final url = (streams['main'] as String?) ??
        (data['url'] as String?) ??
        '';
    return PlaybackInfo(
      url: url,
      timestamp: (data['timestamp'] as num?)?.toInt(),
      manifestMethod: data['manifest_method'] as String?,
      hevc: streams['hevc'] as String?,
      cdn: data['cdn'] as Map<String, dynamic>?,
    );
  }

  // ---- 账号 / 互动接口（user 加密通道，全部解析 {data: {...}}）----

  /// 登录结果：token 由 AuthNotifier 写入 TokenStore，Repository 不持有会话状态。
  Future<({String token, UserProfile user})> loginByPassword(
    String username,
    String password,
  ) async {
    final data = await _userData(
      'POST',
      '/api/account/loginByPassword',
      body: jsonEncode({'username': username, 'password': password}),
    );
    return _parseAuthSession(data, 'login');
  }

  Future<({String token, UserProfile user})> registerByPassword(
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
    return _parseAuthSession(data, 'register');
  }

  ({String token, UserProfile user}) _parseAuthSession(
    Map<String, dynamic> data,
    String action,
  ) {
    final token = (data['token'] as String?) ?? '';
    final rawUser = data['user'];
    if (token.isEmpty || rawUser is! Map) {
      throw ParseFailure('$action token/user empty');
    }
    return (
      token: token,
      user: UserProfile.fromJson(Map<String, dynamic>.from(rawUser)),
    );
  }

  Future<UserProfile> me() async {
    return UserProfile.fromJson(
      await _userData('GET', '/api/account/me'),
    );
  }

  /// 服务端登出失败也由 AuthNotifier 兜底清本地会话。
  Future<void> logout() async {
    await _edge.call('user', 'POST', '/api/account/logout', body: '{}');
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
    return UserProfile.fromJson(data);
  }

  /// 改密码成功后服务端可能轮换 token；返回新 token 交由 AuthNotifier 保存。
  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirm,
  }) async {
    final data = await _userData(
      'POST',
      '/api/account/password',
      body: jsonEncode({
        'old_password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirm,
      }),
    );
    final token = data['token'] as String?;
    return token != null && token.isNotEmpty ? token : null;
  }

  /// 发表评论：POST `/api/videos/{id}/comments`（user）
  Future<void> postComment(String videoId, String content,
      {int? ep, String? replyTo}) async {
    final body = <String, dynamic>{'content': content};
    if (ep != null) body['ep'] = ep;
    if (replyTo != null && replyTo.isNotEmpty) {
      body['reply_to'] = replyTo;
      final replyId = int.tryParse(replyTo);
      if (replyId != null) body['reply_to_id'] = replyId;
    }
    await _userCall('POST', '/api/videos/${Uri.encodeComponent(videoId)}/comments',
        body: jsonEncode(body));
  }

  /// 点赞 / 取消点赞：POST/DELETE `/api/videos/{id}/like?ep=`（user）
  Future<void> setLike(String videoId, bool liked, {int? ep}) async {
    final query = ep == null ? '' : '?ep=$ep';
    await _userCall(liked ? 'POST' : 'DELETE',
        '/api/videos/${Uri.encodeComponent(videoId)}/like$query');
  }

  /// 收藏 / 取消收藏：POST/DELETE `/api/videos/{id}/collect?ep=`（user）
  Future<void> setCollect(String videoId, bool collected, {int? ep}) async {
    final query = ep == null ? '' : '?ep=$ep';
    await _userCall(collected ? 'POST' : 'DELETE',
        '/api/videos/${Uri.encodeComponent(videoId)}/collect$query');
  }

  /// 图文发表评论：POST `/api/posts/{id}/comments`（user）
  Future<void> postCommentOnPost(String postId, String content,
      {String? replyTo}) async {
    final body = <String, dynamic>{'content': content};
    if (replyTo != null && replyTo.isNotEmpty) {
      body['reply_to'] = replyTo;
      final replyId = int.tryParse(replyTo);
      if (replyId != null) body['reply_to_id'] = replyId;
    }
    await _userCall(
        'POST', '/api/posts/${Uri.encodeComponent(postId)}/comments',
        body: jsonEncode(body));
  }

  /// 图文点赞 / 取消点赞：POST/DELETE `/api/posts/{id}/like`（user）
  Future<void> setPostLike(String postId, bool liked) async {
    await _userCall(liked ? 'POST' : 'DELETE',
        '/api/posts/${Uri.encodeComponent(postId)}/like');
  }

  /// 图文收藏 / 取消收藏：POST/DELETE `/api/posts/{id}/collect`（user）
  Future<void> setPostCollect(String postId, bool collected) async {
    await _userCall(collected ? 'POST' : 'DELETE',
        '/api/posts/${Uri.encodeComponent(postId)}/collect');
  }

  /// 关注 / 取关：POST/DELETE `/api/users/{uid}/follow`（user）
  Future<void> setFollow(String uid, bool followed) async {
    await _userCall(
        followed ? 'POST' : 'DELETE', '/api/users/${Uri.encodeComponent(uid)}/follow');
  }

  /// 评分：POST `/api/videos/{id}/rating`（user）
  Future<void> rate(String videoId, double score) async {
    await _userCall('POST',
        '/api/videos/${Uri.encodeComponent(videoId)}/rating',
        body: jsonEncode({'score': score}));
  }

  /// 同步观看历史：POST `/api/users/me/history`（user，best-effort，失败吞掉）
  Future<void> syncHistory(String videoId, int ep, Duration position) async {
    try {
      await _userCall(
        'POST',
        '/api/users/me/history',
        body: jsonEncode({
          'video_id': videoId,
          'ep': ep,
          'position': position.inSeconds,
          'position_ms': position.inMilliseconds,
        }),
      );
    } catch (_) {
      // 云端同步为尽力而为，不影响本地播放进度
    }
  }

  /// user 通道写入动作：Bearer token 与 401 / 网络错误由 EdgeClient 统一处理。
  Future<void> _userCall(String method, String path, {String? body}) async {
    await _edge.call(
      'user',
      method,
      path,
      body: body ?? (method == 'POST' ? '{}' : null),
    );
  }

  Future<int> unreadCount() async {
    final data = await _userData(
      'GET',
      '/api/users/me/messages/unread-count',
    );
    return (data['unread'] as num?)?.toInt() ?? 0;
  }

  Future<Paged<HistoryItem>> myHistory(int page, {int size = 20}) {
    return _userPaged(
      '/api/users/me/history',
      page,
      size: size,
      decoder: HistoryItem.fromJson,
    );
  }

  Future<Paged<HistoryItem>> myCollects(int page, {int size = 30}) {
    return _userPaged(
      '/api/users/me/collects',
      page,
      size: size,
      decoder: HistoryItem.fromJson,
    );
  }

  Future<Paged<VideoCard>> myLikes(int page, {int size = 30}) {
    return _userPaged(
      '/api/users/me/likes',
      page,
      size: size,
      decoder: VideoCard.fromJson,
    );
  }

  Future<Paged<FollowUser>> myFollows(int page, {int size = 30}) {
    return _userPaged(
      '/api/users/me/follows',
      page,
      size: size,
      decoder: (j) => FollowUser.fromJson(_flattenFollow(j)),
    );
  }

  /// 推荐信息流：`/api/feed/recommend` 走完整四级回退（明文 GET 优先，兼容
  /// 加密通道不可用的环境）；接口整体不可用时退回首页推荐接口，并把越界页
  /// 钳回第 1 页，避免把「空页」当成功结果返回导致刷短剧直接空屏。
  Future<Paged<VideoCard>> feed(int page) async {
    final target = page < 1 ? 1 : page;
    try {
      final data = await _fallback.getData(
        '/api/feed/recommend',
        scope: 'public',
        query: {'page': '$target'},
      );
      return Paged.from(data: data, decoder: VideoCard.fromJson);
    } catch (_) {
      return _recommendsFallback(target);
    }
  }

  Future<Paged<VideoCard>> _recommendsFallback(int page) async {
    try {
      final rec = await recommends(page);
      if (rec.items.isNotEmpty || page <= 1) return rec;
    } catch (_) {
      if (page <= 1) rethrow;
    }
    // 首页推荐分页较少（如仅 3 页），越界页/失败时改取第 1 页而不是返回空列表
    return recommends(1);
  }

  Future<Map<String, dynamic>> _userData(
    String method,
    String path, {
    String? body,
  }) async {
    final text = await _edge.call('user', method, path, body: body);
    final decoded = _edge.decodeJson(text);
    final data = decoded['data'];
    if (data is! Map) throw const ParseFailure('user data empty');
    return Map<String, dynamic>.from(data);
  }

  Future<Paged<T>> _userPaged<T>(
    String path,
    int page, {
    required int size,
    required T Function(Map<String, dynamic>) decoder,
  }) async {
    final data = await _userData('GET', '$path?page=$page&size=$size');
    return Paged.from(data: data, decoder: decoder);
  }

  /// 关注列表里用户对象可能嵌在 user 字段，也可能平铺（user_id）。
  Map<String, dynamic> _flattenFollow(Map<String, dynamic> json) {
    final raw = json['user'];
    if (raw is Map) {
      final user = Map<String, dynamic>.from(raw);
      user.putIfAbsent('id', () => json['user_id'] ?? 0);
      if (user['sign'] == null) user['sign'] = json['sign'];
      return user;
    }
    if (json['id'] == null && json['user_id'] != null) {
      return {...json, 'id': json['user_id']};
    }
    return json;
  }

  /// 动态应用站点配置（域名/封面 CDN）
  ///
  /// 封面以 `webp` 节点为准：`base` 为投递域名、`hosts` 为可改写的源域名，
  /// 路径加 `.webp` 后返回现有密钥可解的密文图（旧域名 pic.hfdqcn.cn 已无法
  /// 解析，而 cdn_host 固定为主站 huangguoai.com，在部分网络不可达，均不能直接
  /// 作为封面地址）。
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
      final webp = data['webp'];
      if (webp is Map) {
        final rawHosts = webp['hosts'];
        _config.applyWebpDelivery(
          base: webp['base']?.toString() ?? '',
          hosts: rawHosts is List
              ? rawHosts.map((e) => e.toString()).toList()
              : const [],
          enabled: webp['enabled'] != false,
        );
      } else {
        // 未下发 webp 配置时退回 cdn_host（仅当其不是主站）
        final cdnHost = config.cdnHost;
        if (cdnHost != null &&
            cdnHost.isNotEmpty &&
            !cdnHost.contains('huangguoai.com')) {
          _config.coverCdn =
              cdnHost.startsWith('http') ? cdnHost : 'https://$cdnHost';
        }
      }
    } catch (_) {
      // 配置拉取失败则用默认值
    }
  }

  List<Map<String, dynamic>> _extractList(
    Map<String, dynamic> data, [
    List<String>? keys,
  ]) {
    for (final key in keys ?? const ['items', 'list', 'videos']) {
      final value = data[key];
      if (value is List) {
        return value
            .map(_asMap)
            .whereType<Map<String, dynamic>>()
            .toList();
      }
    }
    return const [];
  }

  Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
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
    final inner = data['data'];
    final source = inner is Map ? Map<String, dynamic>.from(inner) : data;
    List<dynamic> rawItems = const [];
    for (final key in const ['items', 'list', 'data', 'records', 'rows', 'comments']) {
      final value = source[key];
      if (value is List) {
        rawItems = value;
        break;
      }
    }
    final rawPagination = source['pagination'] ?? source['page_info'];
    final pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : <String, dynamic>{};
    int? toInt(dynamic v) => v is num
        ? v.toInt()
        : (v is String ? int.tryParse(v.trim()) : null);
    final page = toInt(pagination['page'] ?? pagination['current_page']) ??
        toInt(source['page'] ?? source['current_page']) ??
        1;
    final total = toInt(pagination['total'] ?? pagination['total_count']) ??
        toInt(source['total'] ?? source['count']) ??
        0;
    final size = toInt(pagination['size'] ??
            pagination['per_page'] ??
            pagination['page_size']) ??
        toInt(source['size'] ?? source['per_page']) ??
        (rawItems.isEmpty ? 20 : rawItems.length);
    final pages = toInt(pagination['pages'] ??
            pagination['total_pages'] ??
            pagination['last_page']) ??
        toInt(source['pages'] ?? source['total_pages']) ??
        (total > 0 && size > 0 ? (total + size - 1) ~/ size : 1);
    return Paged(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(decoder)
          .toList(),
      page: page,
      pages: pages,
      total: total,
    );
  }
}
