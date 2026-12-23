import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hg_l10n/hg_l10n.dart';

import '../../providers/auth_provider.dart';

/// 账号登录 / 注册（参考项目 pages/login/login.uvue）
@RoutePage()
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _register = false;
  bool _busy = false;
  String? _error;

  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = Translations.of(context);
    if (_busy) return;
    final user = _username.text.trim();
    final pwd = _password.text;
    if (user.isEmpty || pwd.isEmpty) {
      setState(() => _error = t.login.emptyFields);
      return;
    }
    if (_register && pwd != _confirm.text) {
      setState(() => _error = t.login.passwordMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final notifier = ref.read(authProvider.notifier);
      if (_register) {
        await notifier.register(user, pwd, _confirm.text);
      } else {
        await notifier.login(user, pwd);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.login.success)),
      );
      final redirectPath = context.routeData.fragment;
      if (redirectPath.isEmpty) {
        await context.router.maybePop();
      } else {
        await context.router.replacePath(redirectPath);
      }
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
      appBar: AppBar(title: Text(t.mine.login)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.login.brand,
              style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                  letterSpacing: 1),
            ),
            const SizedBox(height: 8),
            Text(t.login.hint,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 28),
            Row(
              children: [
                _Tab(
                  label: t.login.tabLogin,
                  selected: !_register,
                  onTap: () => setState(() => _register = false),
                ),
                const SizedBox(width: 22),
                _Tab(
                  label: t.login.tabRegister,
                  selected: _register,
                  onTap: () => setState(() => _register = true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _username,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: t.login.username,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              textInputAction:
                  _register ? TextInputAction.next : TextInputAction.done,
              decoration: InputDecoration(
                labelText: t.login.password,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_register) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _confirm,
                obscureText: true,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: t.login.confirmPassword,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_busy
                    ? t.login.busy
                    : (_register ? t.login.submitRegister : t.login.submit)),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!,
                  style: TextStyle(fontSize: 13, color: scheme.error)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            decoration: selected ? TextDecoration.underline : null,
          ),
        ),
      ),
    );
  }
}
