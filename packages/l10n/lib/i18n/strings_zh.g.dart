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
	late final Translations$login$zh login = Translations$login$zh.internal(_root);
	late final Translations$profile$zh profile = Translations$profile$zh.internal(_root);
	late final Translations$myList$zh myList = Translations$myList$zh.internal(_root);
	late final Translations$settings$zh settings = Translations$settings$zh.internal(_root);
	late final Translations$about$zh about = Translations$about$zh.internal(_root);
	late final Translations$update$zh update = Translations$update$zh.internal(_root);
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

	/// zh: '热门标签'
	String get hotTags => '热门标签';

	/// zh: '联想'
	String get suggest => '联想';

	/// zh: '相关作品'
	String get related => '相关作品';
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

	/// zh: '自动连播'
	String get autoPlayNext => '自动连播';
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

	/// zh: '点击登录'
	String get clickLogin => '点击登录';

	/// zh: '登录后同步云端数据'
	String get loginHint => '登录后同步云端数据';

	/// zh: '欢迎回来'
	String get welcome => '欢迎回来';

	/// zh: '编辑'
	String get edit => '编辑';

	/// zh: '点赞'
	String get like => '点赞';

	/// zh: '收藏'
	String get collect => '收藏';

	/// zh: '关注'
	String get follow => '关注';

	/// zh: '历史'
	String get historyCount => '历史';

	/// zh: '我的内容'
	String get myContent => '我的内容';

	/// zh: '其他'
	String get other => '其他';

	/// zh: '消息中心'
	String get messages => '消息中心';

	/// zh: '推荐信息流'
	String get feed => '推荐信息流';

	/// zh: '切换线路'
	String get switchLine => '切换线路';

	/// zh: '外观主题'
	String get theme => '外观主题';

	/// zh: '检查更新'
	String get checkUpdate => '检查更新';

	/// zh: '关于与站点'
	String get about => '关于与站点';

	/// zh: '退出登录'
	String get logout => '退出登录';

	/// zh: '退出登录'
	String get logoutTitle => '退出登录';

	/// zh: '退出后本地同步的收藏与历史将需重新登录查看。'
	String get logoutContent => '退出后本地同步的收藏与历史将需重新登录查看。';

	/// zh: '退出'
	String get logoutConfirm => '退出';

	/// zh: '已退出'
	String get loggedOut => '已退出';

	/// zh: '请先登录'
	String get pleaseLogin => '请先登录';

	/// zh: '测速中…'
	String get lineMeasuring => '测速中…';

	/// zh: '重新测速'
	String get remeasure => '重新测速';

	/// zh: '点选线路 · 延迟越低越快'
	String get lineSubtitle => '点选线路 · 延迟越低越快';

	/// zh: '使用中'
	String get lineInUse => '使用中';

	/// zh: '超时'
	String get lineTimeout => '超时';

	/// zh: '该线路不可用'
	String get lineUnavailable => '该线路不可用';

	/// zh: '已切换线路'
	String get lineSwitched => '已切换线路';

	/// zh: '测速失败'
	String get lineMeasureFailed => '测速失败';

	/// zh: '暂无数据，请重新测速'
	String get lineNoData => '暂无数据，请重新测速';

	/// zh: '正在测速…'
	String get lineMeasuringWait => '正在测速…';

	/// zh: '已切换主题'
	String get themeSelected => '已切换主题';

	/// zh: '跟随手机旋转'
	String get followPhoneRotation => '跟随手机旋转';

	/// zh: '版本'
	String get version => '版本';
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

// Path: login
class Translations$login$zh {
	Translations$login$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '黄果'
	String get brand => '黄果';

	/// zh: '登录后同步收藏、历史与点赞'
	String get hint => '登录后同步收藏、历史与点赞';

	/// zh: '登录'
	String get tabLogin => '登录';

	/// zh: '注册'
	String get tabRegister => '注册';

	/// zh: '账号'
	String get username => '账号';

	/// zh: '密码'
	String get password => '密码';

