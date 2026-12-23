import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../providers/auth_provider.dart';

/// 编辑昵称 / 签名 / 简介（参考项目 pages/profile-edit/profile-edit.uvue）
@RoutePage()
class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});

  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  final _nickname = TextEditingController();
  final _sign = TextEditingController();
  final _desc = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).value?.user;
    if (user != null) {
      _nickname.text = user.nickname;
      _sign.text = user.sign;
      _desc.text = user.desc;
    }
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
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).updateProfile(
            nickname: _nickname.text.trim(),
            sign: _sign.text.trim(),
            desc: _desc.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.profile.saved)),
      );
      context.router.maybePop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(t.profile.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _nickname,
              decoration: InputDecoration(
                labelText: t.profile.nickname,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sign,
              decoration: InputDecoration(
                labelText: t.profile.sign,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _desc,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: t.profile.desc,
                border: const OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? t.profile.saving : t.profile.save),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!, style: TextStyle(color: scheme.error, fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }
}
