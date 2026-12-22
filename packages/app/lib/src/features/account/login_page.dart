import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../providers/auth_provider.dart';

/// 登录 / 注册（对齐参考项目 pages/login/login.uvue）
@RoutePage()
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _register = false;
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = Translations.of(context);
    final user = _username.text.trim();
    final pwd = _password.text;
    if (user.isEmpty || pwd.isEmpty) {
      setState(() => _localError = t.auth.required);
      return;
    }
    if (_register && pwd != _confirm.text) {
      setState(() => _localError = t.auth.mismatch);
      return;
    }
    setState(() => _localError = null);
    final notifier = ref.read(authProvider.notifier);
    final ok = _register
        ? await notifier.register(user, pwd, _confirm.text)
        : await notifier.login(user, pwd);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t.auth.success)));
      unawaited(context.router.maybePop());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final auth = ref.watch(authProvider);
    final error = _localError ?? auth.error?.toString();

    return Scaffold(
      appBar: AppBar(title: Text(_register ? t.auth.register : t.auth.login)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          children: [
            Text(
              '黄果',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(t.auth.hint, style: TextStyle(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 28),
            Row(
              children: [
                _tab(
                  t.auth.login,
                  !_register,
                  () => setState(() => _register = false),
                ),
                const SizedBox(width: 24),
                _tab(
                  t.auth.register,
                  _register,
                  () => setState(() => _register = true),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _username,
              decoration: InputDecoration(
                labelText: t.auth.username,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              decoration: InputDecoration(
                labelText: t.auth.password,
                border: const OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: _register
                  ? TextInputAction.next
                  : TextInputAction.done,
            ),
            if (_register) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _confirm,
                decoration: InputDecoration(
                  labelText: t.auth.confirmPassword,
                  border: const OutlineInputBorder(),
                ),
                obscureText: true,
                textInputAction: TextInputAction.done,
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: auth.busy ? null : _submit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  _register ? t.auth.registerAction : t.auth.loginAction,
                ),
              ),
            ),
            if (auth.busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (error != null && error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  error,
                  style: TextStyle(color: scheme.error, fontSize: 13),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 17,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 2,
            width: 48,
            color: selected ? scheme.primary : Colors.transparent,
          ),
        ],
      ),
    );
  }
}