	/// zh: '确认密码'
	String get confirmPassword => '确认密码';

	/// zh: '登录'
	String get submit => '登录';

	/// zh: '注册并登录'
	String get submitRegister => '注册并登录';

	/// zh: '请稍候…'
	String get busy => '请稍候…';

	/// zh: '请输入账号和密码'
	String get emptyFields => '请输入账号和密码';

	/// zh: '两次密码不一致'
	String get passwordMismatch => '两次密码不一致';

	/// zh: '登录成功'
	String get success => '登录成功';
}

// Path: profile
class Translations$profile$zh {
	Translations$profile$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '编辑资料'
	String get title => '编辑资料';

	/// zh: '昵称'
	String get nickname => '昵称';

	/// zh: '签名'
	String get sign => '签名';

	/// zh: '简介'
	String get desc => '简介';

	/// zh: '保存资料'
	String get save => '保存资料';

	/// zh: '保存中…'
	String get saving => '保存中…';

	/// zh: '已保存'
	String get saved => '已保存';
}

// Path: myList
class Translations$myList$zh {
	Translations$myList$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '列表'
	String get title => '列表';

	/// zh: '观看历史'
	String get history => '观看历史';

	/// zh: '我的收藏'
	String get collect => '我的收藏';

	/// zh: '我的点赞'
	String get like => '我的点赞';

	/// zh: '我的关注'
	String get follow => '我的关注';

	/// zh: '暂无内容'
	String get empty => '暂无内容';

	/// zh: '请先登录后查看'
	String get needLogin => '请先登录后查看';

	/// zh: '登录后即可查看云端同步的收藏、历史与互动'
	String get loginHint => '登录后即可查看云端同步的收藏、历史与互动';

	/// zh: '去登录'
	String get goLogin => '去登录';

	/// zh: '返回'
	String get back => '返回';

	/// zh: '第'
	String get episodePrefix => '第';

	/// zh: '集'
	String get episodeSuffix => '集';

	/// zh: '看到第'
	String get watchedPrefix => '看到第';

	/// zh: '作者'
	String get author => '作者';

	/// zh: '评分'
	String get score => '评分';

	/// zh: '登录已失效，请重新登录'
	String get loginExpired => '登录已失效，请重新登录';

	/// zh: '加载失败，点击重试'
	String get loadFailed => '加载失败，点击重试';
}

// Path: settings
class Translations$settings$zh {
	Translations$settings$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '良好'
	String get lineGood => '良好';

	/// zh: '一般'
	String get lineMid => '一般';

	/// zh: '慢速'
	String get lineSlow => '慢速';

	/// zh: '毫秒'
	String get latencyUnit => '毫秒';
}

// Path: about
class Translations$about$zh {
	Translations$about$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '关于与站点'
	String get title => '关于与站点';

	/// zh: '黄果短剧'
	String get brand => '黄果短剧';

	/// zh: '入口'
	String get entries => '入口';

	/// zh: '专题合集'
	String get topics => '专题合集';

	/// zh: '图文资讯'
	String get posts => '图文资讯';

	/// zh: '推荐信息流'
	String get feed => '推荐信息流';

	/// zh: '排行榜'
	String get rank => '排行榜';

	/// zh: '免责声明'
	String get disclaimerTitle => '免责声明';

	/// zh: '本应用为开源学习项目，内容来自公开网络，仅供个人学习交流，请勿用于商业用途。'
	String get disclaimer => '本应用为开源学习项目，内容来自公开网络，仅供个人学习交流，请勿用于商业用途。';
}

// Path: update
class Translations$update$zh {
	Translations$update$zh.internal(this._root);

	final Translations _root; // ignore: unused_field

	// Translations

	/// zh: '检查更新'
	String get title => '检查更新';

	/// zh: '已是最新版本'
	String get latest => '已是最新版本';

	/// zh: '检查中…'
	String get checking => '检查中…';

	/// zh: '检查更新失败'
	String get failed => '检查更新失败';

	/// zh: '发现新版本'
	String get available => '发现新版本';

