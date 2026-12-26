// flutter_alice 的 aliceTheme 使用 Flutter 原生 ThemeData，与 material_ui 的类型不同
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as alice_material;
import 'package:flutter_alice/alice.dart';
// Alice 检查页由 flutter_alice 基于 flutter/material 构建，需要对应体系的本地化委托，
// 不能复用 material_ui 的 GlobalMaterialLocalizations（MaterialLocalizations 类型不同）
import 'package:flutter_localizations/flutter_localizations.dart' as alice_l10n;
import 'package:material_ui/material_ui.dart';

import 'alice_service.dart';

/// 基础路由名称，用于在导航观察者中区分 Alice 自己推入的检查页。
const _aliceBaseRouteName = '__alice_overlay_base__';

/// Alice 全屏调试覆盖层。
///
/// - [showBubble] 为 true 时显示 App 内悬浮气泡（无系统悬浮窗权限时使用）；
///   Android 系统级悬浮球挂载后由原生气泡接管入口，此处不再重复显示；
/// - 独立 Navigator 仅在 Alice 检查页打开时接管触摸，未打开时完全穿透，
///   避免基础 `ModalRoute` 的 `ModalBarrier` 吞掉主界面点击。
class AliceOverlay extends StatelessWidget {
  const AliceOverlay({super.key, required this.child, this.showBubble = true});

  final Widget child;
  final bool showBubble;

  @override
  Widget build(BuildContext context) {
    // Stack 位于 MaterialApp 之上，需要显式提供文字方向
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          if (showBubble)
            // 开启后全屏挂载 Alice 悬浮气泡，点击即可查看 Dio 请求明细
            AliceInspector(
              debug: true,
              navigatorKey: AliceService.navigatorKey,
              child: SizedBox.expand(child: child),
            )
          else
            SizedBox.expand(child: child),
          // 独立 Navigator 承载 Alice 全屏检查页；按需接管触摸
          const Positioned.fill(child: _AliceNavigatorHost()),
        ],
      ),
    );
  }
}

class _AliceNavigatorHost extends StatefulWidget {
  const _AliceNavigatorHost();

  @override
  State<_AliceNavigatorHost> createState() => _AliceNavigatorHostState();
}

class _AliceNavigatorHostState extends State<_AliceNavigatorHost> {
  int _activePages = 0;
  late final _AliceNavigatorObserver _observer;

  @override
  void initState() {
    super.initState();
    _observer = _AliceNavigatorObserver(
      onActivePagesChanged: (count) {
        if (!mounted || _activePages == count) return;
        setState(() => _activePages = count);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      // 没有任何 Alice 页面时让触摸穿透到主界面；打开检查页后才拦截底层交互
      ignoring: _activePages == 0,
      child: alice_material.Theme(
        data: aliceTheme,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Localizations(
            locale: const Locale('en'),
            // flutter_alice 使用 flutter/material 体系，需匹配其 MaterialLocalizations
            // ignore: deprecated_member_use
            delegates: alice_l10n.GlobalMaterialLocalizations.delegates,
            child: Navigator(
              key: AliceService.navigatorKey,
              observers: [_observer],
              onGenerateRoute: (_) => PageRouteBuilder<void>(
                settings: const RouteSettings(name: _aliceBaseRouteName),
                pageBuilder: (_, __, ___) => const SizedBox.shrink(),
                opaque: false,
                barrierDismissible: false,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 统计 Alice 推入的页面数量（忽略透明基础路由）。
class _AliceNavigatorObserver extends NavigatorObserver {
  _AliceNavigatorObserver({required this.onActivePagesChanged});

  final ValueChanged<int> onActivePagesChanged;
  int _count = 0;

  bool _isAlicePage(Route<dynamic>? route) =>
      route != null && route.settings.name != _aliceBaseRouteName;

  void _update(int delta) {
    final next = _count + delta;
    if (next == _count) return;
    _count = next < 0 ? 0 : next;
    onActivePagesChanged(_count);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isAlicePage(route)) _update(1);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isAlicePage(route)) _update(-1);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isAlicePage(route)) _update(-1);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final removed = _isAlicePage(oldRoute) ? 1 : 0;
    final added = _isAlicePage(newRoute) ? 1 : 0;
    _update(added - removed);
  }
}
