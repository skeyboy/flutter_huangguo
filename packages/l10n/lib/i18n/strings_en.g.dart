///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:slang/generated.dart';
import 'strings.g.dart';

// Path: <root>
class TranslationsEn extends Translations with BaseTranslations<AppLocale, Translations> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [AppLocale.build] is preferred.
	TranslationsEn({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<AppLocale, Translations>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: AppLocale.en,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ),
		  super(cardinalResolver: cardinalResolver, ordinalResolver: ordinalResolver) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <en>.
	final TranslationMetadata<AppLocale, Translations> _meta;
	@override TranslationMetadata<AppLocale, Translations> get $meta => _meta;

	/// Access flat map
	@override dynamic operator[](String key) => _meta.getTranslation(key) ?? super[key];

	late final TranslationsEn _root = this; // ignore: unused_field

	@override 
	TranslationsEn $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) => TranslationsEn(meta: meta ?? this.$meta);

	// Translations
	@override String get appName => 'Huangguo Drama';
	@override late final _Translations$nav$en nav = _Translations$nav$en._(_root);
	@override late final _Translations$home$en home = _Translations$home$en._(_root);
	@override late final _Translations$search$en search = _Translations$search$en._(_root);
	@override late final _Translations$detail$en detail = _Translations$detail$en._(_root);
	@override late final _Translations$player$en player = _Translations$player$en._(_root);
	@override late final _Translations$rank$en rank = _Translations$rank$en._(_root);
	@override late final _Translations$mine$en mine = _Translations$mine$en._(_root);
	@override late final _Translations$common$en common = _Translations$common$en._(_root);
	@override late final _Translations$discover$en discover = _Translations$discover$en._(_root);
	@override late final _Translations$feed$en feed = _Translations$feed$en._(_root);
	@override late final _Translations$posts$en posts = _Translations$posts$en._(_root);
	@override late final _Translations$tag$en tag = _Translations$tag$en._(_root);
	@override late final _Translations$login$en login = _Translations$login$en._(_root);
	@override late final _Translations$profile$en profile = _Translations$profile$en._(_root);
	@override late final _Translations$myList$en myList = _Translations$myList$en._(_root);
	@override late final _Translations$settings$en settings = _Translations$settings$en._(_root);
	@override late final _Translations$about$en about = _Translations$about$en._(_root);
	@override late final _Translations$update$en update = _Translations$update$en._(_root);
}

// Path: nav
class _Translations$nav$en extends Translations$nav$zh {
	_Translations$nav$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get home => 'Home';
	@override String get discover => 'Discover';
	@override String get rank => 'Ranks';
	@override String get topic => 'Topics';
	@override String get mine => 'Mine';
	@override String get drama => 'Dramas';
	@override String get swipe => 'Shorts';
}

// Path: home
class _Translations$home$en extends Translations$home$zh {
	_Translations$home$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get banner => 'Featured';
	@override String get featured => 'Recommended';
	@override String get latest => 'Latest';
	@override String get more => 'More';
	@override String get seeAll => 'See all';
	@override String get original => 'Originals';
	@override String get hot => 'Hot';
	@override String get topics => 'Topics';
}

// Path: search
class _Translations$search$en extends Translations$search$zh {
	_Translations$search$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get hint => 'Search drama or tag';
	@override String get hot => 'Trending';
	@override String get result => 'Results';
	@override String get empty => 'Nothing found';
	@override String get recent => 'Recent';
	@override String get clear => 'Clear';
	@override String get hotTags => 'Popular tags';
	@override String get suggest => 'Suggestions';
	@override String get related => 'Related videos';
}

// Path: detail
class _Translations$detail$en extends Translations$detail$zh {
	_Translations$detail$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get episodes => 'Episodes';
	@override String get intro => 'Synopsis';
	@override String get related => 'Related';
	@override String get play => 'Play now';
	@override String get score => 'Score';
	@override String get finished => 'Completed';
	@override String get ongoing => 'Ongoing';
}

// Path: player
class _Translations$player$en extends Translations$player$zh {
	_Translations$player$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get speed => 'Speed';
	@override String get fullscreen => 'Fullscreen';
	@override String get next => 'Next';
	@override String get prev => 'Previous';
	@override String get retry => 'Retry';
	@override String get directFailed => 'Direct connection failed, switching to backup';
	@override String get landscape => 'Landscape';
	@override String get portrait => 'Portrait';
	@override String get autoPlayNext => 'Auto play next';
}

