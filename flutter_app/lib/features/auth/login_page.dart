import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, required this.tokens});
  final ApiClient api;
  final TokenStorage tokens;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  String? err;

  Future<void> login() async {
    setState(() {
      loading = true;
      err = null;
    });
    try {
      final res = await widget.api.dio.post('/auth/login', data: {
        'email': email.text.trim(),
        'password': password.text,
      });

      final access = res.data['accessToken'] as String;
      final refresh = res.data['refreshToken'] as String;
      final role = res.data['role'] as String;

      await widget.tokens.setTokens(accessToken: access, refreshToken: refresh);
      await widget.tokens.setRole(role);

      if (!mounted) return;
      switch (role) {
        case 'STUDENT':
          context.go('/student');
          break;
        case 'UNIVERSITY':
          context.go('/university');
          break;
        case 'COMPANY':
          context.go('/company');
          break;
        case 'ADMIN':
          context.go('/admin');
          break;
        default:
          context.go('/login');
      }
    } catch (_) {
      setState(() => err =
          '\u0641\u0634\u0644 \u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062f\u062e\u0648\u0644. \u062a\u062d\u0642\u0642 \u0645\u0646 \u0627\u0644\u0628\u064a\u0627\u0646\u0627\u062a.');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('\u062a\u0633\u062c\u064a\u0644 \u0627\u0644\u062f\u062e\u0648\u0644'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: '\u0627\u0644\u0628\u0631\u064a\u062f \u0627\u0644\u0625\u0644\u0643\u062a\u0631\u0648\u0646\u064a',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: '\u0643\u0644\u0645\u0629 \u0627\u0644\u0645\u0631\u0648\u0631',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (err != null)
              Text(err!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: loading ? null : login,
              child: Text(loading
                  ? '\u062c\u0627\u0631\u064a \u0627\u0644\u062f\u062e\u0648\u0644...'
                  : '\u062f\u062e\u0648\u0644'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.go('/register'),
              child: const Text('\u0625\u0646\u0634\u0627\u0621 \u062d\u0633\u0627\u0628 \u062c\u062f\u064a\u062f'),
            ),
          ],
        ),
      ),
    );
  }
}