	/// zh: '仅 Android 正式包支持应用内更新'
	String get androidOnly => '仅 Android 正式包支持应用内更新';

	/// zh: '立即更新'
	String get download => '立即更新';

	/// zh: '稍后'
	String get later => '稍后';

	/// zh: '没有对应安装包'
	String get noAsset => '没有对应安装包';

	/// zh: '忽略此版本'
	String get ignore => '忽略此版本';

	/// zh: '立即安装'
	String get install => '立即安装';

	/// zh: '正在安装…'
	String get installing => '正在安装…';

	/// zh: '正在下载更新'
	String get downloading => '正在下载更新';

	/// zh: '下载完成'
	String get downloaded => '下载完成';

	/// zh: '后台下载'
	String get background => '后台下载';

	/// zh: '取消下载'
	String get cancel => '取消下载';

	/// zh: '重试'
	String get retry => '重试';

	/// zh: '仅 Wi-Fi 自动下载'
	String get wifiOnly => '仅 Wi-Fi 自动下载';

	/// zh: '当前非 Wi-Fi，已暂停自动下载，连接 Wi-Fi 后将自动继续'
	String get waitingWifi => '当前非 Wi-Fi，已暂停自动下载，连接 Wi-Fi 后将自动继续';

	/// zh: '使用移动网络下载'
	String get downloadMobile => '使用移动网络下载';

	/// zh: '已缓存安装包，可直接安装'
	String get cacheReuse => '已缓存安装包，可直接安装';

	/// zh: '需要安装权限'
	String get permissionTitle => '需要安装权限';

	/// zh: '安装新版本需要开启「允许安装未知应用」权限，请在系统设置中开启后返回。'
	String get permissionContent => '安装新版本需要开启「允许安装未知应用」权限，请在系统设置中开启后返回。';

	/// zh: '去设置'
	String get goSettings => '去设置';

	/// zh: '当前版本'
	String get currentVersion => '当前版本';

	/// zh: '最新版本'
	String get latestVersion => '最新版本';

