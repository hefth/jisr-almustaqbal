import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/token_storage.dart';
import '../../core/network/api_client.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.api, required this.tokens});
  final ApiClient api;
  final TokenStorage tokens;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final orgCtrl = TextEditingController();

  String role = 'STUDENT';
  int? universityId;
  List<Map<String, dynamic>> universities = [];

  bool loading = false;
  String? err;

  @override
  void initState() {
    super.initState();
    _loadUniversities();
  }

  Future<void> _loadUniversities() async {
    try {
      final res = await widget.api.dio.get('/auth/universities');
      universities = (res.data as List).cast<Map<String, dynamic>>();
      if (mounted) setState(() {});
    } catch (_) {
      // ignore
    }
  }

  Future<void> register() async {
    setState(() {
      loading = true;
      err = null;
    });

    try {
      final body = {
        'name': nameCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
        'password': passCtrl.text,
        'role': role,
        'orgName': (role == 'COMPANY' || role == 'UNIVERSITY') ? orgCtrl.text.trim() : null,
        'universityId': role == 'STUDENT' ? universityId : null,
      };

      final res = await widget.api.dio.post('/auth/register', data: body);

      final access = res.data['accessToken'] as String;
      final refresh = res.data['refreshToken'] as String;
      final r = res.data['role'] as String;

      await widget.tokens.setTokens(accessToken: access, refreshToken: refresh);
      await widget.tokens.setRole(r);

      if (!mounted) return;
      switch (r) {
        case 'STUDENT':
          context.go('/student');
          break;
        case 'UNIVERSITY':
          context.go('/university');
          break;
        case 'COMPANY':
          context.go('/company');
          break;
        default:
          context.go('/login');
      }
    } catch (e) {
      setState(() => err = 'فشل إنشاء الحساب. تأكد من البيانات.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final needsOrg = role == 'COMPANY' || role == 'UNIVERSITY';

    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب جديد')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            value: role,
            items: const [
              DropdownMenuItem(value: 'STUDENT', child: Text('طالب')),
              DropdownMenuItem(value: 'UNIVERSITY', child: Text('كلية/جامعة')),
              DropdownMenuItem(value: 'COMPANY', child: Text('شركة')),
            ],
            onChanged: (v) => setState(() => role = v ?? 'STUDENT'),
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'نوع الحساب'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'الاسم'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'البريد الإلكتروني'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passCtrl,
            obscureText: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'كلمة المرور'),
          ),
          const SizedBox(height: 12),

          if (role == 'STUDENT') ...[
            DropdownButtonFormField<int>(
              value: universityId,
              items: universities
                  .map((u) => DropdownMenuItem<int>(
                        value: (u['id'] as num).toInt(),
                        child: Text(u['name']?.toString() ?? ''),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => universityId = v),
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'اختر الجامعة (اختياري)'),
            ),
            const SizedBox(height: 12),
          ],

          if (needsOrg) ...[
            TextField(
              controller: orgCtrl,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: role == 'COMPANY' ? 'اسم الشركة' : 'اسم الجامعة',
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (err != null) ...[
            Text(err!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
          ],
          FilledButton(
            onPressed: loading ? null : register,
            child: Text(loading ? 'جاري الإنشاء...' : 'إنشاء الحساب'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.go('/login'),
            child: const Text('لديك حساب؟ تسجيل الدخول'),
          ),
        ],
      ),
    );
  }
}