// Path: rank
class _Translations$rank$en extends Translations$rank$zh {
	_Translations$rank$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get hot => 'Hot';
	@override String get recommend => 'Recommended';
	@override String get potential => 'Potential';
}

// Path: mine
class _Translations$mine$en extends Translations$mine$zh {
	_Translations$mine$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get login => 'Sign in';
	@override String get history => 'History';
	@override String get favorites => 'Favorites';
	@override String get likes => 'Likes';
	@override String get settings => 'Settings';
	@override String get guest => 'Guest';
	@override String get clickLogin => 'Tap to sign in';
	@override String get loginHint => 'Sync your cloud data after signing in';
	@override String get welcome => 'Welcome back';
	@override String get edit => 'Edit';
	@override String get like => 'Likes';
	@override String get collect => 'Saved';
	@override String get follow => 'Following';
	@override String get historyCount => 'History';
	@override String get myContent => 'My content';
	@override String get other => 'More';
	@override String get messages => 'Messages';
	@override String get feed => 'Recommended feed';
	@override String get switchLine => 'Switch endpoint';
	@override String get theme => 'Appearance';
	@override String get checkUpdate => 'Check for updates';
	@override String get about => 'About & sites';
	@override String get logout => 'Sign out';
	@override String get logoutTitle => 'Sign out';
	@override String get logoutContent => 'Saved items and history will need sign-in again.';
	@override String get logoutConfirm => 'Sign out';
	@override String get loggedOut => 'Signed out';
	@override String get pleaseLogin => 'Please sign in first';
	@override String get lineMeasuring => 'Measuring…';
	@override String get remeasure => 'Re-measure';
	@override String get lineSubtitle => 'Pick an endpoint · lower latency is faster';
	@override String get lineInUse => 'In use';
	@override String get lineTimeout => 'Timeout';
	@override String get lineUnavailable => 'Endpoint unavailable';
	@override String get lineSwitched => 'Endpoint switched';
	@override String get lineMeasureFailed => 'Measurement failed';
	@override String get lineNoData => 'No data, please re-measure';
	@override String get lineMeasuringWait => 'Measuring endpoints…';
	@override String get themeSelected => 'Theme updated';
	@override String get followPhoneRotation => 'Follow phone rotation';
	@override String get version => 'Version';
}

// Path: common
class _Translations$common$en extends Translations$common$zh {
	_Translations$common$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get loading => 'Loading...';
	@override String get error => 'Failed to load, please retry';
	@override String get retry => 'Retry';
	@override String get empty => 'No data';
	@override String get settings => 'Settings';
	@override String get language => 'Language';
	@override String get theme => 'Theme';
	@override String get followSystem => 'System';
	@override String get light => 'Light';
	@override String get dark => 'Dark';
	@override String get loadMore => 'Load more';
	@override String get noMore => 'No more items';
}

// Path: discover
class _Translations$discover$en extends Translations$discover$zh {
	_Translations$discover$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get categories => 'Categories';
	@override String get ranks => 'Ranks';
	@override String get topics => 'Topics';
	@override String get posts => 'Posts';
	@override String get messages => 'Messages';
}

// Path: feed
class _Translations$feed$en extends Translations$feed$zh {
	_Translations$feed$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get hint => 'Swipe up/down';
	@override String get longPressSpeed => 'Fast playback';
	@override String get nextEpisode => 'Next episode';
	@override String get noMore => 'No more items';
}

// Path: posts
class _Translations$posts$en extends Translations$posts$zh {
	_Translations$posts$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get empty => 'No posts';
}

// Path: tag
class _Translations$tag$en extends Translations$tag$zh {
	_Translations$tag$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get filtered => 'Related dramas';
	@override String get empty => 'No dramas under this tag';
	@override String get unit => 'works';
}