	/// zh: '下载失败，请重试'
	String get downloadFailed => '下载失败，请重试';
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
			'search.hotTags' => '热门标签',
			'search.suggest' => '联想',
			'search.related' => '相关作品',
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
			'player.autoPlayNext' => '自动连播',
			'rank.hot' => '热播榜',
			'rank.recommend' => '推荐榜',
			'rank.potential' => '潜力榜',
			'mine.login' => '登录',
			'mine.history' => '观看历史',
			'mine.favorites' => '我的收藏',
			'mine.likes' => '我的点赞',
			'mine.settings' => '设置',
			'mine.guest' => '未登录',
			'mine.clickLogin' => '点击登录',
			'mine.loginHint' => '登录后同步云端数据',
			'mine.welcome' => '欢迎回来',
			'mine.edit' => '编辑',
			'mine.like' => '点赞',
			'mine.collect' => '收藏',
			'mine.follow' => '关注',
			'mine.historyCount' => '历史',
			'mine.myContent' => '我的内容',
			'mine.other' => '其他',
			'mine.messages' => '消息中心',
			'mine.feed' => '推荐信息流',
			'mine.switchLine' => '切换线路',
			'mine.theme' => '外观主题',
			'mine.checkUpdate' => '检查更新',
			'mine.about' => '关于与站点',
			'mine.logout' => '退出登录',
			'mine.logoutTitle' => '退出登录',
			'mine.logoutContent' => '退出后本地同步的收藏与历史将需重新登录查看。',
			'mine.logoutConfirm' => '退出',
			'mine.loggedOut' => '已退出',
			'mine.pleaseLogin' => '请先登录',
			'mine.lineMeasuring' => '测速中…',
			'mine.remeasure' => '重新测速',
			'mine.lineSubtitle' => '点选线路 · 延迟越低越快',
			'mine.lineInUse' => '使用中',
			'mine.lineTimeout' => '超时',
			'mine.lineUnavailable' => '该线路不可用',
			'mine.lineSwitched' => '已切换线路',
			'mine.lineMeasureFailed' => '测速失败',
			'mine.lineNoData' => '暂无数据，请重新测速',
			'mine.lineMeasuringWait' => '正在测速…',
			'mine.themeSelected' => '已切换主题',
			'mine.followPhoneRotation' => '跟随手机旋转',
			'mine.version' => '版本',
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
			'login.brand' => '黄果',
			'login.hint' => '登录后同步收藏、历史与点赞',
			'login.tabLogin' => '登录',
			'login.tabRegister' => '注册',
			'login.username' => '账号',
			'login.password' => '密码',
			'login.confirmPassword' => '确认密码',
			'login.submit' => '登录',
			'login.submitRegister' => '注册并登录',
			'login.busy' => '请稍候…',
			'login.emptyFields' => '请输入账号和密码',
			'login.passwordMismatch' => '两次密码不一致',
			'login.success' => '登录成功',
			'profile.title' => '编辑资料',
			'profile.nickname' => '昵称',
			'profile.sign' => '签名',
			'profile.desc' => '简介',
			'profile.save' => '保存资料',
			'profile.saving' => '保存中…',
			'profile.saved' => '已保存',
			'myList.title' => '列表',
			'myList.history' => '观看历史',
			'myList.collect' => '我的收藏',
			'myList.like' => '我的点赞',
			'myList.follow' => '我的关注',
			'myList.empty' => '暂无内容',
			'myList.needLogin' => '请先登录后查看',
			'myList.loginHint' => '登录后即可查看云端同步的收藏、历史与互动',
			'myList.goLogin' => '去登录',
			'myList.back' => '返回',
			'myList.episodePrefix' => '第',
			'myList.episodeSuffix' => '集',
			'myList.watchedPrefix' => '看到第',
			'myList.author' => '作者',
			'myList.score' => '评分',
			'myList.loginExpired' => '登录已失效，请重新登录',
			'myList.loadFailed' => '加载失败，点击重试',
			'settings.lineGood' => '良好',
			'settings.lineMid' => '一般',
			'settings.lineSlow' => '慢速',
			'settings.latencyUnit' => '毫秒',
			'about.title' => '关于与站点',
			'about.brand' => '黄果短剧',
			'about.entries' => '入口',
			'about.topics' => '专题合集',
			'about.posts' => '图文资讯',
			'about.feed' => '推荐信息流',
			'about.rank' => '排行榜',
			'about.disclaimerTitle' => '免责声明',
			'about.disclaimer' => '本应用为开源学习项目，内容来自公开网络，仅供个人学习交流，请勿用于商业用途。',
			'update.title' => '检查更新',
			'update.latest' => '已是最新版本',
			'update.checking' => '检查中…',
			'update.failed' => '检查更新失败',
			'update.available' => '发现新版本',
			'update.androidOnly' => '仅 Android 正式包支持应用内更新',
			'update.download' => '立即更新',
			'update.later' => '稍后',
			'update.noAsset' => '没有对应安装包',
			'update.ignore' => '忽略此版本',
			'update.install' => '立即安装',
			'update.installing' => '正在安装…',
			'update.downloading' => '正在下载更新',
			'update.downloaded' => '下载完成',
			'update.background' => '后台下载',
			'update.cancel' => '取消下载',
			'update.retry' => '重试',
			'update.wifiOnly' => '仅 Wi-Fi 自动下载',
			'update.waitingWifi' => '当前非 Wi-Fi，已暂停自动下载，连接 Wi-Fi 后将自动继续',
			'update.downloadMobile' => '使用移动网络下载',
			'update.cacheReuse' => '已缓存安装包，可直接安装',
			'update.permissionTitle' => '需要安装权限',
			'update.permissionContent' => '安装新版本需要开启「允许安装未知应用」权限，请在系统设置中开启后返回。',
			'update.goSettings' => '去设置',
			'update.currentVersion' => '当前版本',
			'update.latestVersion' => '最新版本',
			'update.downloadFailed' => '下载失败，请重试',
			_ => null,
		};
	}
}
