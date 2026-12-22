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
	@override late final _Translations$auth$en auth = _Translations$auth$en._(_root);
	@override late final _Translations$account$en account = _Translations$account$en._(_root);
	@override late final _Translations$settings$en settings = _Translations$settings$en._(_root);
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
	@override String get loginHint => 'Sign in to sync favorites and history';
	@override String get editProfile => 'Edit profile';
	@override String get myContent => 'My content';
	@override String get other => 'More';
	@override String get follows => 'Following';
	@override String get messages => 'Messages';
	@override String get theme => 'Appearance';
	@override String get line => 'Network route';
	@override String get about => 'About this app';
	@override String get logout => 'Sign out';
	@override String get logoutConfirm => 'Sign out of this account?';
	@override String get notLoggedIn => 'Please sign in first';
	@override String get recommendFeed => 'Recommended feed';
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

// Path: auth
class _Translations$auth$en extends Translations$auth$zh {
	_Translations$auth$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get login => 'Sign in';
	@override String get register => 'Register';
	@override String get username => 'Username';
	@override String get password => 'Password';
	@override String get confirmPassword => 'Confirm password';
	@override String get loginAction => 'Sign in';
	@override String get registerAction => 'Register & sign in';
	@override String get hint => 'Sign in to sync your lists';
	@override String get required => 'Enter username and password';
	@override String get mismatch => 'Passwords do not match';
	@override String get success => 'Success';
}

// Path: account
class _Translations$account$en extends Translations$account$zh {
	_Translations$account$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get nickname => 'Nickname';
	@override String get sign => 'Signature';
	@override String get desc => 'Bio';
	@override String get save => 'Save profile';
	@override String get saved => 'Saved';
	@override String get like => 'Likes';
	@override String get collect => 'Favorites';
	@override String get follow => 'Following';
	@override String get history => 'History';
	@override String get empty => 'Nothing here yet';
	@override String get needLogin => 'Sign in to view this list';
	@override String get kSwitch => 'Switch account';
}

// Path: settings
class _Translations$settings$en extends Translations$settings$zh {
	_Translations$settings$en._(TranslationsEn root) : this._root = root, super.internal(root);

	final TranslationsEn _root; // ignore: unused_field

	// Translations
	@override String get title => 'Settings';
	@override String get language => 'Language';
	@override String get theme => 'Theme';
	@override String get line => 'Network route';
	@override String get lineHint => 'Lower latency is faster';
	@override String get currentLine => 'Current route';
	@override String get reprobe => 'Re-test';
	@override String get testing => 'Testing...';
	@override String get switchLine => 'Switch route';
	@override String get clearCache => 'Clear local cache';
	@override String get clearCacheConfirm => 'Clear cached covers, search history and progress?';
	@override String get cacheCleared => 'Cache cleared';
	@override String get about => 'About';
	@override String get aboutText => 'Unofficial open-source client. Content belongs to the original site.';
	@override String get version => 'Version';
	@override String get system => 'System';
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
			'rank.hot' => 'Hot',
			'rank.recommend' => 'Recommended',
			'rank.potential' => 'Potential',
			'mine.login' => 'Sign in',
			'mine.history' => 'History',
			'mine.favorites' => 'Favorites',
			'mine.likes' => 'Likes',
			'mine.settings' => 'Settings',
			'mine.guest' => 'Guest',
			'mine.loginHint' => 'Sign in to sync favorites and history',
			'mine.editProfile' => 'Edit profile',
			'mine.myContent' => 'My content',
			'mine.other' => 'More',
			'mine.follows' => 'Following',
			'mine.messages' => 'Messages',
			'mine.theme' => 'Appearance',
			'mine.line' => 'Network route',
			'mine.about' => 'About this app',
			'mine.logout' => 'Sign out',
			'mine.logoutConfirm' => 'Sign out of this account?',
			'mine.notLoggedIn' => 'Please sign in first',
			'mine.recommendFeed' => 'Recommended feed',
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
			'auth.login' => 'Sign in',
			'auth.register' => 'Register',
			'auth.username' => 'Username',
			'auth.password' => 'Password',
			'auth.confirmPassword' => 'Confirm password',
			'auth.loginAction' => 'Sign in',
			'auth.registerAction' => 'Register & sign in',
			'auth.hint' => 'Sign in to sync your lists',
			'auth.required' => 'Enter username and password',
			'auth.mismatch' => 'Passwords do not match',
			'auth.success' => 'Success',
			'account.nickname' => 'Nickname',
			'account.sign' => 'Signature',
			'account.desc' => 'Bio',
			'account.save' => 'Save profile',
			'account.saved' => 'Saved',
			'account.like' => 'Likes',
			'account.collect' => 'Favorites',
			'account.follow' => 'Following',
			'account.history' => 'History',
			'account.empty' => 'Nothing here yet',
			'account.needLogin' => 'Sign in to view this list',
			'account.kSwitch' => 'Switch account',
			'settings.title' => 'Settings',
			'settings.language' => 'Language',
			'settings.theme' => 'Theme',
			'settings.line' => 'Network route',
			'settings.lineHint' => 'Lower latency is faster',
			'settings.currentLine' => 'Current route',
			'settings.reprobe' => 'Re-test',
			'settings.testing' => 'Testing...',
			'settings.switchLine' => 'Switch route',
			'settings.clearCache' => 'Clear local cache',
			'settings.clearCacheConfirm' => 'Clear cached covers, search history and progress?',
			'settings.cacheCleared' => 'Cache cleared',
			'settings.about' => 'About',
			'settings.aboutText' => 'Unofficial open-source client. Content belongs to the original site.',
			'settings.version' => 'Version',
			'settings.system' => 'System',
			_ => null,
		};
	}
}