// Path: login
class _Translations$login$en extends Translations$login$zh {
	_Translations$login$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get brand => 'Huangguo';
	@override String get hint => 'Sign in to sync favorites, history and likes';
	@override String get tabLogin => 'Sign in';
	@override String get tabRegister => 'Register';
	@override String get username => 'Account';
	@override String get password => 'Password';
	@override String get confirmPassword => 'Confirm password';
	@override String get submit => 'Sign in';
	@override String get submitRegister => 'Register & sign in';
	@override String get busy => 'Please wait…';
	@override String get emptyFields => 'Enter account and password';
	@override String get passwordMismatch => 'Passwords do not match';
	@override String get success => 'Signed in';
}

// Path: profile
class _Translations$profile$en extends Translations$profile$zh {
	_Translations$profile$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Edit profile';
	@override String get nickname => 'Nickname';
	@override String get sign => 'Signature';
	@override String get desc => 'Bio';
	@override String get save => 'Save profile';
	@override String get saving => 'Saving…';
	@override String get saved => 'Saved';
}

// Path: myList
class _Translations$myList$en extends Translations$myList$zh {
	_Translations$myList$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'List';
	@override String get history => 'Watch history';
	@override String get collect => 'My favorites';
	@override String get like => 'My likes';
	@override String get follow => 'My follows';
	@override String get empty => 'Nothing here yet';
	@override String get needLogin => 'Please sign in to view';
	@override String get loginHint => 'Sign in to see your synced favorites, history and interactions';
	@override String get goLogin => 'Sign in';
	@override String get back => 'Back';
	@override String get episodePrefix => 'Ep ';
	@override String get episodeSuffix => '';
	@override String get watchedPrefix => 'Up to ep ';
	@override String get author => 'Creator';
	@override String get score => 'Score';
	@override String get loginExpired => 'Session expired, please sign in again';
	@override String get loadFailed => 'Failed to load, tap to retry';
}

// Path: settings
class _Translations$settings$en extends Translations$settings$zh {
	_Translations$settings$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get lineGood => 'Good';
	@override String get lineMid => 'Fair';
	@override String get lineSlow => 'Slow';
	@override String get latencyUnit => 'ms';
}

// Path: about
class _Translations$about$en extends Translations$about$zh {
	_Translations$about$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'About & sites';
	@override String get brand => 'Huangguo Drama';
	@override String get entries => 'Entries';
	@override String get topics => 'Topics';
	@override String get posts => 'Posts';
	@override String get feed => 'Recommended feed';
	@override String get rank => 'Ranks';
	@override String get disclaimerTitle => 'Disclaimer';
	@override String get disclaimer => 'An open-source learning project. Content comes from public sources and is for personal study only.';
}

