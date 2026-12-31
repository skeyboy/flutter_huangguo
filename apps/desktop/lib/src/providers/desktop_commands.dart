import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 桌面全局命令：用 Riverpod Notifier 传递一次性操作，避免在 build 阶段写
/// ValueNotifier，也避免跨 build 缓存 TabsRouter。
///
/// 每次命令都带自增序号，连续触发相同目标时也能通知监听方。

class DesktopShellTabCommand {
  const DesktopShellTabCommand(this.seq, this.index);

  final int seq;
  final int index;
}

final desktopShellTabCommandProvider =
    NotifierProvider<DesktopShellTabNotifier, DesktopShellTabCommand>(
      DesktopShellTabNotifier.new,
    );

class DesktopShellTabNotifier extends Notifier<DesktopShellTabCommand> {
  @override
  DesktopShellTabCommand build() => const DesktopShellTabCommand(0, -1);

  void goTo(int index) => state = DesktopShellTabCommand(state.seq + 1, index);
}

class DesktopBrowseTabCommand {
  const DesktopBrowseTabCommand(this.seq, this.delta);

  final int seq;
  final int delta;
}

final desktopBrowseTabCommandProvider =
    NotifierProvider<DesktopBrowseTabNotifier, DesktopBrowseTabCommand>(
      DesktopBrowseTabNotifier.new,
    );

class DesktopBrowseTabNotifier extends Notifier<DesktopBrowseTabCommand> {
  @override
  DesktopBrowseTabCommand build() => const DesktopBrowseTabCommand(0, 0);

  void step(int delta) => state = DesktopBrowseTabCommand(state.seq + 1, delta);
}

/// Ctrl/Cmd+K 聚焦搜索框的请求计数。
final desktopSearchFocusProvider =
    NotifierProvider<DesktopSearchFocusNotifier, int>(
      DesktopSearchFocusNotifier.new,
    );

class DesktopSearchFocusNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}
