///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsZh = Translations; // ignore: unused_element
class Translations with BaseTranslations<AppLocale, Translations> {
	/// Returns the current translations of the given [context].
	///
	/// Usage:
	/// final t = Translations.of(context);
	static Translations of(BuildContext context) => InheritedLocaleData.of<AppLocale, Translations>(context).translations;

	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	Translations({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.zh,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <zh>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final Translations _root = this; // ignore: unused_field

	Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => Translations(meta: meta ?? this.$meta);

	// Translations

	/// zh: '黄果短剧'
	String get appName => '黄果短剧';

	late final Translations$nav$zh nav = Translations$nav$zh.internal(_root);
	late final Translations$home$zh home = Translations$home$zh.internal(_root);
	late final Translations$search$zh search = Translations$search$zh.internal(_root);
	late final Translations$detail$zh detail = Translations$detail$zh.internal(_root);
	late final Translations$player$zh player = Translations$player$zh.internal(_root);
	late final Translations$rank$zh rank = Translations$rank$zh.internal(_root);
	late final Translations$mine$zh mine = Translations$mine$zh.internal(_root);
	late final Translations$common$zh common = Translations$common$zh.internal(_root);
	late final Translations$discover$zh discover = Translations$discover$zh.internal(_root);
	late final Translations$feed$zh feed = Translations$feed$zh.internal(_root);
	late final Translations$posts$zh posts = Translations$posts$zh.internal(_root);
	late final Translations$tag$zh tag = Translations$tag$zh.internal(_root);
	late final Translations$auth$zh auth = Translations$auth$zh.internal(_root);
	late final Translations$account$zh account = Translations$account$zh.internal(_root);
	late final Translations$settings$zh settings = Translations$settings$zh.internal(_root);
}

// Path: nav
class Translations$nav$zh {
	Translations$nav$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '首页'
	String get home => '首页';

	/// zh: '发现'
	String get discover => '发现';

	/// zh: '榜单'
	String get rank => '榜单';

	/// zh: '专题'
	String get topic => '专题';

	/// zh: '我的'
	String get mine => '我的';

	/// zh: '短剧'
	String get drama => '短剧';

	/// zh: '刷短剧'
	String get swipe => '刷短剧';
}

// Path: home
class Translations$home$zh {
	Translations$home$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '焦点推荐'
	String get banner => '焦点推荐';

	/// zh: '精选推荐'
	String get featured => '精选推荐';

	/// zh: '最近上新'
	String get latest => '最近上新';

	/// zh: '更多'
	String get more => '更多';

	/// zh: '查看全部'
	String get seeAll => '查看全部';

	/// zh: '原创精选'
	String get original => '原创精选';

	/// zh: '热播榜单'
	String get hot => '热播榜单';

	/// zh: '专题精选'
	String get topics => '专题精选';
}

// Path: search
class Translations$search$zh {
	Translations$search$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '搜索剧名或标签'
	String get hint => '搜索剧名或标签';

	/// zh: '热门搜索'
	String get hot => '热门搜索';

	/// zh: '搜索结果'
	String get result => '搜索结果';

	/// zh: '没有找到相关内容'
	String get empty => '没有找到相关内容';

	/// zh: '最近搜索'
	String get recent => '最近搜索';

	/// zh: '清空'
	String get clear => '清空';
}

// Path: detail
class Translations$detail$zh {
	Translations$detail$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '选集'
	String get episodes => '选集';

	/// zh: '简介'
	String get intro => '简介';

	/// zh: '相关推荐'
	String get related => '相关推荐';

	/// zh: '立即播放'
	String get play => '立即播放';

	/// zh: '评分'
	String get score => '评分';

	/// zh: '已完结'
	String get finished => '已完结';

	/// zh: '连载中'
	String get ongoing => '连载中';
}

// Path: player
class Translations$player$zh {
	Translations$player$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '倍速'
	String get speed => '倍速';

	/// zh: '全屏'
	String get fullscreen => '全屏';

	/// zh: '下一集'
	String get next => '下一集';

	/// zh: '上一集'
	String get prev => '上一集';

	/// zh: '重新解析'
	String get retry => '重新解析';

	/// zh: '直连失败，正在切换备用线路'
	String get directFailed => '直连失败，正在切换备用线路';

	/// zh: '横屏观看'
	String get landscape => '横屏观看';

	/// zh: '竖屏观看'
	String get portrait => '竖屏观看';
}

// Path: rank
class Translations$rank$zh {
	Translations$rank$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '热播榜'
	String get hot => '热播榜';

	/// zh: '推荐榜'
	String get recommend => '推荐榜';

	/// zh: '潜力榜'
	String get potential => '潜力榜';
}

// Path: mine
class Translations$mine$zh {
	Translations$mine$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '登录'
	String get login => '登录';

	/// zh: '观看历史'
	String get history => '观看历史';

	/// zh: '我的收藏'
	String get favorites => '我的收藏';

	/// zh: '我的点赞'
	String get likes => '我的点赞';

	/// zh: '设置'
	String get settings => '设置';

	/// zh: '未登录'
	String get guest => '未登录';

	/// zh: '登录后同步收藏、历史与点赞'
	String get loginHint => '登录后同步收藏、历史与点赞';

	/// zh: '编辑资料'
	String get editProfile => '编辑资料';

	/// zh: '我的内容'
	String get myContent => '我的内容';

	/// zh: '其他'
	String get other => '其他';

	/// zh: '我的关注'
	String get follows => '我的关注';

	/// zh: '消息中心'
	String get messages => '消息中心';

	/// zh: '外观主题'
	String get theme => '外观主题';

	/// zh: '切换线路'
	String get line => '切换线路';

	/// zh: '关于与站点'
	String get about => '关于与站点';

	/// zh: '退出登录'
	String get logout => '退出登录';

	/// zh: '确定退出当前账号？'
	String get logoutConfirm => '确定退出当前账号？';

	/// zh: '请先登录'
	String get notLoggedIn => '请先登录';

	/// zh: '推荐信息流'
	String get recommendFeed => '推荐信息流';
}

// Path: common
class Translations$common$zh {
	Translations$common$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '加载中...'
	String get loading => '加载中...';

	/// zh: '加载失败，请重试'
	String get error => '加载失败，请重试';

	/// zh: '重试'
	String get retry => '重试';

	/// zh: '暂无数据'
	String get empty => '暂无数据';

	/// zh: '设置'
	String get settings => '设置';

	/// zh: '语言'
	String get language => '语言';

	/// zh: '主题'
	String get theme => '主题';

	/// zh: '跟随系统'
	String get followSystem => '跟随系统';

	/// zh: '浅色'
	String get light => '浅色';

	/// zh: '深色'
	String get dark => '深色';

	/// zh: '加载更多'
	String get loadMore => '加载更多';

	/// zh: '没有更多了'
	String get noMore => '没有更多了';
}

// Path: discover
class Translations$discover$zh {
	Translations$discover$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '分类'
	String get categories => '分类';

	/// zh: '榜单'
	String get ranks => '榜单';

	/// zh: '专题'
	String get topics => '专题';

	/// zh: '图文'
	String get posts => '图文';

	/// zh: '消息'
	String get messages => '消息';
}

// Path: feed
class Translations$feed$zh {
	Translations$feed$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '上下滑动切换'
	String get hint => '上下滑动切换';

	/// zh: '倍速播放中'
	String get longPressSpeed => '倍速播放中';

	/// zh: '下一集'
	String get nextEpisode => '下一集';

	/// zh: '没有更多了'
	String get noMore => '没有更多了';
}

// Path: posts
class Translations$posts$zh {
	Translations$posts$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '暂无图文'
	String get empty => '暂无图文';
}

// Path: tag
class Translations$tag$zh {
	Translations$tag$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '相关短剧'
	String get filtered => '相关短剧';

	/// zh: '该标签下暂无作品'
	String get empty => '该标签下暂无作品';

	/// zh: '部作品'
	String get unit => '部作品';
}

// Path: auth
class Translations$auth$zh {
	Translations$auth$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '登录'
	String get login => '登录';

	/// zh: '注册'
	String get register => '注册';

	/// zh: '账号'
	String get username => '账号';

	/// zh: '密码'
	String get password => '密码';

	/// zh: '确认密码'
	String get confirmPassword => '确认密码';

	/// zh: '登录'
	String get loginAction => '登录';

	/// zh: '注册并登录'
	String get registerAction => '注册并登录';

	/// zh: '登录后同步收藏、历史与点赞'
	String get hint => '登录后同步收藏、历史与点赞';

	/// zh: '请输入账号和密码'
	String get required => '请输入账号和密码';

	/// zh: '两次密码不一致'
	String get mismatch => '两次密码不一致';

	/// zh: '成功'
	String get success => '成功';
}

// Path: account
class Translations$account$zh {
	Translations$account$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '昵称'
	String get nickname => '昵称';

	/// zh: '签名'
	String get sign => '签名';

	/// zh: '简介'
	String get desc => '简介';

	/// zh: '保存资料'
	String get save => '保存资料';

	/// zh: '已保存'
	String get saved => '已保存';

	/// zh: '点赞'
	String get like => '点赞';

	/// zh: '收藏'
	String get collect => '收藏';

	/// zh: '关注'
	String get follow => '关注';

	/// zh: '历史'
	String get history => '历史';

	/// zh: '暂无内容'
	String get empty => '暂无内容';

	/// zh: '登录后查看'
	String get needLogin => '登录后查看';

	/// zh: '切换账号'
	String get kSwitch => '切换账号';
}

// Path: settings
class Translations$settings$zh {
	Translations$settings$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '设置'
	String get title => '设置';

	/// zh: '语言'
	String get language => '语言';

	/// zh: '外观主题'
	String get theme => '外观主题';

	/// zh: '切换线路'
	String get line => '切换线路';

	/// zh: '延迟越低越快'
	String get lineHint => '延迟越低越快';

	/// zh: '当前线路'
	String get currentLine => '当前线路';

	/// zh: '重新测速'
	String get reprobe => '重新测速';

	/// zh: '测速中...'
	String get testing => '测速中...';

	/// zh: '切换线路'
	String get switchLine => '切换线路';

	/// zh: '清除本地缓存'
	String get clearCache => '清除本地缓存';

	/// zh: '清除封面缓存、搜索历史与播放进度？'
	String get clearCacheConfirm => '清除封面缓存、搜索历史与播放进度？';

	/// zh: '缓存已清除'
	String get cacheCleared => '缓存已清除';

	/// zh: '关于'
	String get about => '关于';

	/// zh: '非官方开源客户端，内容版权归原站点所有。'
	String get aboutText => '非官方开源客户端，内容版权归原站点所有。';

	/// zh: '版本'
	String get version => '版本';

	/// zh: '系统'
	String get system => '系统';
}

/// The flat map containing all translations for locale <zh>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appName' => '黄果短剧',
			'nav.home' => '首页',
			'nav.discover' => '发现',
			'nav.rank' => '榜单',
			'nav.topic' => '专题',
			'nav.mine' => '我的',
			'nav.drama' => '短剧',
			'nav.swipe' => '刷短剧',
			'home.banner' => '焦点推荐',
			'home.featured' => '精选推荐',
			'home.latest' => '最近上新',
			'home.more' => '更多',
			'home.seeAll' => '查看全部',
			'home.original' => '原创精选',
			'home.hot' => '热播榜单',
			'home.topics' => '专题精选',
			'search.hint' => '搜索剧名或标签',
			'search.hot' => '热门搜索',
			'search.result' => '搜索结果',
			'search.empty' => '没有找到相关内容',
			'search.recent' => '最近搜索',
			'search.clear' => '清空',
			'detail.episodes' => '选集',
			'detail.intro' => '简介',
			'detail.related' => '相关推荐',
			'detail.play' => '立即播放',
			'detail.score' => '评分',
			'detail.finished' => '已完结',
			'detail.ongoing' => '连载中',
			'player.speed' => '倍速',
			'player.fullscreen' => '全屏',
			'player.next' => '下一集',
			'player.prev' => '上一集',
			'player.retry' => '重新解析',
			'player.directFailed' => '直连失败，正在切换备用线路',
			'player.landscape' => '横屏观看',
			'player.portrait' => '竖屏观看',
			'rank.hot' => '热播榜',
			'rank.recommend' => '推荐榜',
			'rank.potential' => '潜力榜',
			'mine.login' => '登录',
			'mine.history' => '观看历史',
			'mine.favorites' => '我的收藏',
			'mine.likes' => '我的点赞',
			'mine.settings' => '设置',
			'mine.guest' => '未登录',
			'mine.loginHint' => '登录后同步收藏、历史与点赞',
			'mine.editProfile' => '编辑资料',
			'mine.myContent' => '我的内容',
			'mine.other' => '其他',
			'mine.follows' => '我的关注',
			'mine.messages' => '消息中心',
			'mine.theme' => '外观主题',
			'mine.line' => '切换线路',
			'mine.about' => '关于与站点',
			'mine.logout' => '退出登录',
			'mine.logoutConfirm' => '确定退出当前账号？',
			'mine.notLoggedIn' => '请先登录',
			'mine.recommendFeed' => '推荐信息流',
			'common.loading' => '加载中...',
			'common.error' => '加载失败，请重试',
			'common.retry' => '重试',
			'common.empty' => '暂无数据',
			'common.settings' => '设置',
			'common.language' => '语言',
			'common.theme' => '主题',
			'common.followSystem' => '跟随系统',
			'common.light' => '浅色',
			'common.dark' => '深色',
			'common.loadMore' => '加载更多',
			'common.noMore' => '没有更多了',
			'discover.categories' => '分类',
			'discover.ranks' => '榜单',
			'discover.topics' => '专题',
			'discover.posts' => '图文',
			'discover.messages' => '消息',
			'feed.hint' => '上下滑动切换',
			'feed.longPressSpeed' => '倍速播放中',
			'feed.nextEpisode' => '下一集',
			'feed.noMore' => '没有更多了',
			'posts.empty' => '暂无图文',
			'tag.filtered' => '相关短剧',
			'tag.empty' => '该标签下暂无作品',
			'tag.unit' => '部作品',
			'auth.login' => '登录',
			'auth.register' => '注册',
			'auth.username' => '账号',
			'auth.password' => '密码',
			'auth.confirmPassword' => '确认密码',
			'auth.loginAction' => '登录',
			'auth.registerAction' => '注册并登录',
			'auth.hint' => '登录后同步收藏、历史与点赞',
			'auth.required' => '请输入账号和密码',
			'auth.mismatch' => '两次密码不一致',
			'auth.success' => '成功',
			'account.nickname' => '昵称',
			'account.sign' => '签名',
			'account.desc' => '简介',
			'account.save' => '保存资料',
			'account.saved' => '已保存',
			'account.like' => '点赞',
			'account.collect' => '收藏',
			'account.follow' => '关注',
			'account.history' => '历史',
			'account.empty' => '暂无内容',
			'account.needLogin' => '登录后查看',
			'account.kSwitch' => '切换账号',
			'settings.title' => '设置',
			'settings.language' => '语言',
			'settings.theme' => '外观主题',
			'settings.line' => '切换线路',
			'settings.lineHint' => '延迟越低越快',
			'settings.currentLine' => '当前线路',
			'settings.reprobe' => '重新测速',
			'settings.testing' => '测速中...',
			'settings.switchLine' => '切换线路',
			'settings.clearCache' => '清除本地缓存',
			'settings.clearCacheConfirm' => '清除封面缓存、搜索历史与播放进度？',
			'settings.cacheCleared' => '缓存已清除',
			'settings.about' => '关于',
			'settings.aboutText' => '非官方开源客户端，内容版权归原站点所有。',
			'settings.version' => '版本',
			'settings.system' => '系统',
			_ => null,
		};
	}
}