// Path: update
class _Translations$update$en extends Translations$update$zh {
	_Translations$update$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Check for updates';
	@override String get latest => 'Already up to date';
	@override String get checking => 'Checking…';
	@override String get failed => 'Update check failed';
	@override String get available => 'New version available';
	@override String get androidOnly => 'In-app updates are only available on Android builds';
	@override String get download => 'Update now';
	@override String get later => 'Later';
	@override String get noAsset => 'No matching package found';
	@override String get ignore => 'Ignore this version';
	@override String get install => 'Install now';
	@override String get installing => 'Installing…';
	@override String get downloading => 'Downloading update';
	@override String get downloaded => 'Download complete';
	@override String get background => 'Download in background';
	@override String get cancel => 'Cancel download';
	@override String get retry => 'Retry';
	@override String get wifiOnly => 'Auto-download on Wi-Fi only';
	@override String get waitingWifi => 'Not on Wi-Fi. Download will resume automatically when Wi-Fi is available';
	@override String get downloadMobile => 'Use mobile data';
	@override String get cacheReuse => 'Cached package found, ready to install';
	@override String get permissionTitle => 'Install permission required';
	@override String get permissionContent => 'To install a new version, enable "Allow installation of unknown apps" in system settings, then come back.';
	@override String get goSettings => 'Open settings';
	@override String get currentVersion => 'Current version';
	@override String get latestVersion => 'Latest version';
	@override String get downloadFailed => 'Download failed, please retry';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'appName' => 'Huangguo Drama',
			'nav.home' => 'Home',
			'nav.discover' => 'Discover',
			'nav.rank' => 'Ranks',
			'nav.topic' => 'Topics',
			'nav.mine' => 'Mine',
			'nav.drama' => 'Dramas',
			'nav.swipe' => 'Shorts',
			'home.banner' => 'Featured',
			'home.featured' => 'Recommended',
			'home.latest' => 'Latest',
			'home.more' => 'More',
			'home.seeAll' => 'See all',
			'home.original' => 'Originals',
			'home.hot' => 'Hot',
			'home.topics' => 'Topics',
			'search.hint' => 'Search drama or tag',
			'search.hot' => 'Trending',
			'search.result' => 'Results',
			'search.empty' => 'Nothing found',
			'search.recent' => 'Recent',
			'search.clear' => 'Clear',
			'search.hotTags' => 'Popular tags',
			'search.suggest' => 'Suggestions',
			'search.related' => 'Related videos',
			'detail.episodes' => 'Episodes',
			'detail.intro' => 'Synopsis',
			'detail.related' => 'Related',
			'detail.play' => 'Play now',
			'detail.score' => 'Score',
			'detail.finished' => 'Completed',
			'detail.ongoing' => 'Ongoing',
			'player.speed' => 'Speed',
			'player.fullscreen' => 'Fullscreen',
			'player.next' => 'Next',
			'player.prev' => 'Previous',
			'player.retry' => 'Retry',
			'player.directFailed' => 'Direct connection failed, switching to backup',
			'player.landscape' => 'Landscape',
			'player.portrait' => 'Portrait',
			'player.autoPlayNext' => 'Auto play next',
			'rank.hot' => 'Hot',
			'rank.recommend' => 'Recommended',
			'rank.potential' => 'Potential',
			'mine.login' => 'Sign in',
			'mine.history' => 'History',
			'mine.favorites' => 'Favorites',
			'mine.likes' => 'Likes',
			'mine.settings' => 'Settings',
			'mine.guest' => 'Guest',
			'mine.clickLogin' => 'Tap to sign in',
			'mine.loginHint' => 'Sync your cloud data after signing in',
			'mine.welcome' => 'Welcome back',
			'mine.edit' => 'Edit',
			'mine.like' => 'Likes',
			'mine.collect' => 'Saved',
			'mine.follow' => 'Following',
			'mine.historyCount' => 'History',
			'mine.myContent' => 'My content',
			'mine.other' => 'More',
			'mine.messages' => 'Messages',
			'mine.feed' => 'Recommended feed',
			'mine.switchLine' => 'Switch endpoint',
			'mine.theme' => 'Appearance',
			'mine.checkUpdate' => 'Check for updates',
			'mine.about' => 'About & sites',
			'mine.logout' => 'Sign out',
			'mine.logoutTitle' => 'Sign out',
			'mine.logoutContent' => 'Saved items and history will need sign-in again.',
			'mine.logoutConfirm' => 'Sign out',
			'mine.loggedOut' => 'Signed out',
			'mine.pleaseLogin' => 'Please sign in first',
			'mine.lineMeasuring' => 'Measuring…',
			'mine.remeasure' => 'Re-measure',
			'mine.lineSubtitle' => 'Pick an endpoint · lower latency is faster',
			'mine.lineInUse' => 'In use',
			'mine.lineTimeout' => 'Timeout',
			'mine.lineUnavailable' => 'Endpoint unavailable',
			'mine.lineSwitched' => 'Endpoint switched',
			'mine.lineMeasureFailed' => 'Measurement failed',
			'mine.lineNoData' => 'No data, please re-measure',
			'mine.lineMeasuringWait' => 'Measuring endpoints…',
			'mine.themeSelected' => 'Theme updated',
			'mine.followPhoneRotation' => 'Follow phone rotation',
			'mine.version' => 'Version',
			'common.loading' => 'Loading...',
			'common.error' => 'Failed to load, please retry',
			'common.retry' => 'Retry',
			'common.empty' => 'No data',
			'common.settings' => 'Settings',
			'common.language' => 'Language',
			'common.theme' => 'Theme',
			'common.followSystem' => 'System',
			'common.light' => 'Light',
			'common.dark' => 'Dark',
			'common.loadMore' => 'Load more',
			'common.noMore' => 'No more items',
			'discover.categories' => 'Categories',
			'discover.ranks' => 'Ranks',
			'discover.topics' => 'Topics',
			'discover.posts' => 'Posts',
			'discover.messages' => 'Messages',
			'feed.hint' => 'Swipe up/down',
			'feed.longPressSpeed' => 'Fast playback',
			'feed.nextEpisode' => 'Next episode',
			'feed.noMore' => 'No more items',
			'posts.empty' => 'No posts',
			'tag.filtered' => 'Related dramas',
			'tag.empty' => 'No dramas under this tag',
			'tag.unit' => 'works',
			'login.brand' => 'Huangguo',
			'login.hint' => 'Sign in to sync favorites, history and likes',
			'login.tabLogin' => 'Sign in',
			'login.tabRegister' => 'Register',
			'login.username' => 'Account',
			'login.password' => 'Password',
			'login.confirmPassword' => 'Confirm password',
			'login.submit' => 'Sign in',
			'login.submitRegister' => 'Register & sign in',
			'login.busy' => 'Please wait…',
			'login.emptyFields' => 'Enter account and password',
			'login.passwordMismatch' => 'Passwords do not match',
			'login.success' => 'Signed in',
			'profile.title' => 'Edit profile',
			'profile.nickname' => 'Nickname',
			'profile.sign' => 'Signature',
			'profile.desc' => 'Bio',
			'profile.save' => 'Save profile',
			'profile.saving' => 'Saving…',
			'profile.saved' => 'Saved',
			'myList.title' => 'List',
			'myList.history' => 'Watch history',
			'myList.collect' => 'My favorites',
			'myList.like' => 'My likes',
			'myList.follow' => 'My follows',
			'myList.empty' => 'Nothing here yet',
			'myList.needLogin' => 'Please sign in to view',
			'myList.loginHint' => 'Sign in to see your synced favorites, history and interactions',
			'myList.goLogin' => 'Sign in',
			'myList.back' => 'Back',
			'myList.episodePrefix' => 'Ep ',
			'myList.episodeSuffix' => '',
			'myList.watchedPrefix' => 'Up to ep ',
			'myList.author' => 'Creator',
			'myList.score' => 'Score',
			'myList.loginExpired' => 'Session expired, please sign in again',
			'myList.loadFailed' => 'Failed to load, tap to retry',
			'settings.lineGood' => 'Good',
			'settings.lineMid' => 'Fair',
			'settings.lineSlow' => 'Slow',
			'settings.latencyUnit' => 'ms',
			'about.title' => 'About & sites',
			'about.brand' => 'Huangguo Drama',
			'about.entries' => 'Entries',
			'about.topics' => 'Topics',
			'about.posts' => 'Posts',
			'about.feed' => 'Recommended feed',
			'about.rank' => 'Ranks',
			'about.disclaimerTitle' => 'Disclaimer',
			'about.disclaimer' => 'An open-source learning project. Content comes from public sources and is for personal study only.',
			'update.title' => 'Check for updates',
			'update.latest' => 'Already up to date',
			'update.checking' => 'Checking…',
			'update.failed' => 'Update check failed',
			'update.available' => 'New version available',
			'update.androidOnly' => 'In-app updates are only available on Android builds',
			'update.download' => 'Update now',
			'update.later' => 'Later',
			'update.noAsset' => 'No matching package found',
			'update.ignore' => 'Ignore this version',
			'update.install' => 'Install now',
			'update.installing' => 'Installing…',
			'update.downloading' => 'Downloading update',
			'update.downloaded' => 'Download complete',
			'update.background' => 'Download in background',
			'update.cancel' => 'Cancel download',
			'update.retry' => 'Retry',
			'update.wifiOnly' => 'Auto-download on Wi-Fi only',
			'update.waitingWifi' => 'Not on Wi-Fi. Download will resume automatically when Wi-Fi is available',
			'update.downloadMobile' => 'Use mobile data',
			'update.cacheReuse' => 'Cached package found, ready to install',
			'update.permissionTitle' => 'Install permission required',
			'update.permissionContent' => 'To install a new version, enable "Allow installation of unknown apps" in system settings, then come back.',
			'update.goSettings' => 'Open settings',
			'update.currentVersion' => 'Current version',
			'update.latestVersion' => 'Latest version',
			'update.downloadFailed' => 'Download failed, please retry',
			_ => null,
		};
	}
}
