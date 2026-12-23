import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:hg_l10n/hg_l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'update_models.dart';
import 'update_service.dart';

/// 挂载在主壳内，统一消费 [UpdateService.prompt] 的一次性交互提示。
/// 放在主壳内可保证 showDialog 拥有可用的 Navigator。
class UpdatePromptHost extends StatefulWidget {
  const UpdatePromptHost({super.key, required this.child});

  final Widget child;

  @override
  State<UpdatePromptHost> createState() => _UpdatePromptHostState();
}

class _UpdatePromptHostState extends State<UpdatePromptHost> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    GetIt.I<UpdateService>().prompt.addListener(_onPrompt);
    // 首帧后检查：init 期间可能已产生提示
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPrompt());
  }

  @override
  void dispose() {
    GetIt.I<UpdateService>().prompt.removeListener(_onPrompt);
    super.dispose();
  }

  void _onPrompt() {
    if (_showing || !mounted) return;
    final service = GetIt.I<UpdateService>();
    final prompt = service.prompt.value;
    if (prompt == null) return;
    _showing = true;
    unawaited(_present(service, prompt).whenComplete(() {
      if (!mounted) return;
      _showing = false;
      if (service.prompt.value != null) _onPrompt();
    }));
  }

  Future<void> _present(UpdateService service, UpdatePrompt p) async {
    if (!context.mounted) return;
    service.dismissPrompt();
    final t = Translations.of(context);
    switch (p) {
      case UpdatePrompt.newVersion:
        final release = service.state.value.release;
        if (release != null) {
          await showNewVersionDialog(context, service, manual: false);
        }
      case UpdatePrompt.install:
        await showInstallDialog(context, service);
      case UpdatePrompt.permissionDenied:
        await showPermissionDialog(context, service);
      case UpdatePrompt.waitingWifi:
        await showWaitingWifiDialog(context, service);
      case UpdatePrompt.downloadFailed:
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.update.downloadFailed)),
          );
        }
      case UpdatePrompt.noAsset:
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.update.noAsset)),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 发现新版本：由用户决定下载 / 忽略 / 稍后。
Future<void> showNewVersionDialog(
  BuildContext context,
  UpdateService service, {
  required bool manual,
}) async {
  final t = Translations.of(context);
  final release = service.state.value.release;
  if (release == null) return;
  final cached = service.state.value.hasCachedApk;
  final notes = (release.notes ?? '').trim();

  final choice = await showDialog<String>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(t.update.available),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${release.tag}  ·  ${t.update.currentVersion} ${service.currentVersionLabel}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (cached) ...[
              const SizedBox(height: 8),
              Text(t.update.cacheReuse,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(dialogContext).colorScheme.primary)),
            ],
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              MarkdownBody(
                data: notes,
                selectable: true,
                styleSheet: MarkdownStyleSheet.fromTheme(
                  flutter.Theme.of(dialogContext),
                ).copyWith(
                  p: TextStyle(
                    fontSize: 13,
                    color:
                        flutter.Theme.of(dialogContext)
                            .colorScheme
                            .onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop('ignore'),
          child: Text(t.update.ignore),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop('later'),
          child: Text(t.update.later),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop('download'),
          child: Text(cached ? t.update.install : t.update.download),
        ),
      ],
    ),
  );
  if (choice == 'ignore') {
    await service.ignoreCurrentVersion();
    return;
  }
  if (choice != 'download') return;
  if (cached) {
    await service.installCachedApk();
    return;
  }
  final started = await service.startDownload(release: release);
  if (started && context.mounted) {
    unawaited(showDownloadProgressDialog(context, service));
  }
}

/// 后台下载进度弹窗：可点「后台下载」关闭，下载继续由 WorkManager 执行。
Future<void> showDownloadProgressDialog(
  BuildContext context,
  UpdateService service,
) async {
  final t = Translations.of(context);
  final result = await showDialog<String>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: (dialogContext) => ValueListenableBuilder<UpdateState>(
      valueListenable: service.state,
      builder: (_, st, __) {
        final status = st.status;
        // 下载已结束（完成/失败），关闭进度弹窗，交由 prompt 展示后续交互
        if (status != UpdateStatus.downloading &&
            status != UpdateStatus.waitingWifi) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          });
        }
        final progress = st.progress.clamp(0, 100).toInt();
        return AlertDialog(
          title: Text(status == UpdateStatus.waitingWifi
              ? t.update.waitingWifi
              : t.update.downloading),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (st.asset != null) ...[
                Text(st.asset!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(dialogContext).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 12),
              ],
              LinearProgressIndicator(value: progress / 100),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text('$progress%',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 6),
              Text(
                st.wifiOnly ? t.update.wifiOnly : t.update.downloadMobile,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(dialogContext).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('cancel'),
              child: Text(t.update.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop('background'),
              child: Text(t.update.background),
            ),
          ],
        );
      },
    ),
  );
  if (result == 'cancel') await service.cancelDownload();
}

/// 下载完成后询问是否安装。
Future<void> showInstallDialog(
  BuildContext context,
  UpdateService service,
) async {
  final t = Translations.of(context);
  final tag = service.state.value.release?.tag ?? '';
  final ok = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(t.update.downloaded),
      content: Text('${t.update.available} $tag\n${t.update.install}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(t.update.later),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(t.update.install),
        ),
      ],
    ),
  );
  if (ok == true) await service.installCachedApk();
}

/// 缺少「安装未知应用」权限时的引导弹窗。
Future<void> showPermissionDialog(
  BuildContext context,
  UpdateService service,
) async {
  final t = Translations.of(context);
  final go = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(t.update.permissionTitle),
      content: Text(t.update.permissionContent),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(t.update.later),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(t.update.goSettings),
        ),
      ],
    ),
  );
  if (go == true) await service.openInstallSettings();
}

/// 自动下载遇到非 Wi-Fi 网络，询问是否改用移动网络。
Future<void> showWaitingWifiDialog(
  BuildContext context,
  UpdateService service,
) async {
  final t = Translations.of(context);
  final useMobile = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(t.update.wifiOnly),
      content: Text(t.update.waitingWifi),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(t.update.later),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(t.update.downloadMobile),
        ),
      ],
    ),
  );
  if (useMobile == true && service.state.value.release != null) {
    await service.startDownload(
      release: service.state.value.release!,
      wifiOnlyOverride: false,
    );
  }
}
