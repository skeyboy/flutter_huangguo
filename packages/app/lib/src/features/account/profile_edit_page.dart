import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../providers/auth_provider.dart';

/// 编辑昵称 / 签名 / 简介（对齐参考项目 pages/profile-edit）
@RoutePage()
class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});

  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  late final TextEditingController _nickname;
  late final TextEditingController _sign;
  late final TextEditingController _desc;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nickname = TextEditingController(
      text: user?.nickname ?? user?.username ?? '',
    );
    _sign = TextEditingController(text: user?.sign ?? '');
    _desc = TextEditingController(text: user?.desc ?? '');
  }

  @override
  void dispose() {
    _nickname.dispose();
    _sign.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = Translations.of(context);
    final ok = await ref
        .read(authProvider.notifier)
        .updateProfile(
          nickname: _nickname.text,
          sign: _sign.text,
          desc: _desc.text,
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.account.saved)));
      unawaited(context.router.maybePop());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(title: Text(t.mine.editProfile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          TextField(
            controller: _nickname,
            decoration: InputDecoration(
              labelText: t.account.nickname,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sign,
            decoration: InputDecoration(
              labelText: t.account.sign,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: t.account.desc,
              border: const OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: auth.busy ? null : _save,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(t.account.save),
            ),
          ),
          if (auth.busy)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (auth.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                auth.error.toString(),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
