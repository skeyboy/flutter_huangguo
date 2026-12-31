import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

/// 一条快捷键/鼠标手势说明。
class DesktopShortcutEntry {
  const DesktopShortcutEntry(this.keys, this.label);

  final String keys;
  final String label;
}

String _localized(String zh, String en) =>
    LocaleSettings.currentLocale == AppLocale.en ? en : zh;

/// 桌面端与播放页保持一致的快捷键清单（设置页与 ? 快捷键说明共用）。
List<DesktopShortcutEntry> desktopKeyboardShortcuts(Translations t) => [
      DesktopShortcutEntry('Space', t.desktop.shortcutPlayPause),
      DesktopShortcutEntry('← / →', t.desktop.shortcutSeek),
      DesktopShortcutEntry('↑ / ↓', t.desktop.shortcutVolume),
      DesktopShortcutEntry('F', t.desktop.shortcutFullscreen),
      DesktopShortcutEntry('Esc', t.desktop.shortcutBack),
      DesktopShortcutEntry('[ / ]', t.desktop.speed),
      DesktopShortcutEntry('M', t.desktop.mute),
      DesktopShortcutEntry('N / P', '${t.desktop.nextEp} / ${t.desktop.prevEp}'),
      DesktopShortcutEntry('K / B', '${t.desktop.shortcutLike} / ${t.desktop.shortcutCollect}'),
      DesktopShortcutEntry('R', t.desktop.shortcutComment),
      DesktopShortcutEntry('?', t.desktop.shortcutHelp),
      DesktopShortcutEntry('Ctrl/Cmd+K', t.desktop.shortcutSearch),
      DesktopShortcutEntry('Ctrl/Cmd+,', _localized('打开设置', 'Open settings')),
      DesktopShortcutEntry('1 ~ 4', t.desktop.shortcutSidebar),
      DesktopShortcutEntry('Alt+← / →', t.desktop.shortcutTabs),
    ];

List<DesktopShortcutEntry> desktopMouseGestures(Translations t) => [
  DesktopShortcutEntry('Double click', t.desktop.mouseDoubleClick),
  DesktopShortcutEntry('Wheel', t.desktop.mouseWheel),
  DesktopShortcutEntry('Right click', t.desktop.mouseCardMenu),
];

/// 快捷键与鼠标手势说明表，用于设置页和快捷键弹窗。
class DesktopShortcutsTable extends StatelessWidget {
  const DesktopShortcutsTable({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final keyboard = desktopKeyboardShortcuts(t);
    final mouse = desktopMouseGestures(t);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _groupTitle(t.desktop.shortcutHelp, scheme),
        for (final entry in keyboard) _row(entry, scheme),
        const SizedBox(height: 12),
        _groupTitle(t.desktop.shortcuts, scheme),
        for (final entry in mouse) _row(entry, scheme),
      ],
    );
  }

  Widget _groupTitle(String title, ColorScheme scheme) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      title,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: scheme.primary,
      ),
    ),
  );

  Widget _row(DesktopShortcutEntry entry, ColorScheme scheme) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            entry.keys,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            entry.label,
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}

/// l10n 暂无「关闭」键时的桌面端本地化兜底。
String desktopCloseLabel() => _localized('关闭', 'Close');

/// 打开「快捷键说明」对话框（Shell 的 ? 快捷键与设置页共用）。
Future<void> showDesktopShortcutsDialog(BuildContext context) {
  final t = Translations.of(context);
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(t.desktop.shortcutHelp),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.desktop.shortcutsHint,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              const DesktopShortcutsTable(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(desktopCloseLabel()),
        ),
      ],
    ),
  );
}
