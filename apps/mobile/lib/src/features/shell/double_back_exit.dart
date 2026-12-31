import 'dart:async';

import 'package:flutter/services.dart';
import 'package:hg_core/hg_core.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 首页「短时间内连续两次按返回键才退出」控制器。
///
/// - 首次返回：记录时间；若未勾选「不再提示」，弹出说明模态框（含勾选框），
///   否则只给出 Toast。
/// - 双击窗口内的第二次返回：直接退出应用；说明弹窗若仍打开会先被关闭。
/// - 窗口过期后再按返回视为新的首次返回。
///
/// 注意：`PopScope(canPop: false)` 拦截系统返回后，Flutter 框架会再兜底触发
/// 一次 `SystemNavigator.pop()`，导致同一次物理返回收到两次回调；[debounce]
/// 用于过滤这次重复回调，避免首次返回即被误判为双击。
class DoubleBackExitController {
  DoubleBackExitController({
    required this.store,
    this.window = const Duration(seconds: 2),
    this.debounce = const Duration(milliseconds: 150),
    DateTime Function()? now,
    Future<void> Function()? exitApp,
  })  : _now = now ?? DateTime.now,
        _exitApp = exitApp ?? _defaultExitApp;

  final TokenStore store;
  final Duration window;
  final Duration debounce;
  final DateTime Function() _now;
  final Future<void> Function() _exitApp;

  DateTime? _lastEventAt;
  DateTime? _firstBackAt;
  Timer? _resetTimer;
  bool _dialogOpen = false;

  /// 当前是否处于双击窗口内（供测试断言）。
  bool get inDoubleBackWindow => _firstBackAt != null;

  /// 处理一次首页系统返回。
  /// 返回 `true` 表示执行了退出；`false` 表示仅提示或为重复回调。
  Future<bool> handleBack(BuildContext context) async {
    final t = Translations.of(context);
    final current = _now();
    final lastEvent = _lastEventAt;
    if (lastEvent != null && current.difference(lastEvent) < debounce) {
      return false;
    }
    _lastEventAt = current;

    final first = _firstBackAt;
    if (first != null && current.difference(first) <= window) {
      _cancelWindow();
      if (_dialogOpen && context.mounted) {
        _dialogOpen = false;
        Navigator.of(context).pop();
      }
      await _exitApp();
      return true;
    }

    _firstBackAt = current;
    _resetTimer = Timer(window, _cancelWindow);

    if (store.exitHintSuppressed) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            key: const Key('exit-again-toast'),
            content: Text(t.common.exitAgainToast),
            duration: window,
          ),
        );
      }
      return false;
    }

    _dialogOpen = true;
    var suppress = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => PopScope<void>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          // 弹窗打开期间的系统返回同样计入双击窗口：
          // 窗口内直接退出，窗口外关闭弹窗并重置计时。
          if (!didPop) unawaited(handleBack(context));
        },
        child: AlertDialog(
          title: Text(t.common.exitAppTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.common.exitAppGuide),
              const SizedBox(height: 8),
              StatefulBuilder(
                builder: (_, setState) => CheckboxListTile(
                  key: const Key('exit-hint-dont-show-again'),
                  value: suppress,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(t.common.dontShowAgain),
                  onChanged: (value) {
                    setState(() => suppress = value ?? false);
                    unawaited(store.setExitHintSuppressed(value ?? false));
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('exit-hint-ok'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(t.common.gotIt),
            ),
          ],
        ),
      ),
    );
    _dialogOpen = false;
    return false;
  }

  static Future<void> _defaultExitApp() => SystemNavigator.pop();

  void dispose() {
    _cancelWindow();
  }

  void _cancelWindow() {
    _resetTimer?.cancel();
    _resetTimer = null;
    _firstBackAt = null;
  }
}
